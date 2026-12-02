package com.androipy.app

import android.app.Activity
import android.content.Intent
import android.net.Uri
import android.provider.DocumentsContract
import android.provider.OpenableColumns
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.FileOutputStream
import java.io.InputStream
import java.util.UUID

class MainActivity : FlutterActivity() {
    private val localFileRequestCode = 0x4A11
    private val directoryRequestCode = 0x4A12
    private var pendingPickerResult: MethodChannel.Result? = null
    private var pendingDestinationRoot: String? = null
    private var pendingDirectoryImport = false

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        flutterEngine.plugins.add(PtyPlugin())
        flutterEngine.plugins.add(BootstrapPlugin())

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.androipy/files")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "importFile" -> startPicker(call.argument<String>("destinationRoot"), false, result)
                    "importDirectory" -> startPicker(call.argument<String>("destinationRoot"), true, result)
                    else -> result.notImplemented()
                }
            }
    }

    private fun startPicker(
        destinationRoot: String?,
        directory: Boolean,
        result: MethodChannel.Result
    ) {
        if (pendingPickerResult != null) {
            result.error("PICKER_BUSY", "檔案選擇器已開啟。", null)
            return
        }
        if (destinationRoot.isNullOrBlank()) {
            result.error("INVALID_DESTINATION", "工作區路徑無效。", null)
            return
        }

        pendingPickerResult = result
        pendingDestinationRoot = destinationRoot
        pendingDirectoryImport = directory
        val requestCode = if (directory) directoryRequestCode else localFileRequestCode
        val intent = if (directory) {
            Intent(Intent.ACTION_OPEN_DOCUMENT_TREE).apply {
                addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                addFlags(Intent.FLAG_GRANT_PERSISTABLE_URI_PERMISSION)
            }
        } else {
            Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
                addCategory(Intent.CATEGORY_OPENABLE)
                type = "*/*"
                addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
            }
        }

        try {
            startActivityForResult(intent, requestCode)
        } catch (error: Exception) {
            clearPendingPicker()
            result.error("PICKER_FAILED", error.message, null)
        }
    }

    @Deprecated("Deprecated in Android, but still required for FlutterActivity result forwarding.")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode != localFileRequestCode && requestCode != directoryRequestCode) return

        val result = pendingPickerResult ?: return
        val destinationRoot = pendingDestinationRoot
        val importingDirectory = pendingDirectoryImport
        clearPendingPicker()

        if (resultCode != Activity.RESULT_OK) {
            result.success(null)
            return
        }
        val uri = data?.data
        if (uri == null || destinationRoot == null) {
            result.error("ITEM_NOT_SELECTED", "未選取檔案或資料夾。", null)
            return
        }

        try {
            val imported = if (importingDirectory) {
                importDirectory(uri, File(destinationRoot))
            } else {
                importFile(uri, File(destinationRoot))
            }
            result.success(imported)
        } catch (error: Exception) {
            result.error("IMPORT_FAILED", error.message ?: "無法匯入所選項目。", null)
        }
    }

    private fun clearPendingPicker() {
        pendingPickerResult = null
        pendingDestinationRoot = null
        pendingDirectoryImport = false
    }

    private fun importFile(uri: Uri, workspace: File): Map<String, Any> {
        if (!workspace.exists() && !workspace.mkdirs()) {
            throw IllegalStateException("無法建立工作區。")
        }
        val originalName = sanitizeName(queryDisplayName(uri) ?: "imported_file")
        val destination = uniqueChild(workspace, originalName, directory = false)
        val temporary = File(workspace, ".importing-${UUID.randomUUID()}.tmp")
        try {
            val input = contentResolver.openInputStream(uri)
                ?: throw IllegalStateException("無法讀取所選檔案。")
            val bytes = input.use { source -> copyStream(source, temporary) }
            if (!temporary.renameTo(destination)) {
                throw IllegalStateException("無法將檔案寫入工作區。")
            }
            return mapOf(
                "name" to destination.name,
                "filesImported" to 1,
                "bytesImported" to bytes
            )
        } finally {
            if (temporary.exists()) temporary.delete()
        }
    }

    private fun importDirectory(treeUri: Uri, workspace: File): Map<String, Any> {
        if (!workspace.exists() && !workspace.mkdirs()) {
            throw IllegalStateException("無法建立工作區。")
        }
        val rootDocumentId = DocumentsContract.getTreeDocumentId(treeUri)
        val rootDocumentUri = DocumentsContract.buildDocumentUriUsingTree(treeUri, rootDocumentId)
        val folderName = sanitizeName(queryDisplayName(rootDocumentUri) ?: "imported_folder")
        val destination = uniqueChild(workspace, folderName, directory = true)
        val staging = File(workspace, ".importing-${UUID.randomUUID()}")
        if (!staging.mkdir()) throw IllegalStateException("無法建立暫存資料夾。")

        val stats = ImportStats()
        try {
            copyDirectoryContents(
                treeUri = treeUri,
                directoryDocumentId = rootDocumentId,
                destination = staging,
                stats = stats,
                visitedDirectories = mutableSetOf()
            )
            if (!staging.renameTo(destination)) {
                throw IllegalStateException("無法將資料夾寫入工作區。")
            }
            return mapOf(
                "name" to destination.name,
                "filesImported" to stats.files,
                "bytesImported" to stats.bytes
            )
        } finally {
            if (staging.exists()) staging.deleteRecursively()
        }
    }

    private fun copyDirectoryContents(
        treeUri: Uri,
        directoryDocumentId: String,
        destination: File,
        stats: ImportStats,
        visitedDirectories: MutableSet<String>
    ) {
        if (!visitedDirectories.add(directoryDocumentId)) return
        val childrenUri = DocumentsContract.buildChildDocumentsUriUsingTree(
            treeUri,
            directoryDocumentId
        )
        val projection = arrayOf(
            DocumentsContract.Document.COLUMN_DOCUMENT_ID,
            DocumentsContract.Document.COLUMN_DISPLAY_NAME,
            DocumentsContract.Document.COLUMN_MIME_TYPE
        )
        val cursor = contentResolver.query(childrenUri, projection, null, null, null)
            ?: throw IllegalStateException("無法讀取資料夾內容。")

        cursor.use { rows ->
            val idColumn = rows.getColumnIndexOrThrow(DocumentsContract.Document.COLUMN_DOCUMENT_ID)
            val nameColumn = rows.getColumnIndexOrThrow(DocumentsContract.Document.COLUMN_DISPLAY_NAME)
            val mimeColumn = rows.getColumnIndexOrThrow(DocumentsContract.Document.COLUMN_MIME_TYPE)
            while (rows.moveToNext()) {
                val documentId = rows.getString(idColumn) ?: continue
                val displayName = sanitizeName(rows.getString(nameColumn) ?: "imported_item")
                val mimeType = rows.getString(mimeColumn)
                val documentUri = DocumentsContract.buildDocumentUriUsingTree(treeUri, documentId)

                if (mimeType == DocumentsContract.Document.MIME_TYPE_DIR) {
                    val childDirectory = uniqueChild(destination, displayName, directory = true)
                    if (!childDirectory.mkdir()) {
                        throw IllegalStateException("無法建立子資料夾：${childDirectory.name}")
                    }
                    copyDirectoryContents(
                        treeUri,
                        documentId,
                        childDirectory,
                        stats,
                        visitedDirectories
                    )
                } else {
                    val childFile = uniqueChild(destination, displayName, directory = false)
                    val input = contentResolver.openInputStream(documentUri)
                        ?: throw IllegalStateException("無法讀取檔案：$displayName")
                    stats.bytes += input.use { source -> copyStream(source, childFile) }
                    stats.files++
                }
            }
        }
    }

    private fun copyStream(input: InputStream, destination: File): Long {
        var copied = 0L
        FileOutputStream(destination).use { output ->
            val buffer = ByteArray(DEFAULT_BUFFER_SIZE)
            while (true) {
                val count = input.read(buffer)
                if (count < 0) break
                output.write(buffer, 0, count)
                copied += count
            }
            output.flush()
        }
        return copied
    }

    private fun queryDisplayName(uri: Uri): String? {
        contentResolver.query(uri, arrayOf(OpenableColumns.DISPLAY_NAME), null, null, null)
            ?.use { cursor ->
                val column = cursor.getColumnIndex(OpenableColumns.DISPLAY_NAME)
                if (cursor.moveToFirst() && column >= 0) return cursor.getString(column)
            }
        return null
    }

    private fun sanitizeName(name: String): String {
        val safe = name
            .replace('/', '_')
            .replace('\\', '_')
            .filter { it.code >= 0x20 && it.code != 0x7f }
            .trim()
        return if (safe.isEmpty() || safe == "." || safe == "..") "imported_item" else safe
    }

    private fun uniqueChild(parent: File, requestedName: String, directory: Boolean): File {
        val original = sanitizeName(requestedName)
        var candidate = File(parent, original)
        if (!candidate.exists()) return candidate

        val dot = original.lastIndexOf('.')
        val hasExtension = !directory && dot > 0
        val stem = if (hasExtension) original.substring(0, dot) else original
        val extension = if (hasExtension) original.substring(dot) else ""
        var suffix = 2
        do {
            candidate = File(parent, "$stem ($suffix)$extension")
            suffix++
        } while (candidate.exists())
        return candidate
    }

    private data class ImportStats(var files: Int = 0, var bytes: Long = 0)
}
