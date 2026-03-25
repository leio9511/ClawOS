/**
 * M3: 连接状态 Toggle 组件
 * 
 * 功能:
 * - 显示当前连接状态 (🟢已连接/⚪已断开)
 * - 点击切换连接/断开
 */
package com.example.lobster.ui.components

import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.*
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.Circle
import androidx.compose.material.icons.outlined.Circle
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.unit.dp

@Composable
fun ConnectionToggle(
    isConnected: Boolean,
    isConnecting: Boolean = false,
    onToggle: () -> Unit
) {
    Row(
        verticalAlignment = Alignment.CenterVertically,
        modifier = Modifier
            .clickable(enabled = !isConnecting) { onToggle() }
            .padding(8.dp)
    ) {
        // 状态图标
        Icon(
            imageVector = if (isConnected) Icons.Filled.Circle else Icons.Outlined.Circle,
            contentDescription = "Connection Status",
            tint = when {
                isConnecting -> Color.Yellow
                isConnected -> Color(0xFF4CAF50) // Green
                else -> Color.Gray
            },
            modifier = Modifier.size(12.dp)
        )
        
        Spacer(modifier = Modifier.width(4.dp))
        
        // 状态文本
        Text(
            text = when {
                isConnecting -> "连接中..."
                isConnected -> "已连接"
                else -> "已断开"
            },
            style = MaterialTheme.typography.bodySmall,
            color = when {
                isConnecting -> Color.Yellow
                isConnected -> Color(0xFF4CAF50)
                else -> Color.Gray
            }
        )
    }
}

// 预览
@Composable
fun ConnectionTogglePreview() {
    var isConnected by remember { mutableStateOf(false) }
    
    ConnectionToggle(
        isConnected = isConnected,
        onToggle = { isConnected = !isConnected }
    )
}
