package com.example.gemini_demo

import android.app.NotificationManager
import android.content.Context
import android.content.Intent
import android.os.Build
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity: FlutterActivity() {
  private val CHANNEL = "focus_mode/dnd"

  override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
    super.configureFlutterEngine(flutterEngine)

    MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).setMethodCallHandler { call, result ->
      when (call.method) {
        "hasDndPermission" -> result.success(hasDndPermission())
        "enableDnd" -> result.success(enableDnd())
        "disableDnd" -> result.success(disableDnd())
        else -> result.notImplemented()
      }
    }
  }

  private fun hasDndPermission(): Boolean {
    val nm = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
    // isNotificationPolicyAccessGranted requires API 23+
    return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
      nm.isNotificationPolicyAccessGranted
    } else {
      false
    }
  }

  private fun enableDnd(): Boolean {
    val nm = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
      if (!nm.isNotificationPolicyAccessGranted) {
        // open settings so user can grant access
        val intent = Intent(Settings.ACTION_NOTIFICATION_POLICY_ACCESS_SETTINGS)
        intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        startActivity(intent)
        return false // permission not granted yet; we opened settings
      }
      // set DND to none (total silence)
      nm.setInterruptionFilter(NotificationManager.INTERRUPTION_FILTER_NONE)
      return true
    }
    return false
  }

  private fun disableDnd(): Boolean {
    val nm = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
      if (!nm.isNotificationPolicyAccessGranted) {
        // can't toggle without permission
        return false
      }
      // restore normal interruptions
      nm.setInterruptionFilter(NotificationManager.INTERRUPTION_FILTER_ALL)
      return true
    }
    return false
  }
}

