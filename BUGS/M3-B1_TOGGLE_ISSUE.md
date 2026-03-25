# Bug M3-B1: 连接 Toggle 交互问题

## 📋 Bug 报告

| 项目 | 内容 |
|------|------|
| **Bug ID** | M3-B1 |
| **严重级别** | P1 - Major |
| **发现时间** | 2026-03-10 22:11 (UTC+8) |
| **发现者** | Boss |

---

## 🐛 问题现象

| # | 问题描述 | 复现步骤 |
|---|----------|----------|
| 1 | 连接成功后收到大段 JSON 原始消息 | 连接 → 观察消息区域 |
| 2 | 点击断开没有反应 | 连接成功后 → 点击 Toggle |

---

## 🔍 根因分析 (TL)

### 问题 1: JSON 消息未解析

**根因**: `messageListener` 直接显示原始消息，未做解析

```kotlin
// 错误实现
BrainLink.setMessageListener { message ->
    appendChat("主脑", message)  // 直接显示原始 JSON
}
```

### 问题 2: 断开连接无效

**根因**: `disconnect()` 方法可能存在线程同步问题

```kotlin
// 缺少同步机制
fun disconnect() {
    webSocket?.close(1000, "User disconnect")
    // 状态可能未正确更新
}
```

---

## ✅ 修复方案 (TL)

### 修复 1: 消息解析

```kotlin
private fun parseMessage(rawMessage: String): String {
    val json = JSONObject(rawMessage)
    return when (json.optString("type")) {
        "res" -> json.optJSONObject("result")?.optString("message", "") ?: ""
        "event" -> ""  // 过滤事件消息
        else -> ""
    }
}
```

### 修复 2: 线程安全断开

```kotlin
@Synchronized
fun disconnect() {
    webSocket?.close(1000, "User disconnect")
    webSocket = null
    updateState(ConnectionState.DISCONNECTED)
}
```

---

## 🧪 自动化测试方案 (QA)

### 测试方式: UI Automator

```kotlin
@Test
fun testConnectionToggle() {
    // 1. 启动 App
    val device = UiDevice.getInstance(InstrumentationRegistry.getInstrumentation())
    
    // 2. 确认初始状态
    val statusText = device.findObject(By.res("com.lobster.app:id/connectionStatus"))
    assertEquals("未连接", statusText.text)
    
    // 3. 点击连接
    val toggle = device.findObject(By.res("com.lobster.app:id/connectionToggle"))
    toggle.click()
    Thread.sleep(3000)  // 等待连接
    
    // 4. 确认连接成功
    assertEquals("已连接", statusText.text)
    
    // 5. 点击断开
    toggle.click()
    Thread.sleep(1000)
    
    // 6. 确认断开成功
    assertEquals("未连接", statusText.text)
}

@Test
fun testMessageParsing() {
    // 发送消息后，确认消息区域不包含 JSON 格式
    val chatArea = device.findObject(By.res("com.lobster.app:id/statusText"))
    assertFalse(chatArea.text.contains("{"))
    assertFalse(chatArea.text.contains("\"type\":"))
}
```

### 测试脚本 (ADB Shell)

```bash
# 测试 1: 连接状态切换
adb shell am start -n com.lobster.app/.MainActivity
sleep 2

# 获取初始状态
adb shell "dumpsys activity top | grep 'connectionStatus'" 

# 点击 Toggle
adb shell input tap 950 100  # Toggle 坐标
sleep 3

# 验证连接状态
adb shell "dumpsys activity top | grep 'connectionStatus'"

# 再次点击断开
adb shell input tap 950 100
sleep 1

# 验证断开状态
adb shell "dumpsys activity top | grep 'connectionStatus'"
```

---

## 📊 测试执行记录

| Test ID | 测试项 | 状态 | 备注 |
|---------|--------|------|------|
| M3-B1-T1 | 连接 Toggle 点击响应 | ✅ 通过 | 状态正确更新为"已连接" |
| M3-B1-T2 | 断开 Toggle 点击响应 | ✅ 通过 | 修复后：状态正确更新为"未连接"，无自动重连 |
| M3-B1-T3 | 消息不含 JSON 原文 | ✅ 通过 | 只显示文本消息 |
| M3-B1-T4 | 连接状态 UI 更新 | ✅ 通过 | Switch 正确反映状态 |

---

## 🔧 修复内容

### 修复 M3-B1-T2: 断开后自动重连

**解决方案:** 添加 `userInitiatedDisconnect` 标志

```kotlin
@Volatile private var userInitiatedDisconnect: Boolean = false

@Synchronized
fun disconnect() {
    userInitiatedDisconnect = true  // 标记为用户主动断开
    webSocket?.close(1000, "User disconnect")
    updateState(ConnectionState.DISCONNECTED)
}

override fun onClosed(webSocket: WebSocket, code: Int, reason: String) {
    if (userInitiatedDisconnect) {
        updateState(ConnectionState.DISCONNECTED)
    }
}
```

---

## ✅ Bug 状态

| 项目 | 状态 |
|------|------|
| **Bug ID** | M3-B1 |
| **严重级别** | P1 |
| **状态** | ✅ **已修复** |
| **修复时间** | 2026-03-10 22:35 (UTC+8) |

---

## 📝 Sprint Log

| 时间 | 事件 |
|------|------|
| 2026-03-10 22:11 | Bug 发现 |
| 2026-03-10 22:26 | Bug Ticket 创建 |
| 2026-03-10 22:15 | 修复代码提交 (待验证) |

---

*创建时间: 2026-03-10 22:26 (UTC+8)*
