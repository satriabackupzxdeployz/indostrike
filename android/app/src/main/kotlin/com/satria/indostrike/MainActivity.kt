package com.satria.indostrike

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val messenger = flutterEngine.dartExecutor.binaryMessenger

        flutterEngine.platformViewsController.registry.registerViewFactory(
            AR_VIEW_TYPE,
            ArViewFactory(messenger, this),
        )

        MethodChannel(messenger, DEVICE_CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "checkArSupport" -> result.success(ArSupport.describe(this))
                else -> result.notImplemented()
            }
        }
    }

    companion object {
        const val AR_VIEW_TYPE = "com.satria.indostrike/ar_view"
        const val DEVICE_CHANNEL = "com.satria.indostrike/device"
    }
}
