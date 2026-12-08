package com.example.user_feedback_app

import android.Manifest
import android.content.ContentValues
import android.content.pm.PackageManager
import android.media.MediaScannerConnection
import android.net.Uri
import android.os.Build
import android.os.Environment
import android.provider.MediaStore
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.FileInputStream
import java.io.FileOutputStream

class MainActivity : FlutterFragmentActivity() {
    companion object {
        private const val CHANNEL = "com.example.user_feedback_app/scoped_storage"
        private const val REQUEST_LEGACY_STORAGE = 4102
    }

    private var pendingCall: MethodCall? = null
    private var pendingResult: MethodChannel.Result? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "saveToDownloads" -> handleSaveToDownloads(call, result)
                    else -> result.notImplemented()
                }
            }
    }

    private fun handleSaveToDownloads(call: MethodCall, result: MethodChannel.Result) {
        val fileName = call.argument<String>("fileName")
        val sourcePath = call.argument<String>("sourcePath")
        val bytes = call.argument<ByteArray>("bytes")

        if (fileName.isNullOrBlank() || (sourcePath == null && bytes == null)) {
            result.error(
                "INVALID_ARGS",
                "fileName and either sourcePath or bytes are required.",
                null
            )
            return
        }

        // Android 10+ (API 29+) writes directly to MediaStore.Downloads without
        // needing WRITE_EXTERNAL_STORAGE. On API <= 28, request legacy permission.
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.Q) {
            val granted = ContextCompat.checkSelfPermission(
                this,
                Manifest.permission.WRITE_EXTERNAL_STORAGE
            ) == PackageManager.PERMISSION_GRANTED
            if (!granted) {
                pendingCall = call
                pendingResult = result
                ActivityCompat.requestPermissions(
                    this,
                    arrayOf(Manifest.permission.WRITE_EXTERNAL_STORAGE),
                    REQUEST_LEGACY_STORAGE
                )
                return
            }
        }

        executeSave(call, result)
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode == REQUEST_LEGACY_STORAGE) {
            val call = pendingCall
            val result = pendingResult
            pendingCall = null
            pendingResult = null

            if (call != null && result != null) {
                val granted = grantResults.isNotEmpty() &&
                    grantResults[0] == PackageManager.PERMISSION_GRANTED
                if (granted) {
                    executeSave(call, result)
                } else {
                    result.error(
                        "PERMISSION_DENIED",
                        "Storage permission is required on Android 9 and below to save to Downloads.",
                        null
                    )
                }
            }
        }
    }

    private fun executeSave(call: MethodCall, result: MethodChannel.Result) {
        val fileName = call.argument<String>("fileName")!!
        val mimeType = call.argument<String>("mimeType") ?: "application/octet-stream"
        val subFolder = call.argument<String>("subFolder") ?: "General"
        val sourcePath = call.argument<String>("sourcePath")
        val bytes = call.argument<ByteArray>("bytes")

        try {
            val saved = saveFileToDownloads(
                fileName = fileName,
                mimeType = mimeType,
                subFolder = subFolder,
                sourcePath = sourcePath,
                bytes = bytes
            )
            result.success(saved)
        } catch (e: Exception) {
            result.error("STORAGE_ERROR", e.localizedMessage ?: e.toString(), null)
        }
    }

    private fun saveFileToDownloads(
        fileName: String,
        mimeType: String,
        subFolder: String,
        sourcePath: String?,
        bytes: ByteArray?
    ): Map<String, String> {
        val relativeFolder = "${Environment.DIRECTORY_DOWNLOADS}/UserFeedback/$subFolder"

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            val resolver = applicationContext.contentResolver
            val contentValues = ContentValues().apply {
                put(MediaStore.MediaColumns.DISPLAY_NAME, fileName)
                put(MediaStore.MediaColumns.MIME_TYPE, mimeType)
                put(MediaStore.MediaColumns.RELATIVE_PATH, relativeFolder)
                put(MediaStore.MediaColumns.IS_PENDING, 1)
            }

            val collection = MediaStore.Downloads.EXTERNAL_CONTENT_URI
            val itemUri = resolver.insert(collection, contentValues)
                ?: throw IllegalStateException("Failed to create MediaStore entry for $fileName")

            try {
                resolver.openOutputStream(itemUri)?.use { output ->
                    if (bytes != null) {
                        output.write(bytes)
                    } else if (sourcePath != null) {
                        FileInputStream(File(sourcePath)).use { input ->
                            input.copyTo(output)
                        }
                    }
                    output.flush()
                } ?: throw IllegalStateException("Failed to open output stream for $itemUri")

                contentValues.clear()
                contentValues.put(MediaStore.MediaColumns.IS_PENDING, 0)
                resolver.update(itemUri, contentValues, null, null)

                return mapOf(
                    "uri" to itemUri.toString(),
                    "displayPath" to "Downloads/UserFeedback/$subFolder/$fileName"
                )
            } catch (e: Exception) {
                resolver.delete(itemUri, null, null)
                throw e
            }
        } else {
            @Suppress("DEPRECATION")
            val downloadsDir = Environment.getExternalStoragePublicDirectory(
                Environment.DIRECTORY_DOWNLOADS
            )
            val targetDir = File(downloadsDir, "UserFeedback/$subFolder")
            if (!targetDir.exists() && !targetDir.mkdirs()) {
                throw IllegalStateException("Unable to create directory: ${targetDir.absolutePath}")
            }

            val targetFile = File(targetDir, fileName)
            FileOutputStream(targetFile).use { output ->
                if (bytes != null) {
                    output.write(bytes)
                } else if (sourcePath != null) {
                    FileInputStream(File(sourcePath)).use { input ->
                        input.copyTo(output)
                    }
                }
                output.flush()
            }

            MediaScannerConnection.scanFile(
                applicationContext,
                arrayOf(targetFile.absolutePath),
                arrayOf(mimeType),
                null
            )

            return mapOf(
                "uri" to Uri.fromFile(targetFile).toString(),
                "displayPath" to targetFile.absolutePath
            )
        }
    }
}
