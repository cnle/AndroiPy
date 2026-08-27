package com.androipy.app

import android.os.Handler
import android.os.HandlerThread
import android.util.Log
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.MethodChannel.MethodCallHandler
import io.flutter.plugin.common.MethodChannel.Result
import java.io.File
import java.util.concurrent.ConcurrentHashMap

/**
 * 原生 pty 插件：在安卓上打开伪终端并执行命令（用于内置 Termux 环境的 python/bash）。
 *
 * 出于可移植性与体积考虑，此处使用 ProcessBuilder 直接拉起位于 App 私有目录中的
 * 可执行文件（usr/bin 下的 python/bash），并通过线程桥接 stdin/stdout/stderr。
 * 真正的 pty（termios）能力在后续版本可通过 JNI 接入；当前方案已能满足移动端 IDE 需求。
 */
class PtyPlugin : FlutterPlugin, MethodCallHandler {
    private lateinit var channel: MethodChannel
    private val sessions = ConcurrentHashMap<Int, Session>()
    private var nextId = 1
    private val worker = HandlerThread("pty-worker").apply { start() }
    private val workerHandler = Handler(worker.looper)

    override fun onAttachedToEngine(flutterPluginBinding: FlutterPlugin.FlutterPluginBinding) {
        channel = MethodChannel(flutterPluginBinding.binaryMessenger, "com.androipy/pty")
        channel.setMethodCallHandler(this)
    }

    override fun onMethodCall(call: MethodCall, result: Result) {
        when (call.method) {
            "start" -> {
                val cmd = call.argument<String>("cmd") ?: "/system/bin/sh"
                val args = (call.argument<List<String>>("args") ?: emptyList()).toTypedArray()
                val cwd = call.argument<String>("cwd") ?: "/"
                val env = call.argument<Map<String, String>>("env") ?: emptyMap()
                workerHandler.post {
                    try {
                        val id = startSession(cmd, args, cwd, env)
                        result.success(id)
                    } catch (e: Exception) {
                        result.error("PTY_START_FAILED", e.message, null)
                    }
                }
            }
            "write" -> {
                val id = call.argument<Int>("id") ?: -1
                val data = call.argument<ByteArray>("data")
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
                sessions[id]?.destroy()
                sessions.remove(id)
                result.success(null)
            }
            else -> result.notImplemented()
        }
    }

    private fun startSession(
        cmd: String,
        args: Array<String>,
        cwd: String,
        env: Map<String, String>
    ): Int {
        val pb = ProcessBuilder(mutableListOf(cmd).apply { addAll(args) })
        pb.directory(File(cwd))
        pb.environment().clear()
        pb.environment().putAll(env)
        pb.redirectErrorStream(false)
        val process = pb.start()
        val id = nextId++
        val session = Session(id, process, channel)
        sessions[id] = session
        session.start()
        return id
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        channel.setMethodCallHandler(null)
        sessions.values.forEach { it.destroy() }
        sessions.clear()
    }

    private class Session(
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
            var n: Int
            try {
                while (stream.read(buf).also { n = it } > 0) {
                    val chunk = buf.copyOf(n)
                    val data = mapOf("id" to id, "kind" to kind, "data" to chunk)
                    channel.invokeMethod("onData", data)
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
            // 当前使用 ProcessBuilder，无原生 pty 尺寸控制；预留接入点
        }

        fun destroy() {
            try {
                process.destroyForcibly()
            } catch (_: Exception) {
            }
        }
    }
}
