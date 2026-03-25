# Bug Ticket: M2-B1 - Gateway Challenge 协议不匹配

## 🐛 Bug 描述

### 发现时间
2026-03-10 14:49 (UTC+8)

### 严重级别
**P0 - Blocker** (阻止 M2 完成)

### Bug 现象
手机 App 能够成功建立 WebSocket 连接，收到 Gateway 发送的 `connect.challenge` 挑战消息，但响应后连接立即被关闭。

### 错误日志
```
手机端:
✅ WebSocket opened
📩 Message received: {"type":"event","event":"connect.challenge","payload":{"nonce":"..."}}
🔑 Challenge response sent (JSON with nonce): true
Closing: 1000 /

Gateway端:
{"handshake":"pending","durationMs":33692}
closed before connect
```

### 根因分析
App 发送的 Challenge Response 格式与 OpenClaw Gateway 期望的格式不匹配。

**已尝试的响应格式：**
1. ❌ `{"type":"action","action":"connect.challengeResponse","payload":{"token":"..."}}`
2. ❌ 直接发送 token 字符串
3. ❌ `{"token":"...","nonce":"..."}`

### 影响范围
- M2 鉴权握手无法完成
- 后续 M3-M6 里程碑被阻塞

---

## 📋 SDLC 修复流程

### 1️⃣ PM - Bug Fix 需求

| ID | 需求 | 优先级 |
|----|------|--------|
| BUG-1 | App 必须正确响应 Gateway 的 challenge | P0 |
| BUG-2 | 连接必须保持稳定超过 30 秒 | P0 |
| BUG-3 | UI 显示 🟢 已连接主脑 | P0 |

### 2️⃣ TL - 技术方案

**调查步骤：**
1. 阅读 OpenClaw Gateway 源码/文档，确定正确的 challenge response 格式
2. 使用 wscat 等工具手动测试协议
3. 实现正确的响应逻辑

### 3️⃣ QA - 验证标准

| Test ID | 测试项 | 通过标准 |
|---------|--------|----------|
| BUG-QA-1 | 连接保持测试 | 连接保持 > 60秒不断开 |
| BUG-QA-2 | 日志验证 | 无 "Closing" 或 "handshake failed" 错误 |
| BUG-QA-3 | UI 状态验证 | 手机显示 🟢 已连接主脑 |
| BUG-QA-4 | 消息收发测试 | App 能收到 Gateway 发送的消息 |

### 4️⃣ 手动验收测试

| Step | 操作 | 预期结果 |
|------|------|----------|
| 1 | 打开 LobsterApp | 状态显示 🟢 已连接主脑 |
| 2 | 等待 60 秒 | 状态保持 🟢 |
| 3 | 查看手机日志 | 无 "Closing" 错误 |
| 4 | 查看 Gateway 日志 | handshake: success |

---

## 📊 Bug 状态

| 阶段 | 状态 |
|------|------|
| Bug 发现 | ✅ 已记录 |
| PM 需求 | ✅ 已定义 |
| TL 方案 | ✅ 已调查 |
| QA 标准 | ✅ 已定义 |
| 修复实施 | ✅ 已完成 |
| 验收测试 | ✅ 已通过 |

### 修复记录

**根因**: `client.mode` 发送了 `"operator"`，但 Gateway 只接受: `cli`, `webchat`, `ui`, `backend`, `node`, `probe`, `test`

**修复方案**: 将 `mode` 从 `"operator"` 改为 `"cli"`

**修复时间**: 2026-03-10 17:19 (UTC+8)

**Git Hash**: `37735d750e8e997b3785377acd0f3bef52d0dac7`

---

## 🔧 下一步行动

1. **TL**: 阅读 OpenClaw Gateway 协议文档
2. **TL**: 使用 wscat 手动测试正确的响应格式
3. **TL**: 实现正确的 BrainLink.kt 响应逻辑
4. **QA**: 执行验证测试
5. **Boss**: 手动验收

---

*Created: 2026-03-10 14:49 (UTC+8)*
