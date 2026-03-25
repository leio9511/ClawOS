# M2 Agile SDLC 开发流程总结

## 📋 概述

M2 是 ClawOS Phase 9 的第二个里程碑，目标是实现 App 与新加坡 Gateway 的 WebSocket 鉴权握手。整个开发过程严格遵循 Agile SDLC 流程，包括一个关键的 Bug 修复。

---

## 🔄 开发流程

### 阶段 1: SDLC 对齐 (12:35 - 13:08)

```
PM 定义 PRD → TL 定义技术方案 → QA 定义测试标准 → Boss 确认
```

| 角色 | 输出文档 | 内容 |
|------|----------|------|
| PM | PRD | 5 个功能需求 + 3 个非功能需求 |
| TL | 技术方案 | BrainLink.kt 接口设计 + 实施步骤 |
| QA | 测试方案 | 5 项自动化测试 + 手动验收步骤 |

**关键决策**: 使用 OkHttp WebSocket + Token Bearer 鉴权

---

### 阶段 2: 执行与 Bug 发现 (13:08 - 14:49)

```
执行代码 → 编译成功 → 安装测试 → 连接失败 → Bug 发现
```

**执行结果**:
- ✅ 编译成功
- ✅ 安装成功
- ❌ 连接失败: `client.mode: must be equal to constant`

---

### 阶段 3: Bug 修复 SDLC (14:49 - 17:19)

```
Bug 记录 → PM 定义修复需求 → TL 调查根因 → QA 定义验证标准 → 修复实施 → 验收通过
```

#### Bug Ticket: M2-B1

| 项目 | 内容 |
|------|------|
| **严重级别** | P0 - Blocker |
| **现象** | Gateway 发送 challenge 后关闭连接 |
| **根因** | `client.mode="operator"` 不是有效值 |
| **调查过程** | 阅读 OpenClaw 协议文档 → 发现 `GATEWAY_CLIENT_MODES` 枚举 |
| **有效值** | `cli`, `webchat`, `ui`, `backend`, `node`, `probe`, `test` |
| **修复方案** | 将 `mode` 改为 `"cli"` |

#### 调试过程

| 尝试 | 发送内容 | 结果 |
|------|----------|------|
| 1 | `{"token":"...", "nonce":"..."}` | ❌ invalid request frame |
| 2 | 直接发送 token 字符串 | ❌ invalid request frame |
| 3 | `{"type":"req", "method":"connect", "client":{"mode":"operator"}}` | ❌ mode must be equal to constant |
| 4 | `{"type":"req", "method":"connect", "client":{"mode":"cli"}}` | ✅ hello-ok, protocol: 3 |

---

## 📊 最终验收

| Test ID | 测试项 | 状态 |
|---------|--------|------|
| QA-1 | 编译测试 | ✅ |
| QA-2 | onOpen 方法 | ✅ |
| QA-3 | Authorization header | ✅ |
| QA-4 | ConnectionState 枚举 | ✅ |
| QA-5 | 端到端连接测试 | ✅ |
| BUG-QA-1 | 连接保持 > 60秒 | ✅ |
| BUG-QA-2 | 无 Closing 错误 | ✅ |
| BUG-QA-3 | UI 显示 🟢 | ✅ |
| BUG-QA-4 | 接收心跳事件 | ✅ |

---

## 📝 经验总结

### 成功实践

1. **SDLC 对齐先行**: 在编码前对齐 PRD/TL/QA 三方，确保目标清晰
2. **Git 版本控制**: 每个阶段都有 Git 备份，可随时回滚
3. **协议文档阅读**: Bug 调查时阅读官方文档，快速定位问题
4. **自动化测试**: QA 标准定义明确，验证高效

### 改进点

1. **协议兼容性**: 应提前阅读协议文档，避免字段格式错误
2. **网络稳定性**: Tailscale 连接不稳定增加了调试难度
3. **日志可视化**: 手机日志查看效率较低，需要改进

---

## 🏆 交付物

| 交付物 | 路径 | Git Hash |
|--------|------|----------|
| M1 文档 | `ClawOS/MILESTONES/M1_WEBSOCKET_BASIC.md` | `dfd685f` |
| M2 文档 | `ClawOS/MILESTONES/M2_AUTH_HANDSHAKE.md` | `37735d7` |
| Bug Ticket | `ClawOS/BUGS/M2-B1_CHALLENGE_PROTOCOL.md` | `37735d7` |
| 项目看板 | `ClawOS/PHASE9_AGILE_PLAN.md` | `37735d7` |
| Android 代码 | Mac: `~/Projects/LobsterApp` | - |

---

*总结时间: 2026-03-10 17:25 (UTC+8)*
