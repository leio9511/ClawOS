/**
 * M3: MainActivity 更新 - 添加连接 Toggle 和消息界面
 * 
 * 新增功能:
 * - 右上角 ConnectionToggle
 * - 消息输入框
 * - 消息列表显示
 */
package com.example.lobster

import android.os.Bundle
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.filled.Send
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.unit.dp
import com.example.lobster.network.BrainLink
import com.example.lobster.network.ConnectionState
import com.example.lobster.ui.components.ConnectionToggle

class MainActivity : ComponentActivity() {
    
    private val brainLink = BrainLink.getInstance()
    
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        
        setContent {
            LobsterApp()
        }
    }
    
    @OptIn(ExperimentalMaterial3Api::class)
    @Composable
    fun LobsterApp() {
        // 状态
        val connectionState by brainLink.connectionState.collectAsState()
        val messages by brainLink.receivedMessages.collectAsState()
        var inputText by remember { mutableStateOf("") }
        
        // 连接/断开
        val isConnected = connectionState == ConnectionState.CONNECTED
        val isConnecting = connectionState == ConnectionState.CONNECTING
        
        Scaffold(
            topBar = {
                TopAppBar(
                    title = { Text("🦞 LobsterApp") },
                    actions = {
                        // 连接状态 Toggle
                        ConnectionToggle(
                            isConnected = isConnected,
                            isConnecting = isConnecting,
                            onToggle = {
                                if (isConnected) {
                                    brainLink.disconnect()
                                } else {
                                    brainLink.connect()
                                }
                            }
                        )
                    },
                    colors = TopAppBarDefaults.topAppBarColors(
                        containerColor = MaterialTheme.colorScheme.primaryContainer
                    )
                )
            }
        ) { paddingValues ->
            Column(
                modifier = Modifier
                    .fillMaxSize()
                    .padding(paddingValues)
            ) {
                // 连接状态提示
                if (!isConnected && !isConnecting) {
                    Box(
                        modifier = Modifier
                            .fillMaxWidth()
                            .background(Color(0xFFFFF3E0))
                            .padding(8.dp),
                        contentAlignment = Alignment.Center
                    ) {
                        Text(
                            text = "⚠️ 未连接主脑，点击右上角连接",
                            color = Color(0xFFE65100),
                            style = MaterialTheme.typography.bodySmall
                        )
                    }
                }
                
                // 消息列表
                LazyColumn(
                    modifier = Modifier
                        .weight(1f)
                        .padding(8.dp),
                    reverseLayout = true
                ) {
                    items(messages.reversed()) { message ->
                        MessageBubble(message = message)
                        Spacer(modifier = Modifier.height(8.dp))
                    }
                }
                
                // 输入区域
                Row(
                    modifier = Modifier
                        .fillMaxWidth()
                        .padding(8.dp),
                    verticalAlignment = Alignment.CenterVertically
                ) {
                    OutlinedTextField(
                        value = inputText,
                        onValueChange = { inputText = it },
                        modifier = Modifier.weight(1f),
                        placeholder = { 
                            Text(if (isConnected) "输入消息..." else "请先连接主脑") 
                        },
                        enabled = isConnected,
                        singleLine = true,
                        shape = RoundedCornerShape(24.dp)
                    )
                    
                    Spacer(modifier = Modifier.width(8.dp))
                    
                    IconButton(
                        onClick = {
                            if (inputText.isNotBlank() && isConnected) {
                                brainLink.sendMessage(inputText)
                                inputText = ""
                            }
                        },
                        enabled = isConnected && inputText.isNotBlank()
                    ) {
                        Icon(
                            imageVector = Icons.AutoMirrored.Filled.Send,
                            contentDescription = "发送",
                            tint = if (isConnected && inputText.isNotBlank())
                                MaterialTheme.colorScheme.primary
                            else
                                Color.Gray
                        )
                    }
                }
            }
        }
    }
    
    @Composable
    fun MessageBubble(message: String) {
        Card(
            modifier = Modifier.fillMaxWidth(),
            shape = RoundedCornerShape(12.dp),
            colors = CardDefaults.cardColors(
                containerColor = Color(0xFFE3F2FD)
            )
        ) {
            Text(
                text = message,
                modifier = Modifier.padding(12.dp),
                style = MaterialTheme.typography.bodyMedium
            )
        }
    }
}
