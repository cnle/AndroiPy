package com.androipy.app

import android.content.Context
import android.os.Handler
import android.os.HandlerThread
import android.os.Looper
import com.chaquo.python.Python
import com.chaquo.python.android.AndroidPlatform
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import org.json.JSONArray
import org.json.JSONObject
import java.io.File
import java.nio.charset.StandardCharsets
import java.util.concurrent.ConcurrentHashMap
import java.util.concurrent.LinkedBlockingQueue
import java.util.concurrent.TimeUnit
import java.util.concurrent.atomic.AtomicInteger

/** Public Java-facing callback used by the embedded Python runner. */
class PythonOutputBridge(private val handler: (String, String) -> Unit) {
    fun onOutput(kind: String, text: String) {
        handler(kind, text)
    }
}

/** Bridges Flutter process requests to embedded CPython or ordinary Android processes. */
class PtyPlugin : FlutterPlugin, MethodChannel.MethodCallHandler {
    private lateinit var channel: MethodChannel
    private lateinit var context: Context
    private val sessions = ConcurrentHashMap<Int, Session>()
    private val pythonSessions = ConcurrentHashMap<Int, EmbeddedPythonSession>()
    private val nextId = AtomicInteger(1)
    private val worker = HandlerThread("androipy-process-worker").apply { start() }
    private val workerHandler = Handler(worker.looper)
    private val mainHandler = Handler(Looper.getMainLooper())

    override fun onAttachedToEngine(flutterPluginBinding: FlutterPlugin.FlutterPluginBinding) {
        context = flutterPluginBinding.applicationContext
        channel = MethodChannel(flutterPluginBinding.binaryMessenger, "com.androipy/pty")
        channel.setMethodCallHandler(this)
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "start" -> {
                val cmd = call.argument<String>("cmd") ?: "/system/bin/sh"
                val args = call.argument<List<String>>("args") ?: emptyList()
                val cwd = call.argument<String>("cwd") ?: "/"
                val env = call.argument<Map<String, String>>("env") ?: emptyMap()
                workerHandler.post {
                    try {
                        val id = when {
                            isPythonCommand(cmd) -> startEmbeddedPython(args, cwd, env)
                            File(cmd).name == "pip" -> startPipNotice(args)
                            else -> startSession(cmd, args.toTypedArray(), cwd, env)
                        }
                        mainHandler.post { result.success(id) }
                    } catch (e: Exception) {
                        mainHandler.post {
                            result.error("PTY_START_FAILED", e.message, null)
                        }
                    }
                }
            }
            "write" -> {
                val id = call.argument<Int>("id") ?: -1
                val data = call.argument<ByteArray>("data")
                pythonSessions[id]?.write(data)
                sessions[id]?.write(data)
                result.success(null)
            }
            "resize" -> {
                val id = call.argument<Int>("id") ?: -1
                val cols = call.argument<Int>("cols") ?: 80
                val rows = call.argument<Int>("rows") ?: 24
                sessions[id]?.resize(cols, rows)
                result.success(null)
            }
            "kill" -> {
                val id = call.argument<Int>("id") ?: -1
                sessions.remove(id)?.destroy()
                pythonSessions.remove(id)?.destroy()
                result.success(null)
            }
            else -> result.notImplemented()
        }
    }

    private fun isPythonCommand(cmd: String): Boolean {
        val name = File(cmd).name
        return name == "python" || name == "python3" || name == "python3.11"
    }

    private fun startEmbeddedPython(
        args: List<String>,
        cwd: String,
        env: Map<String, String>
    ): Int {
        val id = nextId.getAndIncrement()
        val session = EmbeddedPythonSession(id, args, cwd, env, false)
        pythonSessions[id] = session
        session.start()
        return id
    }

    private fun startPipNotice(args: List<String>): Int {
        val id = nextId.getAndIncrement()
        val session = EmbeddedPythonSession(id, args, "", emptyMap(), true)
        pythonSessions[id] = session
        session.start()
        return id
    }

    private fun startSession(
        cmd: String,
        args: Array<String>,
        cwd: String,
        env: Map<String, String>
    ): Int {
        val pb = ProcessBuilder(mutableListOf(cmd).apply { addAll(args) })
        pb.directory(File(cwd))
        pb.environment().putAll(env)
        pb.redirectErrorStream(false)
        val process = pb.start()
        val id = nextId.getAndIncrement()
        val session = Session(id, process, channel)
        sessions[id] = session
        session.start()
        return id
    }

    private fun python(): Python {
        synchronized(Python::class.java) {
            if (!Python.isStarted()) {
                Python.start(AndroidPlatform(context))
            }
        }
        return Python.getInstance()
    }

    private fun callRunner(method: String, vararg args: Any?): JSONObject {
        val encoded = python().getModule("androipy_runner").callAttr(method, *args).toString()
        return JSONObject(encoded)
    }

    /** Pass argument lists as JSON, avoiding Kotlin collection proxies in Python. */
    private fun encodeArgs(args: List<String>): String {
        val json = JSONArray()
        args.forEach { json.put(it) }
        return json.toString()
    }

    private fun emit(id: Int, kind: String, text: String) {
        emit(id, kind, text.toByteArray(StandardCharsets.UTF_8))
    }

    private fun emit(id: Int, kind: String, data: ByteArray) {
        mainHandler.post {
            try {
                channel.invokeMethod("onData", mapOf("id" to id, "kind" to kind, "data" to data))
            } catch (_: Exception) {
            }
        }
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        channel.setMethodCallHandler(null)
        sessions.values.forEach { it.destroy() }
        sessions.clear()
        pythonSessions.values.forEach { it.destroy() }
        pythonSessions.clear()
        worker.quitSafely()
    }

    private inner class EmbeddedPythonSession(
        private val id: Int,
        private val args: List<String>,
        private val cwd: String,
        private val env: Map<String, String>,
        private val pipRequest: Boolean
    ) {
        @Volatile private var closed = false
        private val inputLines = LinkedBlockingQueue<String>()
        private val currentLine = StringBuilder()
        private var previousWasCarriageReturn = false
        private val thread = Thread({ runSession() }, "python-session-$id")

        fun start() = thread.start()

        @Synchronized
        fun write(data: ByteArray?) {
            if (data == null || closed) return
            val text = String(data, StandardCharsets.UTF_8)
            for (ch in text) {
                when (ch) {
                    '\r' -> {
                        emit(id, "out", "\r\n")
                        inputLines.offer(currentLine.toString())
                        currentLine.setLength(0)
                        previousWasCarriageReturn = true
                    }
                    '\n' -> {
                        if (!previousWasCarriageReturn) {
                            emit(id, "out", "\r\n")
                            inputLines.offer(currentLine.toString())
                            currentLine.setLength(0)
                        }
                        previousWasCarriageReturn = false
                    }
                    '\u0003' -> {
                        currentLine.setLength(0)
                        emit(id, "out", "^C\r\n>>> ")
                        previousWasCarriageReturn = false
                    }
                    '\u007f', '\b' -> {
                        if (currentLine.isNotEmpty()) {
                            currentLine.setLength(currentLine.length - 1)
                            emit(id, "out", "\b \b")
                        }
                        previousWasCarriageReturn = false
                    }
                    '\u001b' -> previousWasCarriageReturn = false
                    else -> {
                        currentLine.append(ch)
                        emit(id, "out", ch.toString())
                        previousWasCarriageReturn = false
                    }
                }
            }
        }

        private fun runSession() {
            try {
                if (pipRequest) {
                    emit(
                        id,
                        "err",
                        "Runtime pip installation is not enabled. Add the package to the Chaquopy pip block and rebuild the APK.\r\n"
                    )
                    emit(id, "done", ByteArray(0))
                    return
                }

                if (args.isEmpty() || args.firstOrNull() == "-i") {
                    runRepl()
                } else {
                    runProgram()
                }
            } catch (e: Exception) {
                emit(id, "err", "Python runtime error: ${e.message ?: e.javaClass.simpleName}\r\n")
                emit(id, "done", ByteArray(0))
            } finally {
                if (!pipRequest && (args.isEmpty() || args.firstOrNull() == "-i")) {
                    try {
                        callRunner("end_repl", id.toString())
                    } catch (_: Exception) {
                    }
                }
                pythonSessions.remove(id, this)
            }
        }

        private fun runProgram() {
            val response = when {
                args[0] == "-c" -> callRunner("run_code", args.drop(1).joinToString(" "), cwd)
                args[0] == "-m" && args.size > 1 ->
                    callRunner("run_module", args[1], encodeArgs(args.drop(2)), cwd)
                args[0] == "--version" || args[0] == "-V" ->
                    JSONObject().put(
                        "stdout",
                        python().getModule("androipy_runner").callAttr("health_check").toString() + "\n"
                    )
                        .put("stderr", "")
                else -> null
            }

            if (response == null) {
                runFileInBackground(args[0], args.drop(1))
            } else {
                val output = response.optString("stdout") + response.optString("stderr")
                if (output.isNotEmpty()) {
                    emit(id, "out", output)
                } else {
                    emit(id, "out", ByteArray(0))
                }
                // An empty final event lets the editor know that a silent script finished.
                emit(id, "done", ByteArray(0))
            }
        }

        private fun runFileInBackground(path: String, fileArgs: List<String>) {
            val outputBridge = PythonOutputBridge { kind, text ->
                if (kind == "done") {
                    closed = true
                    emit(id, "done", ByteArray(0))
                } else {
                    emit(id, kind, text)
                }
            }
            val response = callRunner(
                "run_file_background",
                id.toString(),
                path,
                encodeArgs(fileArgs),
                cwd,
                outputBridge,
                JSONObject(env).toString()
            )
            val startupError = response.optString("stderr")
            if (startupError.isNotEmpty()) emit(id, "err", startupError)

            while (!closed) {
                try {
                    Thread.sleep(100)
                } catch (_: InterruptedException) {
                    if (closed) break
                }
            }
        }

        private fun runRepl() {
            callRunner("start_repl", id.toString(), cwd)
            emit(id, "out", "AndroiPy Python 3.11 (embedded)\r\n>>> ")
            while (!closed) {
                val line = inputLines.poll(250, TimeUnit.MILLISECONDS) ?: continue
                val response = callRunner("repl_push", id.toString(), line)
                val output = response.optString("stdout") + response.optString("stderr")
                if (output.isNotEmpty()) emit(id, "out", output.replace("\n", "\r\n"))
                emit(id, "out", if (response.optBoolean("more")) "... " else ">>> ")
            }
        }

        fun destroy() {
            closed = true
            thread.interrupt()
            workerHandler.post {
                try {
                    callRunner("stop_background", id.toString())
                } catch (_: Exception) {
                }
            }
        }
    }

    private inner class Session(
        val id: Int,
        val process: Process,
        val channel: MethodChannel
    ) {
        private val outThread = Thread { pump(process.inputStream, "out") }
        private val errThread = Thread { pump(process.errorStream, "err") }

        fun start() {
            outThread.start()
            errThread.start()
        }

        private fun pump(stream: java.io.InputStream, kind: String) {
            val buf = ByteArray(4096)
            try {
                while (true) {
                    val n = stream.read(buf)
                    if (n <= 0) break
                    val chunk = buf.copyOf(n)
                    mainHandler.post {
                        channel.invokeMethod("onData", mapOf("id" to id, "kind" to kind, "data" to chunk))
                    }
                }
            } catch (_: Exception) {
            }
        }

        fun write(data: ByteArray?) {
            if (data == null) return
            try {
                process.outputStream.write(data)
                process.outputStream.flush()
            } catch (_: Exception) {
            }
        }

        fun resize(cols: Int, rows: Int) {
            // ProcessBuilder has no native PTY dimensions; kept for the Flutter API contract.
        }

        fun destroy() {
            try {
                process.destroyForcibly()
            } catch (_: Exception) {
            }
        }
    }
}
