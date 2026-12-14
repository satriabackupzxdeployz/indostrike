package com.satria.indostrike

import android.content.Context
import android.hardware.Camera
import android.os.Build
import com.google.ar.core.ArCoreApk

object ArSupport {
    fun describe(context: Context): Map<String, Any> {
        val availability = try {
            ArCoreApk.getInstance().checkAvailability(context)
        } catch (error: Throwable) {
            ArCoreApk.Availability.UNSUPPORTED_DEVICE_NOT_CAPABLE
        }
        val hasRearCamera = try {
            val info = Camera.CameraInfo()
            (0 until Camera.getNumberOfCameras()).any { index ->
                Camera.getCameraInfo(index, info)
                info.facing == Camera.CameraInfo.CAMERA_FACING_BACK
            }
        } catch (error: Throwable) {
            context.packageManager.hasSystemFeature(android.content.pm.PackageManager.FEATURE_CAMERA)
        }
        return mapOf(
            "arCoreSupported" to (availability == ArCoreApk.Availability.SUPPORTED_INSTALLED),
            "availability" to availability.name,
            "hasRearCamera" to hasRearCamera,
            "sdkInt" to Build.VERSION.SDK_INT,
            "device" to "${Build.MANUFACTURER} ${Build.MODEL}",
        )
    }
}
