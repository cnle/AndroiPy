import 'dart:io';
import 'package:path/path.dart' as p;
import 'package:flutter/services.dart';
import 'package:androipy/python_runtime/bootstrap_manager.dart';

/// 文檔模型：目前開啟的檔案、內容與未儲存狀態。
class EditorDoc {
  final String path;
  String content;
  bool dirty;
  EditorDoc({required this.path, required this.content, this.dirty = false});

  String get name => p.basename(path);

  Future<void> save() async {
    await File(path).writeAsString(content);
    dirty = false;
  }
}

/// 檔案服務：工作區讀寫、目錄樹、跨檔案 import 解析。
class FileService {
  static final instance = FileService._();
  static const MethodChannel _files = MethodChannel('com.androipy/files');
  FileService._();

  String get root => BootstrapManager.instance.workspaceDir;

  Future<List<FileSystemEntity>> listDir(String dir) async {
    final d = Directory(dir);
    if (!await d.exists()) return [];
    return d.list().toList();
  }

  Future<EditorDoc> readDoc(String path) async {
    final content = await File(path).readAsString();
    return EditorDoc(path: path, content: content);
  }

  Future<void> writeDoc(String path, String content) async {
    await File(path).writeAsString(content);
  }

  /// 匯入任意單一檔案，包括 JSON、設定檔及二進位資源。
  Future<File?> importLocalFile() async {
    final imported = await _files.invokeMapMethod<String, dynamic>(
      'importFile',
      {'destinationRoot': root},
    );
    if (imported == null) return null;
    final name = imported['name'] as String?;
    if (name == null || name.isEmpty) {
      throw const FormatException('匯入結果缺少檔案名稱。');
    }
    return File(p.join(root, name));
  }

  /// 匯入整個本機資料夾，保留其中的子資料夾與相對路徑。
  Future<Directory?> importLocalDirectory() async {
    final imported = await _files.invokeMapMethod<String, dynamic>(
      'importDirectory',
      {'destinationRoot': root},
    );
    if (imported == null) return null;
    final name = imported['name'] as String?;
    if (name == null || name.isEmpty) {
      throw const FormatException('匯入結果缺少資料夾名稱。');
    }
    return Directory(p.join(root, name));
  }

  /// Deletes a single project directory directly under the app workspace.
  /// Both lexical and resolved paths are checked to prevent escaping the root.
  Future<void> deleteImportedProject(String path) async {
    final rootPath = p.normalize(p.absolute(root));
    final targetPath = p.normalize(p.absolute(path));
    if (targetPath == rootPath || p.dirname(targetPath) != rootPath) {
      throw ArgumentError.value(path, 'path', '只能刪除工作區中的頂層專案資料夾。');
    }
    final type = await FileSystemEntity.type(targetPath, followLinks: false);
    if (type != FileSystemEntityType.directory) {
      throw ArgumentError.value(path, 'path', '目標不是一般資料夾。');
    }
    final rootResolved =
        p.normalize(await Directory(rootPath).resolveSymbolicLinks());
    final targetResolved =
        p.normalize(await Directory(targetPath).resolveSymbolicLinks());
    if (p.dirname(targetResolved) != rootResolved ||
        !p.isWithin(rootResolved, targetResolved)) {
      throw ArgumentError.value(path, 'path', '目標資料夾不在工作區內。');
    }
    await Directory(targetPath).delete(recursive: true);
  }

  Future<File> createFile(String dir, String name) async {
    final f = File(p.join(dir, name));
    if (!await f.exists()) await f.writeAsString('');
    return f;
  }

  Future<Directory> createDir(String parent, String name) async {
    final d = Directory(p.join(parent, name));
    if (!await d.exists()) await d.create(recursive: true);
    return d;
  }

  Future<void> delete(String path) async {
    final e = FileSystemEntity.typeSync(path);
    if (e == FileSystemEntityType.directory) {
      await Directory(path).delete(recursive: true);
    } else {
      await File(path).delete();
    }
  }
}
