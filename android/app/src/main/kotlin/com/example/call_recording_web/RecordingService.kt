package com.example.call_recording_web

import android.app.*
import android.content.Intent
import android.content.Context
import android.media.MediaRecorder
import android.os.Build
import android.os.Environment
import android.os.IBinder
import android.util.Log
import androidx.core.app.NotificationCompat
import java.io.File
import java.io.IOException
import java.text.SimpleDateFormat
import java.util.*
import android.telephony.TelephonyManager
import android.telephony.PhoneStateListener
import android.telephony.TelephonyCallback
import android.os.Handler
import android.os.Looper

class RecordingService : Service() {

    companion object {
        const val TAG = "VoiceLog"
        const val CHANNEL_ID = "voicelog_channel"
        const val NOTIFICATION_ID = 1001
        const val ACTION_START = "com.voicelog.ACTION_START"
        const val ACTION_STOP = "com.voicelog.ACTION_STOP"
        const val ACTION_TOGGLE = "com.voicelog.ACTION_TOGGLE"
        const val ACTION_HIDE = "com.voicelog.ACTION_HIDE"
        const val ACTION_SHOW = "com.voicelog.ACTION_SHOW"
        const val ACTION_AUTO_START = "com.voicelog.ACTION_AUTO_START"

        var isRecording = false
        var isNotificationVisible = true
        var autoRecordEnabled = true
    }

    private var mediaRecorder: MediaRecorder? = null
    private var currentFilePath: String = ""
    private var telephonyManager: TelephonyManager? = null
    private var lastCallState: Int = TelephonyManager.CALL_STATE_IDLE
    private var pendingRecordingStart = false

    override fun onCreate() {
        super.onCreate()
        createNotificationChannel()
        startForegroundServiceNotification()
        setupTelephonyListener()
    }

    private fun startForegroundServiceNotification() {
        showNotification()
    }

    private fun setupTelephonyListener() {
        try {
            telephonyManager = getSystemService(Context.TELEPHONY_SERVICE) as TelephonyManager
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                telephonyManager?.registerTelephonyCallback(
                    mainExecutor,
                    object : TelephonyCallback(), TelephonyCallback.CallStateListener {
                        override fun onCallStateChanged(state: Int) {
                            handleCallState(state)
                        }
                    }
                )
            } else {
                @Suppress("DEPRECATION")
                telephonyManager?.listen(object : PhoneStateListener() {
                    @Deprecated("Deprecated in Java")
                    override fun onCallStateChanged(state: Int, phoneNumber: String?) {
                        handleCallState(state)
                    }
                }, PhoneStateListener.LISTEN_CALL_STATE)
            }
            Log.d(TAG, "Telephony listener setup successful")
        } catch (e: Exception) {
            Log.e(TAG, "Failed to setup telephony listener (missing permissions?)", e)
        }
    }

    private fun handleCallState(state: Int) {
        // GUARD: Prevent duplicate events for the same state
        if (state == lastCallState) {
            Log.d(TAG, "Duplicate call state ignored: $state")
            return
        }
        lastCallState = state

        when (state) {
            TelephonyManager.CALL_STATE_OFFHOOK -> {
                Log.d(TAG, "Call answered - offhook")
                val sharedPrefs = getSharedPreferences("VoiceLogPrefs", Context.MODE_PRIVATE)
                val autoRecord = sharedPrefs.getBoolean("auto_record_enabled", true)
                if (autoRecord && !isRecording && !pendingRecordingStart) {
                    Log.d(TAG, "Auto-record enabled, starting recording")
                    startRecording()
                    showNotification()
                }
            }
            TelephonyManager.CALL_STATE_IDLE -> {
                Log.d(TAG, "Call ended - idle")
                if (isRecording || pendingRecordingStart) {
                    Log.d(TAG, "Stopping ongoing recording")
                    stopRecording()
                }
                stopSelf()  // Remove notification when call ends
            }
            TelephonyManager.CALL_STATE_RINGING -> {
                Log.d(TAG, "Phone ringing")
            }
        }
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        when (intent?.action) {
            ACTION_START -> {
                if (!isRecording && !pendingRecordingStart) {
                    startRecording()
                    showNotification()
                }
            }
            ACTION_AUTO_START -> {
                val sharedPrefs = getSharedPreferences("VoiceLogPrefs", Context.MODE_PRIVATE)
                val autoRecord = sharedPrefs.getBoolean("auto_record_enabled", true)
                if (autoRecord && !isRecording && !pendingRecordingStart) {
                    startRecording()
                    showNotification()
                } else if (!autoRecord) {
                    Log.d(TAG, "Auto-record disabled, not starting")
                    stopSelf()
                }
            }
            ACTION_STOP -> {
                stopRecording()
                stopSelf()
            }
            ACTION_TOGGLE -> {
                if (isRecording || pendingRecordingStart) {
                    stopRecording()
                    stopSelf()
                } else {
                    startRecording()
                    showNotification()
                }
            }
            ACTION_HIDE -> {
                isNotificationVisible = false
                showNotification()
            }
            ACTION_SHOW -> {
                isNotificationVisible = true
                showNotification()
            }
        }
        return START_STICKY
    }

    private fun startRecording() {
        // GUARD: Prevent duplicate recording starts
        if (isRecording || pendingRecordingStart) {
            Log.w(TAG, "startRecording called but already recording/pending, ignoring")
            return
        }

        try {
            val timestamp = SimpleDateFormat("yyyyMMdd_HHmmss", Locale.US).format(Date())
            val dir = getExternalFilesDir(Environment.DIRECTORY_MUSIC)
            if (dir != null && !dir.exists()) {
                dir.mkdirs()
            }
            val file = File(dir, "VoiceLog_$timestamp.m4a")
            currentFilePath = file.absolutePath

            // ============================================================
            // STEP 1: Turn on speakerphone IMMEDIATELY (before recording)
            // ============================================================
            // User requested manual speakerphone control, so we don't force it ON here anymore.
            // enableSpeakerphone(true)

            // ============================================================
            // STEP 2: Delay recording to let audio routing stabilize
            // ============================================================
            pendingRecordingStart = true
            val delayMs = 3000L  // Give user time to manually turn on speaker

            Handler(Looper.getMainLooper()).postDelayed({
                // Check if recording was cancelled (call ended during delay)
                if (!pendingRecordingStart) {
                    Log.d(TAG, "Recording cancelled - call ended before recording started")
                    file.delete()
                    return@postDelayed
                }
                pendingRecordingStart = false

                var recordingStarted = false
                try {
                    if (CallRecordAccessibilityService.instance != null) {
                        CallRecordAccessibilityService.instance?.startRecording(currentFilePath, true)
                        recordingStarted = true
                        Log.d(TAG, "Recording started via AccessibilityService (speaker=ON)")
                    } else {
                        Log.w(TAG, "AccessibilityService not available, trying fallback recorder")
                        recordingStarted = startFallbackRecording(true)
                    }
                } catch (e: Exception) {
                    Log.e(TAG, "Error in delayed recording start", e)
                }

                if (recordingStarted) {
                    isRecording = true
                    Log.d(TAG, "Recording is now active: $currentFilePath")
                    showNotification()
                } else {
                    Log.e(TAG, "Failed to start any recording method")
                    isRecording = false
                    file.delete()
                }
            }, delayMs)

        } catch (e: Exception) {
            Log.e(TAG, "Error initiating recording", e)
            pendingRecordingStart = false
            isRecording = false
        }
    }

    /**
     * Turn speakerphone on/off using setSpeakerphoneOn (works for phone calls on ALL Android versions)
     */
    private fun enableSpeakerphone(on: Boolean) {
        try {
            val audioManager = getSystemService(Context.AUDIO_SERVICE) as android.media.AudioManager
            @Suppress("DEPRECATION")
            audioManager.isSpeakerphoneOn = on
            Log.d(TAG, "Speakerphone ${if (on) "ON" else "OFF"} successfully")
        } catch (ex: Exception) {
            Log.e(TAG, "Failed to ${if (on) "enable" else "disable"} speakerphone", ex)
        }
    }

    private fun startFallbackRecording(speakerphoneOn: Boolean = false): Boolean {
        // When speakerphone is ON: prefer MIC — it captures BOTH sides
        // (user's voice directly + remote caller's voice from the speaker output)
        // When speakerphone is OFF: try VOICE_CALL first (may work on some devices)
        val audioSources = if (speakerphoneOn) {
            intArrayOf(
                MediaRecorder.AudioSource.MIC,
                MediaRecorder.AudioSource.VOICE_COMMUNICATION,
                MediaRecorder.AudioSource.VOICE_RECOGNITION,
                MediaRecorder.AudioSource.VOICE_CALL
            )
        } else {
            intArrayOf(
                MediaRecorder.AudioSource.MIC,
                MediaRecorder.AudioSource.VOICE_RECOGNITION,
                MediaRecorder.AudioSource.VOICE_COMMUNICATION,
                MediaRecorder.AudioSource.VOICE_CALL
            )
        }

        for (source in audioSources) {
            try {
                mediaRecorder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                    MediaRecorder(this)
                } else {
                    @Suppress("DEPRECATION")
                    MediaRecorder()
                }
                mediaRecorder?.apply {
                    setAudioSource(source)
                    setOutputFormat(MediaRecorder.OutputFormat.MPEG_4)
                    setAudioEncoder(MediaRecorder.AudioEncoder.AAC)
                    setAudioEncodingBitRate(128000)
                    setAudioSamplingRate(44100)
                    setOutputFile(currentFilePath)
                    prepare()
                    start()
                }
                Log.d(TAG, "Fallback Recording started with AudioSource=$source (speaker=$speakerphoneOn)")
                return true
            } catch (e: Exception) {
                Log.w(TAG, "Fallback Failed AudioSource: $source", e)
                mediaRecorder?.release()
                mediaRecorder = null
            }
        }
        Log.e(TAG, "All fallback audio sources failed")
        return false
    }

    private fun stopRecording() {
        // Cancel any pending recording start first
        pendingRecordingStart = false

        if (!isRecording) return
        try {
            // User requested manual speakerphone control, so we don't force it OFF here anymore.
            // enableSpeakerphone(false)

            // Stop AccessibilityService recording if active
            if (CallRecordAccessibilityService.instance != null) {
                CallRecordAccessibilityService.instance?.stopRecording()
                Log.d(TAG, "Stopped recording via AccessibilityService")
            }

            // Stop fallback recorder if active
            if (mediaRecorder != null) {
                try {
                    mediaRecorder?.apply {
                        stop()
                        reset()
                        release()
                    }
                    Log.d(TAG, "Fallback Recording stopped")
                } catch (e: Exception) {
                    Log.e(TAG, "Error stopping fallback recorder", e)
                }
                mediaRecorder = null
            }

            isRecording = false
            Log.d(TAG, "Recording stopped successfully")
        } catch (e: Exception) {
            Log.e(TAG, "Error stopping recording", e)
            isRecording = false
        }
    }

    private fun showNotification() {
        val toggleIntent = Intent(this, RecordingService::class.java).apply {
            action = ACTION_TOGGLE
        }
        val togglePending = PendingIntent.getService(
            this, 0, toggleIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        val stopIntent = Intent(this, RecordingService::class.java).apply {
            action = ACTION_STOP
        }
        val stopPending = PendingIntent.getService(
            this, 1, stopIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        val openAppIntent = packageManager.getLaunchIntentForPackage(packageName)
        val openAppPending = PendingIntent.getActivity(
            this, 2, openAppIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        val title = if (isNotificationVisible) {
            if (isRecording) "Recording Call..." else "VoiceLog Active"
        } else ""

        val text = if (isNotificationVisible) {
            if (isRecording) "Tap to stop recording" else "Waiting for calls..."
        } else ""

        val icon = if (isRecording) android.R.drawable.ic_media_pause else android.R.drawable.ic_btn_speak_now
        val toggleLabel = if (isRecording) "Stop" else "Record"

        val builder = NotificationCompat.Builder(this, CHANNEL_ID)
            .setSmallIcon(android.R.drawable.ic_btn_speak_now)
            .setOngoing(true)
            .setPriority(NotificationCompat.PRIORITY_MIN)

        if (isNotificationVisible) {
            builder.setContentTitle(title)
                .setContentText(text)
                .setContentIntent(openAppPending)
                .addAction(icon, toggleLabel, togglePending)
        }

        startForeground(NOTIFICATION_ID, builder.build())
    }

    private fun createNotificationChannel() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channel = NotificationChannel(
                CHANNEL_ID,
                "VoiceLog Recording",
                NotificationManager.IMPORTANCE_LOW
            ).apply {
                description = "Shows recording status and controls"
            }
            val manager = getSystemService(NotificationManager::class.java)
            manager.createNotificationChannel(channel)
        }
    }

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onDestroy() {
        stopRecording()
        super.onDestroy()
    }
}
