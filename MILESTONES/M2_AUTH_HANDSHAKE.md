# Milestone 2: 鉴权握手 (Auth & Handshake)

## 📋 SDLC 细化文档

---

## 1️⃣ PM - 产品需求文档 (PRD)

### 1.1 需求背景
M1 已建立 WebSocket 代码骨架，但尚未实现真正的网络连接。M2 需要让 App 真正连接到新加坡 OpenClaw Gateway。

### 1.2 功能需求
| ID | 需求描述 | 优先级 |
|----|----------|--------|
| PRD-1 | App 能够通过 WebSocket 连接到 `ws://100.92.90.36:18789` | P0 |
| PRD-2 | App 能够携带 Token 进行鉴权 | P0 |
| PRD-3 | App 能够处理连接成功/失败状态 | P0 |
| PRD-4 | App 能够在 UI 上显示连接状态 | P1 |
| PRD-5 | App 能够维持长连接（心跳保活） | P1 |

### 1.3 非功能需求
| ID | 需求描述 |
|----|----------|
| NFR-1 | 连接超时设置为 10 秒 |
| NFR-2 | 支持 Tailscale 网络环境 |
| NFR-3 | 错误信息需用户友好 |

### 1.4 范围边界
**In Scope:**
- WebSocket 握手
- Token 鉴权
- 连接状态管理
- 基础心跳

**Out of Scope:**
- 消息协议（M3）
- 语音传输（M4）
- 后台保活（M5）

---

## 2️⃣ TL - 技术实现方案

### 2.1 技术架构

```
┌─────────────────────────────────────────────────────────────┐
│                      BrainLink.kt                           │
├─────────────────────────────────────────────────────────────┤
│  OkHttpClient                                               │
│  ├── WebSocketListener                                     │
│  │   ├── onOpen()      → 连接成功 → 更新 UI 状态           │
│  │   ├── onMessage()   → 接收消息 (M3 实现)                │
│  │   ├── onClosing()   → 正在关闭                          │
│  │   ├── onClosed()    → 已关闭 → 更新 UI 状态             │
│  │   └── onFailure()   → 连接失败 → 重试逻辑               │
│  └── WebSocket                                             │
│      ├── send(ping)    → 心跳                              │
│      └── close()       → 断开连接                          │
└─────────────────────────────────────────────────────────────┘
```

### 2.2 文件变更清单
```
LobsterApp/app/src/main/java/com/lobster/app/
├── BrainLink.kt              # 完善 WS 连接逻辑
└── MainActivity.kt           # 添加连接状态 UI
```

### 2.3 BrainLink.kt 完整实现

```kotlin
package com.lobster.app

import android.util.Log
import okhttp3.*
import okio.ByteString

object BrainLink {
    
    private const val TAG = "BrainLink"
    private const val GATEWAY_URL = "ws://100.92.90.36:18789"
    private const val GATEWAY_TOKEN = "758684471ce06b1cc57e47e0aa6cd58b95ee546b2a0e4e9c"
    private const val PING_INTERVAL = 30000L // 30秒心跳
    
    private var client: OkHttpClient? = null
    private var webSocket: WebSocket? = null
    private var connectionState: ConnectionState = ConnectionState.DISCONNECTED
    private var stateListener: ((ConnectionState) -> Unit)? = null
    
    enum class ConnectionState {
        DISCONNECTED,
        CONNECTING,
        CONNECTED,
        FAILED
    }
    
    /**
     * 设置连接状态监听器
     */
    fun setStateListener(listener: (ConnectionState) -> Unit) {
        stateListener = listener
    }
    
    /**
     * 连接到主脑 Gateway
     */
    fun connect() {
        if (webSocket != null && connectionState == ConnectionState.CONNECTED) {
            Log.d(TAG, "Already connected")
            return
        }
        
        updateState(ConnectionState.CONNECTING)
        
        client = OkHttpClient.Builder()
            .pingInterval(PING_INTERVAL, java.util.concurrent.TimeUnit.MILLISECONDS)
            .build()
        
        val request = Request.Builder()
            .url(GATEWAY_URL)
            .addHeader("Authorization", "Bearer $GATEWAY_TOKEN")
            .build()
        
        webSocket = client!!.newWebSocket(request, object : WebSocketListener() {
            override fun onOpen(webSocket: WebSocket, response: Response) {
                Log.d(TAG, "✅ Connected to Brain! Response: ${response.code}")
                updateState(ConnectionState.CONNECTED)
            }
            
            override fun onMessage(webSocket: WebSocket, text: String) {
                Log.d(TAG, "📩 Message received: $text")
                // M3 将处理消息
            }
            
            override fun onClosing(webSocket: WebSocket, code: Int, reason: String) {
                Log.d(TAG, "Closing: $code / $reason")
            }
            
            override fun onClosed(webSocket: WebSocket, code: Int, reason: String) {
                Log.d(TAG, "Closed: $code / $reason")
                updateState(ConnectionState.DISCONNECTED)
            }
            
            override fun onFailure(webSocket: WebSocket, t: Throwable, response: Response?) {
                Log.e(TAG, "❌ Connection failed: ${t.message}")
                updateState(ConnectionState.FAILED)
            }
        })
        
        Log.d(TAG, "Connecting to $GATEWAY_URL ...")
    }
    
    /**
     * 断开连接
     */
    fun disconnect() {
        webSocket?.close(1000, "User disconnect")
        webSocket = null
        updateState(ConnectionState.DISCONNECTED)
        Log.d(TAG, "Disconnected")
    }
    
    /**
     * 发送消息
     */
    fun send(message: String): Boolean {
        return webSocket?.send(message) ?: false
    }
    
    /**
     * 获取连接状态
     */
    fun isConnected(): Boolean {
        return connectionState == ConnectionState.CONNECTED
    }
    
    /**
     * 获取当前状态
     */
    fun getState(): ConnectionState {
        return connectionState
    }
    
    private fun updateState(state: ConnectionState) {
        connectionState = state
        stateListener?.invoke(state)
    }
}
```

### 2.4 MainActivity.kt 状态显示

在 MainActivity 中添加连接状态显示：

```kotlin
// 在 onCreate 或适当位置添加
BrainLink.setStateListener { state ->
    runOnUiThread {
        when (state) {
            BrainLink.ConnectionState.CONNECTED -> {
                // 显示绿色状态
                statusIndicator.text = "🟢 已连接主脑"
            }
            BrainLink.ConnectionState.CONNECTING -> {
                statusIndicator.text = "🔵 正在连接..."
            }
            BrainLink.ConnectionState.DISCONNECTED -> {
                statusIndicator.text = "⚪ 未连接"
            }
            BrainLink.ConnectionState.FAILED -> {
                statusIndicator.text = "🔴 连接失败"
            }
        }
    }
}
```

### 2.5 实施步骤
| Step | 操作 | 验证点 |
|------|------|--------|
| 1 | 完善 BrainLink.kt | 编译通过 |
| 2 | 添加连接状态 UI | 状态文字显示正确 |
| 3 | 编译 APK | BUILD SUCCESSFUL |
| 4 | 安装到手机 | adb install 成功 |
| 5 | 测试连接 | 状态变为 🟢 |
| 6 | Git commit | 获得 commit hash |

---

## 3️⃣ QA - 自动化测试方案

### 3.1 测试标准定义

**Milestone 成功 = 以下 5 项测试全部通过**

| Test ID | 测试项 | 测试方法 | 预期结果 | 通过标准 |
|---------|--------|----------|----------|----------|
| QA-1 | 编译测试 | `./gradlew assembleDebug` | BUILD SUCCESSFUL | ✅ 返回码 0 |
| QA-2 | 连接逻辑验证 | `grep "onOpen" BrainLink.kt` | 找到 onOpen 方法 | ✅ 包含 "onOpen" |
| QA-3 | Token 鉴权验证 | `grep "Authorization" BrainLink.kt` | 找到 Bearer Token | ✅ 包含 "Authorization" |
| QA-4 | 状态枚举验证 | `grep "ConnectionState" BrainLink.kt` | 找到状态枚举 | ✅ 包含 "CONNECTED" |
| QA-5 | **端到端连接测试** | 手机运行 App | 状态变为 🟢 | ✅ Gateway 日志显示连接 |

### 3.2 端到端测试步骤

```bash
# 1. 安装 APK 到手机
adb -s 100.96.54.73:40397 install -r app/build/outputs/apk/debug/app-debug.apk

# 2. 启动 App
adb -s 100.96.54.73:40397 shell am start -n com.lobster.app/.MainActivity

# 3. 监控 Gateway 日志（新加坡端）
# 查看 OpenClaw Gateway 是否收到连接

# 4. 检查手机 UI
# 确认状态显示为 "🟢 已连接主脑"
```

### 3.3 自动化测试脚本

```bash
#!/bin/bash
# M2_QA_Test.sh

echo "========================================="
echo "  M2 QA Automated Test Suite"
echo "========================================="

PASS=0
FAIL=0

# QA-1: 编译测试
echo -n "[QA-1] 编译测试... "
if ./gradlew assembleDebug 2>&1 | grep -q "BUILD SUCCESSFUL"; then
    echo "✅ PASS"
    ((PASS++))
else
    echo "❌ FAIL"
    ((FAIL++))
fi

# QA-2: 连接逻辑验证
echo -n "[QA-2] 连接逻辑验证... "
if grep -q "onOpen" app/src/main/java/com/lobster/app/BrainLink.kt; then
    echo "✅ PASS"
    ((PASS++))
else
    echo "❌ FAIL"
    ((FAIL++))
fi

# QA-3: Token 鉴权验证
echo -n "[QA-3] Token 鉴权验证... "
if grep -q "Authorization" app/src/main/java/com/lobster/app/BrainLink.kt; then
    echo "✅ PASS"
    ((PASS++))
else
    echo "❌ FAIL"
    ((FAIL++))
fi

# QA-4: 状态枚举验证
echo -n "[QA-4] 状态枚举验证... "
if grep -q "ConnectionState" app/src/main/java/com/lobster/app/BrainLink.kt; then
    echo "✅ PASS"
    ((PASS++))
else
    echo "❌ FAIL"
    ((FAIL++))
fi

echo "========================================="
echo "  结果: $PASS/4 通过, $FAIL/4 失败"
echo "========================================="

if [ $FAIL -eq 0 ]; then
    echo "⚠️ QA-5 需要手动端到端测试"
    exit 0
else
    echo "⚠️ M2 Milestone FAILED"
    exit 1
fi
```

### 3.4 验收签字
- [ ] PM 确认 PRD 覆盖完整
- [ ] TL 确认技术方案可行
- [ ] QA 确认测试标准明确

---

## 4️⃣ Boss 手动验收测试

### 4.1 验收前准备
确保以下条件满足：
- [ ] 手机已连接网络（Tailscale 或互联网）
- [ ] 新加坡 Gateway 正在运行

### 4.2 验收步骤

| Step | 操作 | 预期结果 | 实际结果 |
|------|------|----------|----------|
| 1 | 打开手机上的 **LobsterApp** | App 启动，显示主界面 | ⬜ |
| 2 | 查看顶部状态栏 | 显示 **"🟢 已连接主脑"** | ⬜ |
| 3 | 等待 10 秒 | 状态保持 **🟢**（不断开） | ⬜ |
| 4 | 切换到其他 App 再回来 | 状态仍为 **🟢** | ⬜ |
| 5 | 点击"断开"按钮（如有） | 状态变为 **"⚪ 未连接"** | ⬜ |
| 6 | 点击"连接"按钮 | 状态变回 **"🟢 已连接主脑"** | ⬜ |

### 4.3 验收成功标准

**M2 完成 = 以下 3 项全部满足：**

1. ✅ App 启动后自动连接，状态显示 **🟢 已连接主脑**
2. ✅ 连接状态稳定，不会频繁闪烁或断开
3. ✅ 断开/重连功能正常工作

### 4.4 快速验收命令（新加坡端）

```bash
# Boss 在新加坡服务器执行，观察连接日志
tail -f /tmp/openclaw/openclaw-*.log | grep -i "websocket\|connect"
```

如果看到来自手机的连接记录，说明连接成功。

### 4.5 验收签字

| 验收人 | 日期 | 签字 |
|--------|------|------|
| Boss | ________ | ⬜ 通过 / ⬜ 不通过 |

---

## 📊 M2 状态

| 阶段 | 状态 |
|------|------|
| PM PRD | ✅ 已定义 |
| TL 方案 | ✅ 已定义 |
| QA 标准 | ✅ 已定义 |
| 团队对齐 | ✅ 已确认 |
| 执行 | ✅ 已完成 |
| 验收 | ✅ 已通过 |

### Sprint Log

**2026-03-10 12:35 (UTC+8) - M2 SDLC 对齐开始**
- Git 备份: `e1daa8e150106d2a13a84a0f0cbb88e5d8978e95`

**2026-03-10 13:08 (UTC+8) - M2 执行启动**
- Git 备份: `ff2909b34176c653e1754657c9a228ff43e64db7`
- 执行者: ClawOS Team

**2026-03-10 14:49 (UTC+8) - Bug M2-B1 发现**
- 问题: Gateway Challenge 协议不匹配
- 现象: `client.mode: must be equal to constant`

**2026-03-10 17:19 (UTC+8) - M2 完成 ✅**
- Bug 修复: `client.mode` 从 `"operator"` 改为 `"cli"`
- Git Hash (SG): `37735d750e8e997b3785377acd0f3bef52d0dac7`
- 连接状态: ✅ 已确认，正在接收心跳事件

### QA 验证结果

| Test ID | 测试项 | 状态 |
|---------|--------|------|
| QA-1 | 编译测试 | ✅ BUILD SUCCESSFUL |
| QA-2 | onOpen 方法 | ✅ WebSocket opened |
| QA-3 | Authorization header | ✅ Token 已发送 |
| QA-4 | ConnectionState 枚举 | ✅ 正常工作 |
| QA-5 | 端到端连接测试 | ✅ Response: hello-ok, protocol: 3 |
| BUG-QA-1 | 连接保持测试 | ✅ > 60秒 |
| BUG-QA-2 | 日志验证 | ✅ 无 Closing 错误 |
| BUG-QA-3 | UI 状态验证 | ✅ 手机显示 🟢 |
| BUG-QA-4 | 消息收发测试 | ✅ 接收 tick/health 事件 |

---

*Created: 2026-03-10 12:35 (UTC+8)*
