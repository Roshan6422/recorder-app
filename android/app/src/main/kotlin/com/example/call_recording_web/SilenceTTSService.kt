package com.example.call_recording_web

import android.speech.tts.SynthesisCallback
import android.speech.tts.SynthesisRequest
import android.speech.tts.TextToSpeech
import android.speech.tts.TextToSpeechService
import android.util.Log
import java.util.Locale

class SilenceTTSService : TextToSpeechService() {

    override fun onIsLanguageAvailable(lang: String?, country: String?, variant: String?): Int {
        // We pretend to support all languages so the dialer doesn't fallback to another engine
        return TextToSpeech.LANG_AVAILABLE
    }

    override fun onGetLanguage(): Array<String> {
        return arrayOf(Locale.US.isO3Language, Locale.US.isO3Country, "")
    }

    override fun onLoadLanguage(lang: String?, country: String?, variant: String?): Int {
        return TextToSpeech.LANG_AVAILABLE
    }

    override fun onStop() {
        // Nothing to stop since we don't play audio
        Log.d("VoiceLogTTS", "TTS onStop called")
    }

    override fun onSynthesizeText(request: SynthesisRequest?, callback: SynthesisCallback?) {
        Log.d("VoiceLogTTS", "Silencing TTS request: ${request?.charSequenceText}")
        
        if (callback == null) return

        // Write a tiny buffer of silence to properly satisfy the TTS API
        callback.start(16000, android.media.AudioFormat.ENCODING_PCM_16BIT, 1)
        val silence = ByteArray(1600) // Small silent buffer
        callback.audioAvailable(silence, 0, silence.size)
        callback.done()
    }
}
