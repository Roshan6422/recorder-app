package com.example.call_recording_web

import android.accessibilityservice.AccessibilityService
import android.content.Intent
import android.media.MediaRecorder
import android.os.Build
import android.util.Log
import android.view.accessibility.AccessibilityEvent
import java.io.File
import java.io.IOException

class CallRecordAccessibilityService : AccessibilityService() {

    companion object {
        const val TAG = "VoiceLog_Accessibility"
        var instance: CallRecordAccessibilityService? = null
    }

    private var mediaRecorder: MediaRecorder? = null
    private var isRecording = false

    fun startRecording(path: String, speakerphoneOn: Boolean = false) {
        try {
            // When speakerphone is ON: MIC captures BOTH sides (user voice + speaker output)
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

            var success = false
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
                        setOutputFile(path)
                        prepare()
                        start()
                    }
                    success = true
                    Log.d(TAG, "Accessibility Recording started with AudioSource: $source")
                    break
                } catch (e: Exception) {
                    Log.w(TAG, "Failed Accessibility AudioSource: $source", e)
                    mediaRecorder?.release()
                    mediaRecorder = null
                }
            }

            if (success) {
                isRecording = true
            } else {
                Log.e(TAG, "All audio sources failed in AccessibilityService.")
                isRecording = false
            }
        } catch (e: Exception) {
            Log.e(TAG, "Error starting recording in AccessibilityService", e)
            mediaRecorder?.release()
            mediaRecorder = null
            isRecording = false
        }
    }

    fun stopRecording() {
        if (!isRecording) return
        try {
            mediaRecorder?.apply {
                stop()
                reset()
                release()
            }
            mediaRecorder = null
            isRecording = false
            Log.d(TAG, "Accessibility Recording stopped.")
        } catch (e: Exception) {
            Log.e(TAG, "Error stopping recording in AccessibilityService", e)
            mediaRecorder?.release()
            mediaRecorder = null
            isRecording = false
        }
    }

    override fun onAccessibilityEvent(event: AccessibilityEvent?) {
        // Not used, just needed to bypass Android 11+ restrictions
    }

    override fun onInterrupt() {
        Log.d(TAG, "Accessibility Service Interrupted")
        stopRecording()
    }

    override fun onServiceConnected() {
        super.onServiceConnected()
        instance = this
        Log.d(TAG, "Accessibility Service Connected")
    }
    
    override fun onUnbind(intent: Intent?): Boolean {
        instance = null
        return super.onUnbind(intent)
    }

    override fun onDestroy() {
        instance = null
        super.onDestroy()
        stopRecording()
    }
}
