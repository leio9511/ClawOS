# 龙虾项目 - 零手动自动化测试流水线

## ⚠️ 军令

> **在没有任何自动化验证的情况下禁止将包交给 Boss**

---

## 🚀 一键执行 (推荐)

```bash
cd /root/.openclaw/workspace/lobster-qa
./auto_pipeline.sh
```

**流水线步骤：**
1. 环境验证 - ADB 连接、应用安装检查
2. 崩溃检测 - 连续 10 次点击不崩溃 = PASS
3. 视觉验证 - 截图分析 UI 状态
4. 报告生成 - JSON + Markdown

**判定标准：**
- ✅ **PASS**: 可以交付给 Boss
- ❌ **FAIL**: 禁止交付，修复后重新测试

---

## 📋 核心脚本

### `auto_pipeline.sh` - 完整流水线

**用途：** 零手动自动化测试，生成最终判定报告

**用法：**
```bash
./auto_pipeline.sh [PACKAGE] [CLICK_X] [CLICK_Y] [ITERATIONS]

# 默认
./auto_pipeline.sh com.lobster.shell 540 1200 10

# 自定义
./auto_pipeline.sh com.lobster.shell 540 1500 20
```

**输出：**
- `/tmp/lobster_pipeline_YYYYMMDD_HHMMSS/PIPELINE_REPORT.md`
- `/tmp/lobster_pipeline_YYYYMMDD_HHMMSS/pipeline_result.json`

---

### `stress_click_and_crash_check.sh` - 崩溃检测

**用途：** 模拟按钮点击，实时捕捉 FATAL 异常

**标准：** 连续 10 次点击不崩溃 = PASS

**用法：**
```bash
./stress_click_and_crash_check.sh [PACKAGE] [CLICK_X] [CLICK_Y] [ITERATIONS]

# 默认 10 次点击
./stress_click_and_crash_check.sh

# 50 次点击
./stress_click_and_crash_check.sh com.lobster.shell 540 1200 50
```

**特性：**
- ✅ 实时 logcat 监控 (`*:E` 级别)
- ✅ FATAL EXCEPTION 自动捕捉
- ✅ 进程存活检测
- ✅ 崩溃截图保存
- ✅ JSON 结果输出

---

### `visual_ui_check.sh` - 视觉验证

**用途：** 当 ADB input 无法触达时，使用截图进行 UI 状态验证

**方法：**
- 截图对比 (PIL/Pillow)
- 像素分析
- 黑屏/白屏检测
- 崩溃 UI 特征识别

**用法：**
```bash
./visual_ui_check.sh [PACKAGE]
```

---

## 📁 输出目录结构

```
/tmp/lobster_pipeline_YYYYMMDD_HHMMSS/
├── PIPELINE_REPORT.md          # 最终报告 (Markdown)
├── pipeline_result.json        # 最终结果 (JSON)
├── crash_monitor.log           # 崩溃日志
└── screenshots/                # 截图目录
    └── final_ui.png

/tmp/lobster_qa_crash_YYYYMMDD_HHMMSS/
├── result.json                 # 崩溃测试结果
├── crash_monitor.log           # 详细崩溃日志
└── screenshots/                # 崩溃截图
    ├── crash_iter_*.png
    └── after_test.png
```

---

## 🔧 前置条件

1. **ADB 环境**
   ```bash
   adb version
   ```

2. **设备连接**
   - Pixel 6 已通过 USB 连接
   - 已启用开发者选项
   - 已启用 USB 调试
   - 已授权此计算机调试

3. **应用准备**
   - `com.lobster.shell` 已安装
   - 应用有可点击的按钮

4. **Python (可选，用于视觉验证)**
   ```bash
   pip install Pillow
   ```

---

## 📊 判定标准

| 测试项 | 通过条件 |
|--------|----------|
| 环境验证 | ADB 连接 + 应用安装 |
| 崩溃检测 | 10 次点击无崩溃 |
| 视觉验证 | 无黑屏/白屏 |

**最终判定：**
- **PASS**: 所有核心测试通过 → 可以发布
- **FAIL**: 任何核心测试失败 → 禁止发布

---

## 🔍 快速调试命令

```bash
# 检查设备
adb devices -l

# 查看应用进程
adb shell pidof com.lobster.shell

# 实时崩溃日志
adb logcat -v time '*:E' | grep -E "FATAL|lobster"

# 手动截图
adb shell screencap -p /sdcard/debug.png && adb pull /sdcard/debug.png

# 强制停止应用
adb shell am force-stop com.lobster.shell

# 清除应用数据
adb shell pm clear com.lobster.shell
```

---

## ⚡ 快速启动

```bash
# 进入目录
cd /root/.openclaw/workspace/lobster-qa

# 执行完整流水线
./auto_pipeline.sh

# 仅崩溃测试
./stress_click_and_crash_check.sh

# 视觉验证
./visual_ui_check.sh
```

---

## 📞 问题排查

### ADB 无法连接
```bash
adb kill-server
adb start-server
adb devices
```

### 应用未安装
```bash
adb install -r /path/to/lobster.apk
```

### 点击坐标不正确
```bash
# 开启指针位置
adb shell settings put system pointer_location 1

# 查看坐标后关闭
adb shell settings put system pointer_location 0
```

### 无法捕捉崩溃日志
```bash
# 使用 root 权限
adb root
adb logcat -v time > /tmp/full_log.txt
```

---

**版本:** 2.0  
**更新时间:** 2026-03-08  
**状态:** 军令级 - 零手动自动化
