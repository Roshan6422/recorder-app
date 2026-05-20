package com.example.call_recording_web

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.telephony.TelephonyManager
import android.util.Log

class PhoneStateReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action == "android.intent.action.PHONE_STATE") {
            val stateStr = intent.getStringExtra(TelephonyManager.EXTRA_STATE)
            Log.d("VoiceLog_Receiver", "Phone state changed broadcast: $stateStr")
            
            val state = when (stateStr) {
                TelephonyManager.EXTRA_STATE_OFFHOOK -> TelephonyManager.CALL_STATE_OFFHOOK
                TelephonyManager.EXTRA_STATE_IDLE -> TelephonyManager.CALL_STATE_IDLE
                TelephonyManager.EXTRA_STATE_RINGING -> TelephonyManager.CALL_STATE_RINGING
                else -> return
            }

            // Trigger action in RecordingService based on call state
            val serviceIntent = Intent(context, RecordingService::class.java).apply {
                action = when (state) {
                    TelephonyManager.CALL_STATE_OFFHOOK -> RecordingService.ACTION_AUTO_START
                    TelephonyManager.CALL_STATE_IDLE -> RecordingService.ACTION_STOP
                    else -> return
                }
            }
            
            try {
                if (android.os.Build.VERSION.SDK_INT >= android.os.Build.VERSION_CODES.O) {
                    context.startForegroundService(serviceIntent)
                } else {
                    context.startService(serviceIntent)
                }
                Log.d("VoiceLog_Receiver", "Successfully sent intent to RecordingService: ${serviceIntent.action}")
            } catch (e: Exception) {
                Log.e("VoiceLog_Receiver", "Failed to start service from receiver", e)
            }
        }
    }
}
