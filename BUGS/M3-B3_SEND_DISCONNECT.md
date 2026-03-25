# Bug M3-B3: 发送消息后连接失败

## 📋 Bug 报告

| 项目 | 内容 |
|------|------|
| **Bug ID** | M3-B3 |
| **严重级别** | P0 - Critical |
| **发现时间** | 2026-03-10 23:02 (UTC+8) |
| **发现者** | Boss |

---

## 🐛 问题现象

| # | 问题描述 | 复现步骤 |
|---|----------|----------|
| 1 | 发送文字消息后，连接状态变为"连接失败" | 连接成功 → 输入文字 → 发送 → 显示"连接失败" |

---

## 🔍 TL 根因分析

### 问题代码

```kotlin
} else if (type == "res") {
    val ok = json.optBoolean("ok", false)
    
    if (ok) {
        updateState(ConnectionState.CONNECTED)  // 问题：所有响应都被当作连接响应
    } else {
        updateState(ConnectionState.FAILED)     // chat.send 失败时错误标记
    }
}
```

### 根因

`handleMessage` 没有区分 `connect` 响应和 `chat.send` 响应。

---

## 🔧 修复方案

```kotlin
} else if (type == "res") {
    val method = json.optString("method", "")
    
    if (method == "connect" || method == "") {
        // 只有 connect 响应才更新连接状态
        val ok = json.optBoolean("ok", false)
        if (ok) updateState(ConnectionState.CONNECTED)
        else updateState(ConnectionState.FAILED)
    } else {
        // 其他响应转发给消息监听器
        messageListener?.invoke(text)
    }
}
```

---

## 🧪 QA 测试方案

### 自动化测试脚本

```bash
# 1. 连接
adb shell input tap 950 350
sleep 4

# 2. 验证连接状态
# 期望: "已连接"

# 3. 发送消息
adb shell input text 'hello'
adb shell input tap 950 2250  # 发送按钮
sleep 3

# 4. 验证连接状态
# 期望: "已连接" (不是 "连接失败")
```

---

## 📊 测试执行记录

| Test ID | 测试项 | 状态 |
|---------|--------|------|
| M3-B3-T1 | 连接成功 | ✅ 通过 |
| M3-B3-T2 | 发送消息后连接保持 | ✅ 通过 |

---

## ✅ Bug 状态

| 项目 | 状态 |
|------|------|
| **Bug ID** | M3-B3 |
| **严重级别** | P0 |
| **状态** | ✅ **已修复** |
| **修复时间** | 2026-03-10 23:10 (UTC+8) |

---

*创建时间: 2026-03-10 23:02 (UTC+8)*
