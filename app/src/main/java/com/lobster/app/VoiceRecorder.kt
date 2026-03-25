package com.lobster.app

import android.content.Context
import android.media.MediaRecorder
import android.os.Build
import android.util.Log
import java.io.File
import java.io.IOException
import javax.inject.Inject

import dagger.hilt.android.qualifiers.ApplicationContext

class VoiceRecorder @Inject constructor(@ApplicationContext private val context: Context) {
    private var recorder: MediaRecorder? = null
    private var outputFile: String = ""

    fun isRecording(): Boolean {
        return recorder != null
    }

    fun startRecording(): String? {
        val fileName = "record_${System.currentTimeMillis()}.m4a"
        outputFile = "${context.cacheDir.absolutePath}/$fileName"

        recorder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            MediaRecorder(context)
        } else {
            @Suppress("DEPRECATION")
            MediaRecorder()
        }.apply {
            setAudioSource(MediaRecorder.AudioSource.MIC)
            setOutputFormat(MediaRecorder.OutputFormat.MPEG_4)
            setAudioEncoder(MediaRecorder.AudioEncoder.AAC)
            setOutputFile(outputFile)

            try {
                prepare()
                start()
                Log.d("VoiceRecorder", "Started recording to $outputFile")
                return outputFile
            } catch (e: IOException) {
                Log.e("VoiceRecorder", "prepare() failed", e)
            }
        }
        return null
    }

    fun stopRecording(): File? {
        return try {
            recorder?.apply {
                stop()
                release()
            }
            recorder = null
            Log.d("VoiceRecorder", "Stopped recording, file at $outputFile")
            val file = File(outputFile)
            if (file.exists() && file.length() > 0) file else null
        } catch (e: Exception) {
            Log.e("VoiceRecorder", "stopRecording() failed", e)
            recorder?.release()
            recorder = null
            null
        }
    }
}
