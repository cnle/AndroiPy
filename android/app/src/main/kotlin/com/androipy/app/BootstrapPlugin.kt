package com.androipy.app

import android.content.Context
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.File

/**
 * bootstrap 插件：提供 App 私有数据目录，以及首启解压入口（占位实现）。
 * 真实工程中 assets 内的 usr.tar 由构建脚本注入，这里仅返回目录并标记就绪。
 */
class BootstrapPlugin : FlutterPlugin, MethodChannel.MethodCallHandler {
    private lateinit var channel: MethodChannel
    private lateinit var context: Context

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        context = binding.applicationContext
        channel = MethodChannel(binding.binaryMessenger, "com.androipy/bootstrap")
        channel.setMethodCallHandler(this)
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "getDataDir" -> {
                val dir = context.getDir("data", Context.MODE_PRIVATE)
                result.success(dir.absolutePath)
            }
            "ensureBootstrap" -> {
                // 真实实现：拷贝 assets/python_bootstrap/usr.tar 并解压到 dataDir/python_env
                result.success(null)
            }
            "getVersion" -> result.success("0.1.0")
            else -> result.notImplemented()
        }
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        channel.setMethodCallHandler(null)
    }
}
