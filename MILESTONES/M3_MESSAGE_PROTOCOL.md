# M3: 消息协议 (Message Protocol)

## 📊 状态

| 阶段 | 状态 |
|------|------|
| PM PRD | ✅ 已完成 |
| TL 方案 | ✅ 已完成 |
| QA 标准 | ✅ 已完成 |
| 团队对齐 | ⏳ 待Boss确认 |
| 执行 | ⏳ 待开始 |
| 验收 | ⏳ 待开始 |

---

## 1️⃣ PM - 产品需求文档 (PRD)

### 1.1 需求背景
M2 已实现 WebSocket 连接和鉴权握手，但 App 尚无法发送/接收消息。M3 需要实现完整的消息协议，同时添加连接状态控制功能。

### 1.2 功能需求

| ID | 需求描述 | 优先级 |
|----|----------|--------|
| **FR-1** | 页面右上角添加连接状态 Toggle 开关 | P0 |
| **FR-2** | Toggle 显示当前连接状态 (🟢连接/⚪断开) | P0 |
| **FR-3** | 点击 Toggle 可手动连接/断开主脑 | P0 |
| **FR-4** | 实现 OpenClaw JSON 消息协议发送 | P0 |
| **FR-5** | 实现消息接收并显示在 UI | P0 |
| **FR-6** | 支持文本消息双向通信 | P0 |

### 1.3 连接 Toggle 交互设计

```
┌─────────────────────────────────────────────────────────────┐
│  🦞 LobsterApp                           [🟢 已连接] ▼     │
├─────────────────────────────────────────────────────────────┤
│                                                             │
│  [消息区域]                                                 │
│                                                             │
└─────────────────────────────────────────────────────────────┘

状态变化:
🟢 已连接 → 点击 → 断开 → ⚪ 已断开
⚪ 已断开 → 点击 → 连接 → 🟢 已连接
```

### 1.4 消息协议格式

```json
// 发送消息
{
  "type": "req",
  "id": "uuid-v4",
  "method": "chat.send",
  "params": {
    "message": "用户输入的文本"
  }
}

// 接收响应
{
  "type": "res",
  "id": "uuid-v4",
  "result": {
    "message": "AI 响应文本"
  }
}
```

### 1.5 非功能需求

| ID | 需求描述 |
|----|----------|
| NFR-1 | 连接/断开操作响应时间 < 2秒 |
| NFR-2 | 消息发送后响应时间 < 5秒 |
| NFR-3 | 断开连接时显示友好提示 |

### 1.6 范围边界

**In Scope:**
- 连接 Toggle UI 组件
- 手动连接/断开控制
- 文本消息发送
- 文本消息接收
- 基础消息显示

**Out of Scope:**
- 语音传输（M4）
- 后台保活（M5）
- 断线重连（M6）

---

## 2️⃣ TL - 技术实现方案

### 2.1 技术架构

```
┌─────────────────────────────────────────────────────────────┐
│                    MainActivity.kt                          │
├─────────────────────────────────────────────────────────────┤
│  - ConnectionToggle (右上角开关)                            │
│  - MessageInput (消息输入框)                                │
│  - MessageList (消息列表)                                   │
│  - BrainLink (WebSocket 管理)                               │
└─────────────────────────────────────────────────────────────┘
                              │
                              ▼
┌─────────────────────────────────────────────────────────────┐
│                      BrainLink.kt                           │
├─────────────────────────────────────────────────────────────┤
│  + connect()                                                │
│  + disconnect()                                             │
│  + sendMessage(text: String)                                │
│  + connectionState: StateFlow<ConnectionState>              │
│  - onMessageReceived(message: String)                       │
└─────────────────────────────────────────────────────────────┘
```

### 2.2 UI 组件设计

#### ConnectionToggle.kt

```kotlin
@Composable
fun ConnectionToggle(
    isConnected: Boolean,
    onToggle: () -> Unit
) {
    Row(
        verticalAlignment = Alignment.CenterVertically,
        modifier = Modifier.clickable { onToggle() }
    ) {
        Icon(
            imageVector = if (isConnected) Icons.Filled.Circle else Icons.Outlined.Circle,
            tint = if (isConnected) Color.Green else Color.Gray,
            contentDescription = "Connection Status"
        )
        Spacer(modifier = Modifier.width(4.dp))
        Text(
            text = if (isConnected) "已连接" else "已断开",
            style = MaterialTheme.typography.bodySmall
        )
    }
}
```

### 2.3 消息协议实现

#### 发送消息

```kotlin
fun sendMessage(text: String) {
    val message = JSONObject().apply {
        put("type", "req")
        put("id", UUID.randomUUID().toString())
        put("method", "chat.send")
        put("params", JSONObject().apply {
            put("message", text)
        })
    }
    webSocket?.send(message.toString())
}
```

#### 接收消息

```kotlin
override fun onMessage(webSocket: WebSocket, text: String) {
    val json = JSONObject(text)
    when (json.optString("type")) {
        "res" -> {
            val message = json.getJSONObject("result").optString("message")
            _receivedMessages.value = _receivedMessages.value + message
        }
        "event" -> {
            // 处理事件消息
        }
    }
}
```

### 2.4 文件变更

| 文件 | 变更类型 | 说明 |
|------|----------|------|
| `MainActivity.kt` | 修改 | 添加 ConnectionToggle UI |
| `BrainLink.kt` | 修改 | 添加 connect/disconnect 公开方法 |
| `ConnectionToggle.kt` | 新增 | 连接状态切换组件 |
| `MessageAdapter.kt` | 新增 | 消息列表适配器 |
| `activity_main.xml` | 修改 | 添加消息输入框和列表 |

### 2.5 实施步骤

| Step | 任务 | 预计时间 |
|------|------|----------|
| 1 | 创建 ConnectionToggle 组件 | 15 min |
| 2 | 在 MainActivity 添加 Toggle 到右上角 | 10 min |
| 3 | 实现 BrainLink.connect()/disconnect() | 15 min |
| 4 | 实现消息发送逻辑 | 20 min |
| 5 | 实现消息接收和 UI 更新 | 20 min |
| 6 | 测试验证 | 20 min |

---

## 3️⃣ QA - 测试方案

### 3.1 自动化测试

| Test ID | 测试项 | 预期结果 |
|---------|--------|----------|
| QA-1 | App 启动显示 Toggle | 右上角显示 ⚪ 已断开 |
| QA-2 | 点击 Toggle 连接 | 显示 🟢 已连接 |
| QA-3 | 连接状态下发送消息 | 收到 AI 响应 |
| QA-4 | 点击 Toggle 断开 | 显示 ⚪ 已断开 |
| QA-5 | 断开状态下发送消息 | 提示"未连接主脑" |

### 3.2 手动验收步骤

```
1. 启动 LobsterApp
2. 确认右上角显示 "⚪ 已断开"
3. 点击 Toggle，确认变为 "🟢 已连接"
4. 输入消息 "你好"，点击发送
5. 确认收到 AI 响应
6. 点击 Toggle 断开连接
7. 确认显示 "⚪ 已断开"
```

---

## 📝 Sprint Log

| 时间 | 事件 | Git Hash |
|------|------|----------|
| 2026-03-10 21:01 | M3 SDLC 启动 | - |
| 2026-03-10 21:05 | PM/TL/QA 完成 | `7d423e7` |
| 2026-03-10 21:45 | M3 执行完成 | `0cfbad7` |
| 2026-03-10 22:35 | Bug M3-B1 修复 | `d1c526a` |
| 2026-03-10 22:50 | Bug M3-B2 修复 | `1259f31` |
| 2026-03-10 23:10 | Bug M3-B3 修复 | `6bd1d76` |

---

## ✅ 验收结果

| Test ID | 测试项 | 状态 |
|---------|--------|------|
| M3-T1 | 连接 Toggle 响应 | ✅ 通过 |
| M3-T2 | 断开 Toggle 响应 | ✅ 通过 |
| M3-T3 | 发送消息 | ✅ 通过 |
| M3-T4 | 发送后连接保持 | ✅ 通过 |

---

## 🐛 Bug 修复记录

| Bug ID | 问题 | 状态 |
|--------|------|------|
| M3-B1 | 断开后自动重连 | ✅ 已修复 |
| M3-B2 | Toggle 无法点击 | ✅ 已修复 |
| M3-B3 | 发送消息后连接失败 | ✅ 已修复 |

---

*创建时间: 2026-03-10 21:01 (UTC+8)*
*最后更新: 2026-03-10 21:45 (UTC+8)*
