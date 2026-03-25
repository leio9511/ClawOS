# M3 部署指南

## 📁 文件列表

| 文件 | 目标路径 | 说明 |
|------|----------|------|
| `ConnectionToggle.kt` | `app/src/main/java/com/example/lobster/ui/components/` | 连接状态组件 |
| `BrainLink.kt` | `app/src/main/java/com/example/lobster/network/` | WebSocket 管理 |
| `MainActivity.kt` | `app/src/main/java/com/example/lobster/` | 主界面 |

---

## 🚀 部署步骤

### 方式 A: 从 Mac 直接拉取

```bash
# 在 Mac 上执行
cd ~/Projects/LobsterApp

# 拉取新加坡服务器代码
scp root@100.92.90.36:/root/.openclaw/workspace/ClawOS/code/M3/*.kt app/src/main/java/com/example/lobster/

# 创建组件目录
mkdir -p app/src/main/java/com/example/lobster/ui/components
mv app/src/main/java/com/example/lobster/ConnectionToggle.kt app/src/main/java/com/example/lobster/ui/components/

# 创建网络目录
mkdir -p app/src/main/java/com/example/lobster/network
mv app/src/main/java/com/example/lobster/BrainLink.kt app/src/main/java/com/example/lobster/network/
```

### 方式 B: 手动复制

1. 将 `ConnectionToggle.kt` 复制到 `app/src/main/java/com/example/lobster/ui/components/`
2. 将 `BrainLink.kt` 复制到 `app/src/main/java/com/example/lobster/network/`
3. 将 `MainActivity.kt` 覆盖到 `app/src/main/java/com/example/lobster/`

---

## ✅ 验证步骤

```bash
# 编译
./gradlew assembleDebug

# 安装
adb install -r app/build/outputs/apk/debug/app-debug.apk

# 启动 App 后:
# 1. 右上角显示 "⚪ 已断开"
# 2. 点击 Toggle → 显示 "🟢 已连接"
# 3. 输入消息 "你好" → 收到 AI 响应
# 4. 点击 Toggle → 显示 "⚪ 已断开"
```

---

## ⚠️ 注意事项

1. 确保 Pixel Wireless ADB 已启动: `adb tcpip 5555`
2. 确保 Mac 和 Pixel 在同一 Tailscale 网络
3. Gateway 地址: `ws://100.92.90.36:18789`
4. Token 在 `BrainLink.kt` 中硬编码 (后续可改为配置)

---

*生成时间: 2026-03-10 21:20 (UTC+8)*
