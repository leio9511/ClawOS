package com.lobster.app

import android.util.Log
import okhttp3.OkHttpClient
import okhttp3.Request
import okhttp3.WebSocket
import okhttp3.WebSocketListener
import java.util.concurrent.TimeUnit

/**
 * WebSocket 客户端单例
 * 负责与新加坡 OpenClaw Gateway 建立 WebSocket 连接
 */
object BrainLink {
    
    private const val TAG = "BrainLink"
    
    // 默认 Gateway 地址 (新加坡)
    private const val DEFAULT_WS_URL = "ws://localhost:8765"
    
    private var client: OkHttpClient? = null
    private var webSocket: WebSocket? = null
    private var isConnected = false
    
    /**
     * 初始化 WebSocket 客户端
     */
    private fun initClient() {
        if (client == null) {
            client = OkHttpClient.Builder()
                .pingInterval(30, TimeUnit.SECONDS)
                .readTimeout(0, TimeUnit.MILLISECONDS)
                .build()
        }
    }
    
    /**
     * 连接到 Gateway
     * @param url WebSocket URL，默认使用 DEFAULT_WS_URL
     */
    fun connect(url: String = DEFAULT_WS_URL) {
        Log.i(TAG, "[WS] connect() called - url=$url")
        
        initClient()
        
        if (isConnected) {
            Log.w(TAG, "[WS] Already connected, skipping...")
            return
        }
        
        val request = Request.Builder()
            .url(url)
            .build()
        
        webSocket = client?.newWebSocket(request, object : WebSocketListener() {
            override fun onOpen(webSocket: WebSocket, response: okhttp3.Response) {
                Log.i(TAG, "[WS] Connection opened")
                isConnected = true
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
            }
            
            override fun onFailure(webSocket: WebSocket, t: Throwable, response: okhttp3.Response?) {
                Log.e(TAG, "[WS] Failure: ${t.message}", t)
                isConnected = false
            }
        })
        
        Log.i(TAG, "[WS] Connection initiated")
    }
    
    /**
     * 断开连接
     */
    fun disconnect() {
        Log.i(TAG, "[WS] disconnect() called")
        webSocket?.close(1000, "Client disconnect")
        webSocket = null
        isConnected = false
    }
    
    /**
     * 发送消息
     * @param message 消息内容
     * @return 是否发送成功
     */
    fun send(message: String): Boolean {
        Log.i(TAG, "[WS] send() called - message=$message")
        
        if (!isConnected) {
            Log.w(TAG, "[WS] Not connected, cannot send")
            return false
        }
        
        return webSocket?.send(message) ?: false
    }
    
    /**
     * 获取连接状态
     */
    fun isConnected(): Boolean = isConnected
}
