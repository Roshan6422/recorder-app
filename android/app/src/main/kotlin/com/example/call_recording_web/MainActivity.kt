package com.example.call_recording_web

import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.os.Environment
import android.util.Log
import androidx.annotation.NonNull
import androidx.documentfile.provider.DocumentFile
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import android.media.MediaPlayer
import java.io.File
import java.util.*

class MainActivity: FlutterActivity() {
    private val CHANNEL = "com.voicelog/record"
    private var pendingResult: MethodChannel.Result? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        // Clean up old recordings on app start
        autoDeleteOldRecordings()
    }

    override fun configureFlutterEngine(@NonNull flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).setMethodCallHandler {
            call, result ->
            when (call.method) {
                "startRecording" -> {
                    startRecordingService()
                    result.success(true)
                }
                "startBackgroundService" -> {
                    startBackgroundService()
                    result.success(true)
                }
                "stopRecording" -> {
                    stopRecordingService()
                    result.success(true)
                }
                "isRecording" -> {
                    result.success(RecordingService.isRecording)
                }
                "setAutoRecord" -> {
                    val enabled = call.argument<Boolean>("enabled") ?: true
                    val sharedPrefs = getSharedPreferences("VoiceLogPrefs", Context.MODE_PRIVATE)
                    sharedPrefs.edit().putBoolean("auto_record_enabled", enabled).apply()
                    result.success(true)
                }
                "isAutoRecordEnabled" -> {
                    val sharedPrefs = getSharedPreferences("VoiceLogPrefs", Context.MODE_PRIVATE)
                    val enabled = sharedPrefs.getBoolean("auto_record_enabled", true)
                    result.success(enabled)
                }
                "setNotificationVisible" -> {
                    val visible = call.argument<Boolean>("visible") ?: true
                    toggleNotificationVisibility(visible)
                    result.success(true)
                }
                "isNotificationVisible" -> {
                    result.success(RecordingService.isNotificationVisible)
                }
                "getRecordings" -> {
                    autoDeleteOldRecordings() // Clean up before fetching
                    val recordings = getRecordingsList()
                    result.success(recordings)
                }
                "deleteRecording" -> {
                    val path = call.argument<String>("path")
                    if (path != null) {
                        if (path.startsWith("content://")) {
                            val uri = Uri.parse(path)
                            val file = DocumentFile.fromSingleUri(this, uri)
                            if (file != null && file.exists()) {
                                val deleted = file.delete()
                                result.success(deleted)
                            } else {
                                result.success(false)
                            }
                        } else {
                            val deleted = deleteRecordingFile(path)
                            result.success(deleted)
                        }
                    } else {
                        result.error("INVALID_PATH", "Path is null", null)
                    }
                }
                "toggleImportant" -> {
                    val path = call.argument<String>("path")
                    if (path != null) {
                        if (path.startsWith("content://")) {
                            val uri = Uri.parse(path)
                            val file = DocumentFile.fromSingleUri(this, uri)
                            if (file != null && file.exists()) {
                                val sharedPrefs = getSharedPreferences("VoiceLogPrefs", Context.MODE_PRIVATE)
                                val starredKey = "star_${file.name}"
                                val current = sharedPrefs.getBoolean(starredKey, false)
                                sharedPrefs.edit().putBoolean(starredKey, !current).apply()
                                result.success(path)
                            } else {
                                result.error("FILE_NOT_FOUND", "SAF file not found", null)
                            }
                        } else {
                            val newPath = toggleImportantFlag(path)
                            if (newPath != null) {
                                result.success(newPath)
                            } else {
                                result.error("RENAME_FAILED", "Failed to rename file", null)
                            }
                        }
                    } else {
                        result.error("INVALID_PATH", "Path is null", null)
                    }
                }
                "playPlayback" -> {
                    val path = call.argument<String>("path")
                    if (path != null) {
                        val success = playPlayback(path)
                        result.success(success)
                    } else {
                        result.error("INVALID_PATH", "Path is null", null)
                    }
                }
                "pausePlayback" -> {
                    val success = pausePlayback()
                    result.success(success)
                }
                "stopPlayback" -> {
                    val success = stopPlayback()
                    result.success(success)
                }
                "getPlaybackPosition" -> {
                    result.success(getPlaybackPosition())
                }
                "getPlaybackDuration" -> {
                    result.success(getPlaybackDuration())
                }
                "seekPlayback" -> {
                    val position = call.argument<Int>("position") ?: 0
                    val success = seekPlayback(position)
                    result.success(success)
                }
                "isPlaybackPlaying" -> {
                    result.success(isPlaybackPlaying())
                }
                "linkNativeFolder" -> {
                    pendingResult = result
                    val intent = Intent(Intent.ACTION_OPEN_DOCUMENT_TREE)
                    startActivityForResult(intent, 2002)
                }
                "getLinkedNativeFolder" -> {
                    val sharedPrefs = getSharedPreferences("VoiceLogPrefs", Context.MODE_PRIVATE)
                    val linkedUriStr = sharedPrefs.getString("linked_native_uri", null)
                    result.success(linkedUriStr != null)
                }
                "unlinkNativeFolder" -> {
                    val sharedPrefs = getSharedPreferences("VoiceLogPrefs", Context.MODE_PRIVATE)
                    sharedPrefs.edit().remove("linked_native_uri").apply()
                    result.success(true)
                }
                "openTTSSettings" -> {
                    try {
                        val intent = Intent("com.android.settings.TTS_SETTINGS")
                        intent.flags = Intent.FLAG_ACTIVITY_NEW_TASK
                        startActivity(intent)
                        result.success(true)
                    } catch (e: Exception) {
                        result.success(false)
                    }
                }
                "openAccessibilitySettings" -> {
                    try {
                        val intent = Intent(android.provider.Settings.ACTION_ACCESSIBILITY_SETTINGS)
                        intent.flags = Intent.FLAG_ACTIVITY_NEW_TASK
                        startActivity(intent)
                        result.success(true)
                    } catch (e: Exception) {
                        result.success(false)
                    }
                }
                else -> {
                    result.notImplemented()
                }
            }
        }
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode == 2002) {
            val result = pendingResult
            pendingResult = null
            if (resultCode == RESULT_OK && data != null) {
                val treeUri = data.data
                if (treeUri != null) {
                    val takeFlags: Int = Intent.FLAG_GRANT_READ_URI_PERMISSION or
                            Intent.FLAG_GRANT_WRITE_URI_PERMISSION
                    try {
                        contentResolver.takePersistableUriPermission(treeUri, takeFlags)
                        val sharedPrefs = getSharedPreferences("VoiceLogPrefs", Context.MODE_PRIVATE)
                        sharedPrefs.edit().putString("linked_native_uri", treeUri.toString()).apply()
                        result?.success(true)
                    } catch (e: Exception) {
                        Log.e("VoiceLog", "Failed to take persistable URI permission", e)
                        result?.error("PERMISSION_FAILED", e.message, null)
                    }
                } else {
                    result?.success(false)
                }
            } else {
                result?.success(false)
            }
        }
    }

    private fun startRecordingService() {
        val serviceIntent = Intent(this, RecordingService::class.java).apply {
            action = RecordingService.ACTION_START
        }
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            startForegroundService(serviceIntent)
        } else {
            startService(serviceIntent)
        }
    }

    private fun startBackgroundService() {
        val serviceIntent = Intent(this, RecordingService::class.java).apply {
            action = RecordingService.ACTION_SHOW
        }
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            startForegroundService(serviceIntent)
        } else {
            startService(serviceIntent)
        }
    }

    private fun stopRecordingService() {
        val serviceIntent = Intent(this, RecordingService::class.java).apply {
            action = RecordingService.ACTION_STOP
        }
        startService(serviceIntent)
    }

    private fun toggleNotificationVisibility(visible: Boolean) {
        val action = if (visible) RecordingService.ACTION_SHOW else RecordingService.ACTION_HIDE
        val serviceIntent = Intent(this, RecordingService::class.java).apply {
            this.action = action
        }
        startService(serviceIntent)
    }

    private fun isAudioFile(name: String): Boolean {
        val lower = name.lowercase(Locale.ROOT)
        return lower.endsWith(".mp3") || lower.endsWith(".m4a") || lower.endsWith(".wav") ||
               lower.endsWith(".amr") || lower.endsWith(".3gp") || lower.endsWith(".ogg")
    }

    private fun getRecordingsList(): List<Map<String, Any>> {
        val list = mutableListOf<Map<String, Any>>()
        val dir = getExternalFilesDir(Environment.DIRECTORY_MUSIC)
        if (dir != null && dir.exists()) {
            val files = dir.listFiles { _, name -> name.startsWith("VoiceLog_") && name.endsWith(".m4a") }
            if (files != null) {
                for (file in files) {
                    val isImportant = file.name.contains("_important")
                    val map = mapOf(
                        "name" to file.name,
                        "path" to file.absolutePath,
                        "size" to file.length(),
                        "isImportant" to isImportant,
                        "timestamp" to file.lastModified()
                    )
                    list.add(map)
                }
            }
        }

        val sharedPrefs = getSharedPreferences("VoiceLogPrefs", Context.MODE_PRIVATE)
        val linkedUriStr = sharedPrefs.getString("linked_native_uri", null)
        if (linkedUriStr != null) {
            try {
                val treeUri = Uri.parse(linkedUriStr)
                val treeFile = DocumentFile.fromTreeUri(this, treeUri)
                if (treeFile != null && treeFile.exists() && treeFile.isDirectory) {
                    val files = treeFile.listFiles()
                    for (file in files) {
                        if (file.isFile && isAudioFile(file.name ?: "")) {
                            val starredKey = "star_${file.name}"
                            val isImportant = sharedPrefs.getBoolean(starredKey, false)
                            val map = mapOf(
                                "name" to (file.name ?: "Unknown"),
                                "path" to file.uri.toString(),
                                "size" to file.length(),
                                "isImportant" to isImportant,
                                "timestamp" to file.lastModified()
                            )
                            list.add(map)
                        }
                    }
                }
            } catch (e: Exception) {
                Log.e("VoiceLog", "Error scanning linked native folder", e)
            }
        }

        list.sortByDescending { it["timestamp"] as Long }
        return list
    }

    private fun toggleImportantFlag(path: String): String? {
        val file = File(path)
        if (!file.exists()) return null

        val dir = file.parentFile ?: return null
        val oldName = file.nameWithoutExtension
        val ext = "m4a"

        val newName = if (oldName.endsWith("_important")) {
            oldName.removeSuffix("_important") + "." + ext
        } else {
            oldName + "_important." + ext
        }

        val newFile = File(dir, newName)
        return if (file.renameTo(newFile)) {
            newFile.absolutePath
        } else {
            null
        }
    }

    private fun deleteRecordingFile(path: String): Boolean {
        val file = File(path)
        return if (file.exists()) {
            file.delete()
        } else {
            false
        }
    }

    private fun autoDeleteOldRecordings() {
        try {
            val dir = getExternalFilesDir(Environment.DIRECTORY_MUSIC)
            if (dir != null && dir.exists()) {
                val files = dir.listFiles { _, name -> name.startsWith("VoiceLog_") && name.endsWith(".m4a") }
                if (files != null) {
                    val now = System.currentTimeMillis()
                    val thirtyDaysInMillis = 30L * 24 * 60 * 60 * 1000 // 30 days
                    for (file in files) {
                        val isImportant = file.name.contains("_important")
                        if (!isImportant) {
                            val diff = now - file.lastModified()
                            if (diff > thirtyDaysInMillis) {
                                val deleted = file.delete()
                                Log.d("VoiceLog", "Auto-deleted old recording: ${file.name}, success: $deleted")
                            }
                        }
                    }
                }
            }

            val sharedPrefs = getSharedPreferences("VoiceLogPrefs", Context.MODE_PRIVATE)
            val linkedUriStr = sharedPrefs.getString("linked_native_uri", null)
            if (linkedUriStr != null) {
                val treeUri = Uri.parse(linkedUriStr)
                val treeFile = DocumentFile.fromTreeUri(this, treeUri)
                if (treeFile != null && treeFile.exists() && treeFile.isDirectory) {
                    val files = treeFile.listFiles()
                    val now = System.currentTimeMillis()
                    val thirtyDaysInMillis = 30L * 24 * 60 * 60 * 1000 // 30 days
                    for (file in files) {
                        if (file.isFile && isAudioFile(file.name ?: "")) {
                            val starredKey = "star_${file.name}"
                            val isImportant = sharedPrefs.getBoolean(starredKey, false)
                            if (!isImportant) {
                                val diff = now - file.lastModified()
                                if (diff > thirtyDaysInMillis) {
                                    val deleted = file.delete()
                                    Log.d("VoiceLog", "Auto-deleted old native recording: ${file.name}, success: $deleted")
                                }
                            }
                        }
                    }
                }
            }
        } catch (e: Exception) {
            Log.e("VoiceLog", "Error running auto delete of old recordings", e)
        }
    }

    private var mediaPlayer: android.media.MediaPlayer? = null
    private var currentPlayingPath: String? = null

    private fun playPlayback(path: String): Boolean {
        try {
            if (mediaPlayer != null && currentPlayingPath == path) {
                mediaPlayer?.start()
                return true
            }

            stopPlayback()

            val mp = android.media.MediaPlayer()
            if (path.startsWith("content://")) {
                mp.setDataSource(this, Uri.parse(path))
            } else {
                mp.setDataSource(path)
            }
            mp.prepare()
            mp.start()
            mediaPlayer = mp
            currentPlayingPath = path
            return true
        } catch (e: Exception) {
            Log.e("VoiceLog", "Error playing playback", e)
            return false
        }
    }

    private fun pausePlayback(): Boolean {
        try {
            mediaPlayer?.pause()
            return true
        } catch (e: Exception) {
            Log.e("VoiceLog", "Error pausing playback", e)
            return false
        }
    }

    private fun stopPlayback(): Boolean {
        try {
            mediaPlayer?.stop()
            mediaPlayer?.release()
            mediaPlayer = null
            currentPlayingPath = null
            return true
        } catch (e: Exception) {
            Log.e("VoiceLog", "Error stopping playback", e)
            return false
        }
    }

    private fun getPlaybackPosition(): Int {
        return mediaPlayer?.currentPosition ?: 0
    }

    private fun getPlaybackDuration(): Int {
        return mediaPlayer?.duration ?: 0
    }

    private fun seekPlayback(position: Int): Boolean {
        try {
            mediaPlayer?.seekTo(position)
            return true
        } catch (e: Exception) {
            Log.e("VoiceLog", "Error seeking playback", e)
            return false
        }
    }

    private fun isPlaybackPlaying(): Boolean {
        return mediaPlayer?.isPlaying ?: false
    }

    override fun onDestroy() {
        stopPlayback()
        super.onDestroy()
    }
}

