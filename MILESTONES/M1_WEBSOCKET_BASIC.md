# Milestone 1: WebSocket 基础层

## 📋 SDLC 细化文档

---

## 1️⃣ PM - 产品需求文档 (PRD)

### 1.1 需求背景
当前 ClawOS 依赖 ADB 隧道进行通信，存在以下问题：
- 运行时必须保持 MacBook 在线
- ADB 连接不稳定，频繁断开
- 无法实现真正的"去中心化"移动体验

### 1.2 功能需求
| ID | 需求描述 | 优先级 |
|----|----------|--------|
| PRD-1 | App 能够通过 OkHttp 库建立 WebSocket 连接 | P0 |
| PRD-2 | App 能够在 AndroidManifest 中声明网络权限 | P0 |
| PRD-3 | App 能够编译通过并生成可安装的 APK | P0 |
| PRD-4 | 创建 `BrainLink.kt` 类作为 WS 管理器 | P0 |
| PRD-5 | 提供 `connect()`, `disconnect()`, `send()` 方法接口 | P1 |

### 1.3 非功能需求
| ID | 需求描述 |
|----|----------|
| NFR-1 | 代码遵循 Kotlin 编码规范 |
| NFR-2 | 所有改动需 Git commit 并记录 hash |

### 1.4 范围边界
**In Scope:**
- 添加依赖
- 创建类骨架
- 编译验证

**Out of Scope:**
- 实际网络连接（M2）
- 消息协议（M3）
- 音频传输（M4）

---

## 2️⃣ TL - 技术实现方案

### 2.1 技术选型
| 组件 | 选型 | 理由 |
|------|------|------|
| WebSocket 库 | OkHttp 4.12.0 | 成熟稳定，Android 官方推荐，支持 Kotlin 协程 |
| 网络权限 | `INTERNET` | 标准 Android 网络权限 |
| 架构模式 | Singleton | WS 连接需要全局单例管理 |

### 2.2 文件变更清单
```
LobsterApp/
├── app/
│   ├── build.gradle          # +OkHttp 依赖
│   └── src/main/
│       ├── AndroidManifest.xml  # +INTERNET 权限
│       └── java/com/lobster/app/
│           └── BrainLink.kt      # 新建 WS 管理器类
```

### 2.3 BrainLink.kt 接口设计
```kotlin
package com.lobster.app

import okhttp3.OkHttpClient
import okhttp3.WebSocket

/**
 * ClawOS 直连主脑管理器
 * 负责维护与新加坡 Gateway 的 WebSocket 连接
 */
object BrainLink {
    
    private const val GATEWAY_URL = "ws://100.92.90.36:18789"
    private const val GATEWAY_TOKEN = "758684471ce06b1cc57e47e0aa6cd58b95ee546b2a0e4e9c"
    
    private var client: OkHttpClient? = null
    private var webSocket: WebSocket? = null
    
    /**
     * 建立与主脑的连接
     * M1 阶段：仅打印日志，不实际连接
     */
    fun connect() {
        android.util.Log.d("BrainLink", "M1: connect() called - skeleton implementation")
        // M2 将实现实际连接逻辑
    }
    
    /**
     * 断开与主脑的连接
     */
    fun disconnect() {
        android.util.Log.d("BrainLink", "M1: disconnect() called")
    }
    
    /**
     * 发送消息到主脑
     * @param message JSON 格式的消息字符串
     */
    fun send(message: String) {
        android.util.Log.d("BrainLink", "M1: send() called with: $message")
    }
    
    /**
     * 检查连接状态
     */
    fun isConnected(): Boolean {
        return webSocket != null
    }
}
```

### 2.4 build.gradle 变更
```gradle
dependencies {
    // ... 现有依赖 ...
    
    // WebSocket 支持
    implementation("com.squareup.okhttp3:okhttp:4.12.0")
}
```

### 2.5 AndroidManifest.xml 变更
```xml
<!-- 在 <manifest> 标签下添加 -->
<uses-permission android:name="android.permission.INTERNET" />
```

### 2.6 实施步骤
| Step | 操作 | 验证点 |
|------|------|--------|
| 1 | 修改 `app/build.gradle` | sync 成功 |
| 2 | 修改 `AndroidManifest.xml` | 无报错 |
| 3 | 创建 `BrainLink.kt` | 文件存在 |
| 4 | 执行 `./gradlew assembleDebug` | BUILD SUCCESSFUL |
| 5 | Git commit | 获得 commit hash |

---

## 3️⃣ QA - 自动化测试方案

### 3.1 测试标准定义

**Milestone 成功 = 以下 5 项测试全部通过**

| Test ID | 测试项 | 测试方法 | 预期结果 | 通过标准 |
|---------|--------|----------|----------|----------|
| QA-1 | 编译测试 | `./gradlew assembleDebug` | BUILD SUCCESSFUL | ✅ 返回码 0 |
| QA-2 | 依赖验证 | `grep "okhttp" app/build.gradle` | 找到 okhttp 依赖行 | ✅ 包含 "okhttp" |
| QA-3 | 权限验证 | `grep "INTERNET" app/src/main/AndroidManifest.xml` | 找到权限声明 | ✅ 包含 "INTERNET" |
| QA-4 | 类文件验证 | `ls app/src/main/java/com/lobster/app/BrainLink.kt` | 文件存在 | ✅ 文件存在 |
| QA-5 | 接口验证 | `grep "fun connect" BrainLink.kt` | 找到 connect 方法 | ✅ 包含 "fun connect" |

### 3.2 自动化测试脚本
```bash
#!/bin/bash
# M1_QA_Test.sh

echo "========================================="
echo "  M1 QA Automated Test Suite"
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

# QA-2: 依赖验证
echo -n "[QA-2] 依赖验证... "
if grep -q "okhttp" app/build.gradle; then
    echo "✅ PASS"
    ((PASS++))
else
    echo "❌ FAIL"
    ((FAIL++))
fi

# QA-3: 权限验证
echo -n "[QA-3] 权限验证... "
if grep -q "INTERNET" app/src/main/AndroidManifest.xml; then
    echo "✅ PASS"
    ((PASS++))
else
    echo "❌ FAIL"
    ((FAIL++))
fi

# QA-4: 类文件验证
echo -n "[QA-4] 类文件验证... "
if [ -f "app/src/main/java/com/lobster/app/BrainLink.kt" ]; then
    echo "✅ PASS"
    ((PASS++))
else
    echo "❌ FAIL"
    ((FAIL++))
fi

# QA-5: 接口验证
echo -n "[QA-5] 接口验证... "
if grep -q "fun connect" app/src/main/java/com/lobster/app/BrainLink.kt; then
    echo "✅ PASS"
    ((PASS++))
else
    echo "❌ FAIL"
    ((FAIL++))
fi

echo "========================================="
echo "  结果: $PASS/5 通过, $FAIL/5 失败"
echo "========================================="

if [ $FAIL -eq 0 ]; then
    echo "🎉 M1 Milestone SUCCESS"
    exit 0
else
    echo "⚠️ M1 Milestone FAILED"
    exit 1
fi
```

### 3.3 验收签字
- [ ] PM 确认 PRD 覆盖完整
- [ ] TL 确认技术方案可行
- [ ] QA 确认测试标准明确

---

## 📊 M1 状态

| 阶段 | 状态 |
|------|------|
| PM PRD | ✅ 已定义 |
| TL 方案 | ✅ 已定义 |
| QA 标准 | ✅ 已定义 |
| 团队对齐 | ✅ 已确认 |
| 执行 | ✅ 已完成 |
| 验收 | ✅ 已通过 |

### Sprint Log

**2026-03-10 11:59 (UTC+8) - Sprint Start**
- Git 备份完成: `daf2418292ab38b78001452056c919a4be1eb2c8`
- M1 执行已委托给 ClawOS Team (subagent: b3ddd0cb)
- 执行内容: OkHttp依赖 + INTERNET权限 + BrainLink.kt

**2026-03-10 12:05 (UTC+8) - M1 完成 ✅**
- Mac 端 Git 初始化: `dfd685f`
- M1 标签已创建: `git tag M1`
- 编译成功: BUILD SUCCESSFUL in 12s
- 所有 QA 测试通过 (5/5)

### QA 验证结果

| Test ID | 测试项 | 状态 |
|---------|--------|------|
| QA-1 | 编译测试 | ✅ PASS |
| QA-2 | okhttp 依赖 | ✅ PASS |
| QA-3 | INTERNET 权限 | ✅ PASS |
| QA-4 | BrainLink.kt | ✅ PASS |
| QA-5 | connect() 方法 | ✅ PASS |

---

*Created: 2026-03-10 11:48 (UTC+8)*
