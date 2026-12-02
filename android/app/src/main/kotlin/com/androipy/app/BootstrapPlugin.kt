package com.androipy.app

import android.content.Context
import com.chaquo.python.Python
import com.chaquo.python.android.AndroidPlatform
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

/** Starts the embedded CPython runtime and exposes the app-private workspace root. */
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
                try {
                    if (!Python.isStarted()) {
                        Python.start(AndroidPlatform(context))
                    }
                    val version = Python.getInstance()
                        .getModule("androipy_runner")
                        .callAttr("health_check")
                        .toString()
                    result.success(version)
                } catch (e: Exception) {
                    result.error("PYTHON_START_FAILED", e.message, null)
                }
            }
            "getVersion" -> result.success("CPython 3.11 / Chaquopy 17.2.0")
            else -> result.notImplemented()
        }
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        channel.setMethodCallHandler(null)
    }
}
