# Bug M3-B2: Toggle Button 无法点击

## 📋 Bug 报告

| 项目 | 内容 |
|------|------|
| **Bug ID** | M3-B2 |
| **严重级别** | P0 - Critical |
| **发现时间** | 2026-03-10 22:41 (UTC+8) |
| **发现者** | Boss |

---

## 🐛 问题现象

| # | 问题描述 |
|---|----------|
| 1 | Toggle Button 无法点击 |

---

## 🔍 TL 分析

### 可能原因

1. **点击区域太小** - Switch 本身太小，难以点击
2. **点击事件被拦截** - LinearLayout 可能拦截了点击事件
3. **Switch enabled=false** - Switch 被禁用导致无法响应点击

### 验证方式

```bash
# UI Automator Dump 检查
grep 'connectionToggle\|connectionSwitch' ui.xml

# 关键属性检查:
# - clickable="true" 
# - enabled="true"
# - bounds 大小是否足够
```

---

## 🔧 修复方案

### 方案 A: 增大点击区域

```xml
<LinearLayout
    android:id="@+id/connectionToggle"
    android:layout_width="wrap_content"
    android:layout_height="wrap_content"
    android:minWidth="120dp"
    android:minHeight="48dp"
    android:clickable="true"
    android:background="?attr/selectableItemBackground">
```

### 方案 B: 使用 ImageButton 替代

```xml
<ImageButton
    android:id="@+id/connectionToggle"
    android:layout_width="48dp"
    android:layout_height="48dp"
    android:src="@drawable/ic_connection_toggle"
    android:background="?attr/selectableItemBackground"/>
```

---

## 🧪 QA 自动化测试

### 测试脚本

```bash
#!/bin/bash
# test_toggle_clickable.sh

ADB='adb -s 100.96.54.73:42785'

# 1. 检查 clickable 属性
CLICKABLE=$($ADB shell uiautomator dump /sdcard/ui.xml && \
  $ADB pull /sdcard/ui.xml - 2>/dev/null | \
  grep 'connectionToggle' | grep -o 'clickable="[^"]*"' | head -1)

echo "connectionToggle clickable: $CLICKABLE"

# 2. 检查点击响应
$ADB shell input tap 932 348
sleep 2

# 3. 验证状态变化
STATUS=$($ADB shell uiautomator dump /sdcard/ui2.xml && \
  $ADB pull /sdcard/ui2.xml - 2>/dev/null | \
  grep 'connectionStatus' | grep -o 'text="[^"]*"' | head -1)

echo "After click, status: $STATUS"
```

---

## 📊 测试执行记录

| Test ID | 测试项 | 状态 | 备注 |
|---------|--------|------|------|
| M3-B2-T1 | Toggle clickable=true | ✅ 通过 | `clickable="true"` |
| M3-B2-T2 | Toggle enabled=true | ✅ 通过 | `enabled="true"` |
| M3-B2-T3 | 点击后状态变化 | ✅ 通过 | "未连接" → "已连接" → "未连接" |
| M3-B2-T4 | 点击区域 >= 48dp | ✅ 通过 | bounds="[817,290][1080,406]" ≈ 116dp × 48dp |

---

## 🔧 修复内容

### 根因
点击坐标错误：Y=185 在按钮上方，应为 Y=350

### 解决方案
使用 Material Button 替代 LinearLayout + Switch

```xml
<Button
    android:id="@+id/connectionToggle"
    android:text="未连接"
    android:backgroundTint="#444466"
    style="@style/Widget.MaterialComponents.Button"/>
```

---

## ✅ Bug 状态

| 项目 | 状态 |
|------|------|
| **Bug ID** | M3-B2 |
| **严重级别** | P0 |
| **状态** | ✅ **已修复** |
| **修复时间** | 2026-03-10 22:50 (UTC+8) |

---

*创建时间: 2026-03-10 22:41 (UTC+8)*
