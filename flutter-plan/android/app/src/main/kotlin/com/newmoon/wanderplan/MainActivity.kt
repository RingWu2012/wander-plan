package com.newmoon.wanderplan

import android.content.ContentValues
import android.os.Build
import android.os.Environment
import android.provider.MediaStore
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.embedding.android.FlutterActivity
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.FileInputStream

class MainActivity: FlutterActivity() {
  private val mediaChannelName = "wander_plan/media"

  override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
    super.configureFlutterEngine(flutterEngine)

    MethodChannel(flutterEngine.dartExecutor.binaryMessenger, mediaChannelName)
      .setMethodCallHandler { call, result ->
        when (call.method) {
          "saveImageToPhotos" -> {
            val path = call.argument<String>("path")
            val name = call.argument<String>("name")
            if (path.isNullOrBlank()) {
              result.error("invalid_args", "Missing image path", null)
              return@setMethodCallHandler
            }
            runCatching {
              saveImageToPhotos(path, name ?: "wander_poster.png")
            }.onSuccess {
              result.success(it)
            }.onFailure { error ->
              result.error("save_failed", error.message, null)
            }
          }
          else -> result.notImplemented()
        }
      }
  }

  private fun saveImageToPhotos(path: String, name: String): Boolean {
    val sourceFile = File(path)
    require(sourceFile.exists()) { "Image file not found" }

    val resolver = applicationContext.contentResolver
    val values = ContentValues().apply {
      put(MediaStore.Images.Media.DISPLAY_NAME, name)
      put(MediaStore.Images.Media.MIME_TYPE, "image/png")
      if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
        put(
          MediaStore.Images.Media.RELATIVE_PATH,
          "${Environment.DIRECTORY_PICTURES}/WanderPlan"
        )
        put(MediaStore.Images.Media.IS_PENDING, 1)
      }
    }

    val uri = resolver.insert(MediaStore.Images.Media.EXTERNAL_CONTENT_URI, values)
      ?: error("Failed to create gallery record")

    resolver.openOutputStream(uri)?.use { output ->
      FileInputStream(sourceFile).use { input ->
        input.copyTo(output)
      }
    } ?: error("Failed to open gallery output stream")

    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
      val completed = ContentValues().apply {
        put(MediaStore.Images.Media.IS_PENDING, 0)
      }
      resolver.update(uri, completed, null, null)
    }
    return true
  }
}
