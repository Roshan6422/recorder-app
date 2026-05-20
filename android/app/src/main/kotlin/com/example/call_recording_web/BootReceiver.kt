package com.example.call_recording_web

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.util.Log

class BootReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action == Intent.ACTION_BOOT_COMPLETED) {
            Log.d("VoiceLog", "Boot completed. Initializing components if needed.")
            // The PHONE_STATE receiver is already registered in manifest and will run automatically.
            // If we want to show the standby notification immediately on boot:
            val serviceIntent = Intent(context, RecordingService::class.java).apply {
                action = RecordingService.ACTION_SHOW
            }
            try {
                context.startService(serviceIntent)
            } catch (e: Exception) {
                Log.e("VoiceLog", "Failed to start service on boot", e)
            }
        }
    }
}
