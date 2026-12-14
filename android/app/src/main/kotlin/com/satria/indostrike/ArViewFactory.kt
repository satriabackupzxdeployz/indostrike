package com.satria.indostrike

import android.app.Activity
import android.content.Context
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.StandardMessageCodec
import io.flutter.plugin.platform.PlatformView
import io.flutter.plugin.platform.PlatformViewFactory

class ArViewFactory(
    private val messenger: BinaryMessenger,
    private val activity: Activity,
) : PlatformViewFactory(StandardMessageCodec.INSTANCE) {

    @Suppress("UNCHECKED_CAST")
    override fun create(context: Context, viewId: Int, args: Any?): PlatformView {
        val params = (args as? Map<String, Any?>).orEmpty()
        return ArView(activity, context, messenger, viewId, params)
    }
}
