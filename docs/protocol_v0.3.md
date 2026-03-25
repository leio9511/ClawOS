# Lobster Shell v0.3 智能闭环协议

**版本:** v0.3  
**代号:** Sprint 3 - 智能合体  
**日期:** 2026-03-08  
**状态:** 草案

---

## 概述

本协议定义了龙虾项目（Lobster Shell）的完整闭环通信流程：
- **听众**：手机端，负责录音采集与用户反馈
- **大脑**：新加坡服务器，负责语音识别与指令下发
- **闭环目标**：实现从录音 -> 识别 -> 反馈的完整自动化流程

---

## 1. 通信流程

### 1.1 手机录音结束瞬间

**触发条件：** 用户停止录音（手动/自动超时）

**执行流程：**

```
[录音结束]
    │
    ├─→ 1. 本地保存音频文件
    │      路径: /storage/emulated/0/lobster/audio/{timestamp}.m4a
    │      格式: AAC (低延迟，高质量)
    │
    ├─→ 2. 生成元数据
    │      {
    │        "audio_id": "{timestamp}_{device_id}",
    │        "duration_ms": {录音时长},
    │        "sample_rate": 16000,
    │        "timestamp": "{ISO8601}",
    │        "device_id": "{设备唯一标识}",
    │        "location": "approximate|exact|null"
    │      }
    │
    └─→ 3. 触发上传通知
           方式: MQTT 消息（低延迟推送）
           Topic: lobster/audio/upload
           Payload:
           {
             "type": "audio_ready",
             "audio_id": "{audio_id}",
             "local_path": "{本地路径}",
             "metadata": {...},
             "priority": "normal|high"
           }
```

**上传策略：**
- **WiFi 环境**：立即上传至新加坡服务器
- **移动网络**：等待用户确认或 WiFi 可用（可配置）
- **上传端点**：`https://lobster.sg.example.com/api/v1/audio/upload`

### 1.2 新加坡识别完成后

**触发条件：** 语音识别引擎完成处理

**下发指令格式：**

```json
{
  "type": "recognition_result",
  "audio_id": "{audio_id}",
  "status": "success|failed|partial",
  "timestamp": "{ISO8601}",
  "result": {
    "transcript": "识别的文本内容",
    "confidence": 0.95,
    "language": "zh-CN",
    "intent": {
      "action": "query|command|unknown",
      "category": "etf_monitor|market_query|system_control|general",
      "entities": [
        {
          "type": "stock_code|price|time",
          "value": "512690",
          "confidence": 0.98
        }
      ]
    }
  },
  "actions": [
    {
      "type": "show_card",
      "card_type": "system_status|audio_recognition|alert",
      "payload": {...}
    },
    {
      "type": "execute_command",
      "command": "start_etf_monitor|stop_etf_monitor|refresh_data",
      "params": {...}
    }
  ],
  "follow_up": {
    "need_confirmation": false,
    "suggested_responses": ["继续监控", "停止监控"]
  }
}
```

---

## 2. 卡片定义

### 2.1 System Status 卡片

**用途：** 展示系统运行状态，可随时唤起或定时推送

**数据结构：**

```json
{
  "card_type": "system_status",
  "card_id": "{unique_id}",
  "timestamp": "{ISO8601}",
  "data": {
    "memory": {
      "used_mb": 2048,
      "total_mb": 4096,
      "percent": 50,
      "status": "normal|warning|critical"
    },
    "battery": {
      "level": 75,
      "charging": false,
      "status": "normal|low|critical"
    },
    "etf_monitor": {
      "running": true,
      "last_check": "{ISO8601}",
      "monitored_items": 5,
      "alerts_count": 0
    },
    "network": {
      "type": "wifi|mobile|offline",
      "latency_ms": 120
    }
  },
  "display": {
    "theme": "compact|detailed",
    "highlight": ["etf_monitor.running", "battery.level"]
  }
}
```

**UI 渲染规范：**

```
┌─────────────────────────────┐
│ 📊 系统状态                 │
├─────────────────────────────┤
│ 内存: ████████░░ 2.0/4.0GB  │
│ 电量: ███████░░░ 75% 🔋      │
│ ETF监控: ✅ 运行中 (5个)     │
│ 网络: WiFi | 120ms          │
└─────────────────────────────┘
```

**状态阈值：**
| 指标 | 正常 | 警告 | 危险 |
|------|------|------|------|
| 内存 | <60% | 60-80% | >80% |
| 电量 | >30% | 15-30% | <15% |
| ETF监控 | 运行中 | - | 已停止 |

### 2.2 Audio Recognition 反馈卡片

**用途：** 实时反馈语音识别状态

**状态机：**

```
[待机] → [录音中] → [上传中] → [识别中] → [完成/失败]
                           ↓
                    [显示"正在思考..."]
```

**识别中状态：**

```json
{
  "card_type": "audio_recognition",
  "status": "processing",
  "audio_id": "{audio_id}",
  "display": {
    "text": "正在思考...",
    "animation": "pulse_wave",
    "color": "#4A90E2",
    "icon": "🧠"
  },
  "estimated_time_ms": 2000
}
```

**UI 渲染规范：**

```
┌─────────────────────────────┐
│         🧠 正在思考...       │
│      ～～～～～～～～        │
│     (蓝色脉冲波动画)         │
└─────────────────────────────┘
```

**动画参数：**
- 波纹颜色：`#4A90E2`（信任蓝）
- 波纹频率：1.5 秒周期
- 波纹幅度：渐强渐弱（ease-in-out）

---

## 3. 交互规范

### 3.1 识别失败反馈

**触发条件：**
- 语音质量过差（噪声过大）
- 无法识别语言/方言
- 服务端超时
- 网络错误

**错误类型定义：**

| 错误码 | 类型 | 描述 |
|--------|------|------|
| E001 | AUDIO_QUALITY | 音频质量不足 |
| E002 | LANGUAGE_UNSUPPORTED | 语言/方言不支持 |
| E003 | SERVICE_TIMEOUT | 识别服务超时 |
| E004 | NETWORK_ERROR | 网络连接失败 |
| E005 | SERVER_ERROR | 服务端内部错误 |

**失败反馈 JSON：**

```json
{
  "card_type": "audio_recognition",
  "status": "failed",
  "audio_id": "{audio_id}",
  "error": {
    "code": "E001",
    "type": "AUDIO_QUALITY",
    "message": "音频质量不足，请靠近麦克风或减少背景噪音",
    "retry_suggested": true
  },
  "display": {
    "text": "识别失败",
    "animation": "red_ripple",
    "color": "#E74C3C",
    "icon": "❌",
    "vibration_pattern": [0, 100, 50, 100]
  }
}
```

**红色波纹动画规范：**

```
┌─────────────────────────────┐
│         ❌ 识别失败          │
│      ～～～～～～～～        │
│     (红色波纹向外扩散)       │
│   建议靠近麦克风后重试       │
└─────────────────────────────┘
```

**动画参数：**
- 波纹颜色：`#E74C3C`（警告红）
- 扩散方向：中心向外扩散
- 扩散时长：0.5 秒
- 震动反馈：`[0, 100, 50, 100]`（短促双震）

### 3.2 重试机制

**用户操作：**
- 点击失败卡片 → 重新录音
- 摇晃手机 → 重新录音（可配置）

**自动重试：**
- 网络错误：自动重试 2 次，间隔 3 秒
- 其他错误：不自动重试，需用户确认

### 3.3 部分识别反馈

当识别置信度较低但仍有部分结果时：

```json
{
  "card_type": "audio_recognition",
  "status": "partial",
  "result": {
    "transcript": "512...（不确定）",
    "confidence": 0.65,
    "uncertain_words": ["512"]
  },
  "display": {
    "text": "您说的是 \"512...\" 吗？",
    "color": "#F39C12",
    "icon": "🤔",
    "suggestions": ["512690", "512100", "512500"]
  }
}
```

---

## 4. 通信协议细节

### 4.1 MQTT Topics

| Topic | 方向 | 用途 |
|-------|------|------|
| `lobster/audio/upload` | 手机 → 服务器 | 通知音频就绪 |
| `lobster/audio/result/{device_id}` | 服务器 → 手机 | 下发识别结果 |
| `lobster/status/{device_id}` | 双向 | 系统状态同步 |
| `lobster/command/{device_id}` | 服务器 → 手机 | 执行指令 |

### 4.2 QoS 级别

- 音频通知：QoS 1（至少一次）
- 识别结果：QoS 1（至少一次）
- 状态同步：QoS 0（最多一次）
- 执行指令：QoS 2（恰好一次）

### 4.3 心跳机制

```json
{
  "type": "heartbeat",
  "device_id": "{device_id}",
  "timestamp": "{ISO8601}",
  "status": "active|idle|recording"
}
```

**心跳间隔：** 30 秒

---

## 5. 实现优先级

| 优先级 | 功能 | 备注 |
|--------|------|------|
| P0 | 录音上传 + 基础识别反馈 | MVP 闭环 |
| P1 | System Status 卡片 | 监控可视化 |
| P2 | 红色波纹失败反馈 | 用户体验优化 |
| P3 | 部分识别建议 | 边界场景处理 |

---

## 6. 版本历史

| 版本 | 日期 | 变更 |
|------|------|------|
| v0.1 | 2026-03-01 | 基础录音功能 |
| v0.2 | 2026-03-05 | 录音实现完成 |
| v0.3 | 2026-03-08 | 智能闭环协议（本文档） |

---

**文档所有者：** PM Office  
**审核者：** Boss  
**下次评审：** Sprint 4 规划时
