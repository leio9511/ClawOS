/**
 * M3: BrainLink 更新 - 添加连接控制和消息发送
 * 
 * 新增功能:
 * - connect() / disconnect() 公开方法
 * - sendMessage(text: String) 发送消息
 * - connectionState StateFlow
 */
package com.example.lobster.network

import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import okhttp3.*
import org.json.JSONObject
import java.util.UUID
import java.util.concurrent.TimeUnit

// 连接状态枚举
enum class ConnectionState {
    DISCONNECTED,
    CONNECTING,
    CONNECTED,
    FAILED
}

class BrainLink private constructor() {
    
    companion object {
        private const val GATEWAY_URL = "ws://100.92.90.36:18789"
        private const val AUTH_TOKEN = "7586c2e0-0c5d-4a9f-9c3e-7b1d8f9e2a4c"
        
        @Volatile
        private var instance: BrainLink? = null
        
        fun getInstance(): BrainLink {
            return instance ?: synchronized(this) {
                instance ?: BrainLink().also { instance = it }
            }
        }
    }
    
    // 连接状态
    private val _connectionState = MutableStateFlow(ConnectionState.DISCONNECTED)
    val connectionState: StateFlow<ConnectionState> = _connectionState
    
    // 接收到的消息
    private val _receivedMessages = MutableStateFlow<List<String>>(emptyList())
    val receivedMessages: StateFlow<List<String>> = _receivedMessages
    
    // WebSocket 客户端
    private var client: OkHttpClient? = null
    private var webSocket: WebSocket? = null
    
    // 初始化 OkHttpClient
    private fun initClient() {
        if (client == null) {
            client = OkHttpClient.Builder()
                .connectTimeout(10, TimeUnit.SECONDS)
                .readTimeout(0, TimeUnit.MILLISECONDS) // WebSocket 不设置超时
                .build()
        }
    }
    
    /**
     * 连接到主脑 Gateway
     */
    fun connect() {
        if (_connectionState.value == ConnectionState.CONNECTED ||
            _connectionState.value == ConnectionState.CONNECTING) {
            return
        }
        
        _connectionState.value = ConnectionState.CONNECTING
        initClient()
        
        val request = Request.Builder()
            .url(GATEWAY_URL)
            .addHeader("Authorization", "Bearer $AUTH_TOKEN")
            .build()
        
        webSocket = client?.newWebSocket(request, object : WebSocketListener() {
            
            override fun onOpen(webSocket: WebSocket, response: Response) {
                _connectionState.value = ConnectionState.CONNECTED
                println("[BrainLink] WebSocket 已连接")
            }
            
            override fun onMessage(webSocket: WebSocket, text: String) {
                println("[BrainLink] 收到消息: $text")
                handleMessage(text)
            }
            
            override fun onClosing(webSocket: WebSocket, code: Int, reason: String) {
                println("[BrainLink] 连接关闭中: $code - $reason")
            }
            
            override fun onClosed(webSocket: WebSocket, code: Int, reason: String) {
                _connectionState.value = ConnectionState.DISCONNECTED
                println("[BrainLink] 连接已关闭: $code - $reason")
            }
            
            override fun onFailure(webSocket: WebSocket, t: Throwable, response: Response?) {
                _connectionState.value = ConnectionState.FAILED
                println("[BrainLink] 连接失败: ${t.message}")
            }
        })
    }
    
    /**
     * 断开与主脑的连接
     */
    fun disconnect() {
        webSocket?.close(1000, "User disconnect")
        webSocket = null
        _connectionState.value = ConnectionState.DISCONNECTED
        println("[BrainLink] 已断开连接")
    }
    
    /**
     * 发送文本消息到主脑
     */
    fun sendMessage(text: String): Boolean {
        if (_connectionState.value != ConnectionState.CONNECTED) {
            println("[BrainLink] 未连接，无法发送消息")
            return false
        }
        
        val message = JSONObject().apply {
            put("type", "req")
            put("id", UUID.randomUUID().toString())
            put("method", "chat.send")
            put("params", JSONObject().apply {
                put("message", text)
            })
        }
        
        val sent = webSocket?.send(message.toString()) ?: false
        if (sent) {
            println("[BrainLink] 消息已发送: $text")
        }
        return sent
    }
    
    /**
     * 处理接收到的消息
     */
    private fun handleMessage(text: String) {
        try {
            val json = JSONObject(text)
            when (json.optString("type")) {
                "res" -> {
                    // 响应消息
                    val result = json.optJSONObject("result")
                    val message = result?.optString("message", "") ?: ""
                    if (message.isNotEmpty()) {
                        _receivedMessages.value = _receivedMessages.value + message
                    }
                }
                "event" -> {
                    // 事件消息
                    val event = json.optString("event", "")
                    // 可以根据事件类型处理
                    println("[BrainLink] 收到事件: $event")
                }
            }
        } catch (e: Exception) {
            println("[BrainLink] 解析消息失败: ${e.message}")
        }
    }
    
    /**
     * 清空消息列表
     */
    fun clearMessages() {
        _receivedMessages.value = emptyList()
    }
}
