package com.lobster.app

import android.util.Log
import okhttp3.OkHttpClient
import okhttp3.Request
import okhttp3.WebSocket
import okhttp3.WebSocketListener
import java.util.concurrent.TimeUnit

import okhttp3.MediaType.Companion.toMediaTypeOrNull
import okhttp3.MultipartBody
import okhttp3.RequestBody.Companion.asRequestBody
import okhttp3.RequestBody.Companion.toRequestBody
import okhttp3.Callback
import okhttp3.Call
import java.io.File
import java.io.IOException

object BrainLink {
    
    private const val TAG = "BrainLink"
    private const val DEFAULT_WS_URL = "ws://localhost:8765"
    
    private var client: OkHttpClient? = null
    private var webSocket: WebSocket? = null
    private var isConnected = false
    var stateListener: ((Boolean) -> Unit)? = null
    
    private fun initClient() {
        if (client == null) {
            client = OkHttpClient.Builder()
                .pingInterval(30, TimeUnit.SECONDS)
                .readTimeout(0, TimeUnit.MILLISECONDS)
                .build()
        }
    }
    
    fun connect(url: String = DEFAULT_WS_URL) {
        Log.i(TAG, "[WS] connect() called - url=$url")
        initClient()
        if (isConnected) {
            return
        }
        val request = Request.Builder().url(url).build()
        webSocket = client?.newWebSocket(request, object : WebSocketListener() {
            override fun onOpen(webSocket: WebSocket, response: okhttp3.Response) {
                Log.i(TAG, "[WS] Connection opened")
                isConnected = true
                stateListener?.invoke(true)
            }
            override fun onMessage(webSocket: WebSocket, text: String) {
                Log.i(TAG, "[WS] Message received: $text")
            }
            override fun onClosing(webSocket: WebSocket, code: Int, reason: String) {
                Log.i(TAG, "[WS] Closing: code=$code reason=$reason")
            }
            override fun onClosed(webSocket: WebSocket, code: Int, reason: String) {
                Log.i(TAG, "[WS] Closed: code=$code reason=$reason")
                isConnected = false
                stateListener?.invoke(false)
            }
            override fun onFailure(webSocket: WebSocket, t: Throwable, response: okhttp3.Response?) {
                Log.e(TAG, "[WS] Failure: ${t.message}", t)
                isConnected = false
                stateListener?.invoke(false)
            }
        })
    }
    
    fun disconnect() {
        Log.i(TAG, "[WS] disconnect() called")
        webSocket?.close(1000, "Client disconnect")
        webSocket = null
        isConnected = false
        stateListener?.invoke(false)
    }
    
    fun send(message: String): Boolean {
        Log.i(TAG, "[WS] send() called - message=$message")
        if (!isConnected) {
            Log.w(TAG, "[WS] Not connected, cannot send")
            return false
        }
        return webSocket?.send(message) ?: false
    }
    
    fun isConnected(): Boolean = isConnected

    fun sendAudio(file: File, serverUrl: String = "http://localhost:8000/api/v1/audio") {
        Log.i(TAG, "[HTTP] sendAudio() called - file=${file.absolutePath}")
        // Kept for backward compat, though ADB polling handles the real transfer
    }
    
    fun sendChat(text: String) {
        Log.i(TAG, "[WS] sendChat() called - text=$text")
        send("{\"message\":\"$text\"}")
    }
}
