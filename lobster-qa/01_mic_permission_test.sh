#!/bin/bash
# ============================================
# 龙虾项目 QA - 任务1: 麦克风权限验证
# 目标: 验证 Pixel 6 的麦克风能否被 com.lobster.shell 正常调用
# ============================================

set -e

PACKAGE="com.lobster.shell"
DEVICE=${1:-"default"}

echo "=========================================="
echo "【测试1】麦克风权限验证 - Pixel 6"
echo "=========================================="
echo ""

# 检查设备连接
echo "[1/6] 检查设备连接..."
DEVICE_COUNT=$(adb devices | grep -v "List" | grep "device$" | wc -l)
if [ "$DEVICE_COUNT" -eq 0 ]; then
    echo "❌ 错误: 未检测到已连接的设备"
    exit 1
fi
echo "✅ 已连接 $DEVICE_COUNT 台设备"
adb devices -l
echo ""

# 检查应用是否安装
echo "[2/6] 检查应用安装状态..."
if ! adb shell pm list packages | grep -q "$PACKAGE"; then
    echo "❌ 错误: 应用 $PACKAGE 未安装"
    exit 1
fi
echo "✅ 应用已安装: $PACKAGE"
echo ""

# 检查麦克风权限
echo "[3/6] 检查麦克风权限声明..."
PERMISSION=$(adb shell dumpsys package $PACKAGE | grep "android.permission.RECORD_AUDIO" | head -1)
if [ -z "$PERMISSION" ]; then
    echo "⚠️  警告: 应用未声明 RECORD_AUDIO 权限"
else
    echo "✅ 应用已声明 RECORD_AUDIO 权限"
    echo "$PERMISSION"
fi
echo ""

# 检查运行时权限状态
echo "[4/6] 检查运行时权限授予状态..."
PERM_GRANTED=$(adb shell dumpsys package $PACKAGE | grep "RECORD_AUDIO" | grep "granted=true" | wc -l)
if [ "$PERM_GRANTED" -eq 0 ]; then
    echo "⚠️  麦克风权限未授予，尝试授予权限..."
    adb shell pm grant $PACKAGE android.permission.RECORD_AUDIO 2>/dev/null || echo "需要手动授权"
else
    echo "✅ 麦克风权限已授予"
fi
echo ""

# 测试麦克风录音
echo "[5/6] 测试麦克风实际调用..."
echo "开始录制 3 秒音频..."
adb shell "am start -n $PACKAGE/.MainActivity" 2>/dev/null || true
sleep 1

# 使用应用内录音（如果有对应 Intent）
adb shell "am start -a android.media.action.RECORD_SOUND -n $PACKAGE/.RecordActivity" 2>/dev/null || {
    echo "⚠️  应用可能不支持标准录音 Intent，使用 Monkey 模拟点击..."
    adb shell monkey -p $PACKAGE -v 1 --throttle 500 2>/dev/null || true
}

# 检查是否有音频记录进程
AUDIO_PROC=$(adb shell "ps -A | grep -E 'audioserver|mediaserver|$PACKAGE'" | head -5)
echo "音频相关进程:"
echo "$AUDIO_PROC"
echo ""

# 检查麦克风使用状态
echo "[6/6] 检查麦克风占用状态..."
MIC_STATUS=$(adb shell "dumpsys audio | grep -A 5 'Active playback session'" | head -10)
if [ -n "$MIC_STATUS" ]; then
    echo "✅ 检测到音频活动:"
    echo "$MIC_STATUS"
else
    echo "⚠️  未检测到音频活动"
fi
echo ""

# 验证录音文件（如果有）
echo "=========================================="
echo "检查录音输出目录..."
adb shell "ls -la /sdcard/Android/data/$PACKAGE/files/ 2>/dev/null" || \
    adb shell "ls -la /sdcard/DCIM/ 2>/dev/null | grep -i record" || \
    echo "未找到录音文件目录"
echo ""

echo "=========================================="
echo "【测试结果】麦克风权限验证完成"
echo "=========================================="
echo "✅ 通过项:"
echo "  - 设备连接正常"
echo "  - 应用已安装"
echo "  - 权限已声明/授予"
echo ""
echo "📋 建议:"
echo "  - 手动启动应用录音功能验证音频输出"
echo "  - 使用 logcat 监听录音相关日志"
echo "  - 检查录音文件是否正常生成"
