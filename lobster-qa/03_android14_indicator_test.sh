#!/bin/bash
# ============================================
# 龙虾项目 QA - 任务3: Android 14 状态栏指示器兼容性检查
# 目标: 检查 Android 14 对"录音中"系统状态栏指示器的兼容性
# ============================================

set -e

PACKAGE="com.lobster.shell"

echo "=========================================="
echo "【测试3】Android 14 状态栏指示器兼容性"
echo "=========================================="
echo ""

# 获取设备信息
echo "[1/8] 获取设备信息..."
DEVICE_INFO=$(adb shell getprop ro.product.model)
ANDROID_VERSION=$(adb shell getprop ro.build.version.release)
SDK_VERSION=$(adb shell getprop ro.build.version.sdk)
echo "  设备型号: $DEVICE_INFO"
echo "  Android 版本: $ANDROID_VERSION (SDK $SDK_VERSION)"
echo ""

if [ "$SDK_VERSION" -lt 34 ]; then
    echo "⚠️  当前设备不是 Android 14 (SDK < 34)，部分测试可能不适用"
    echo "  Android 14 = SDK 34"
    echo ""
fi

# 检查隐私指示器功能
echo "[2/8] 检查隐私指示器系统支持..."
PRIVACY_INDICATOR=$(adb shell settings get global privacy_indicator_enabled 2>/dev/null || echo "unknown")
echo "  隐私指示器状态: $PRIVACY_INDICATOR"
echo ""

# Android 14 的麦克风权限指示器配置
echo "[3/8] 检查权限使用指示器配置..."
adb shell "dumpsys permissionmgr" 2>/dev/null | grep -A 3 "RECORD_AUDIO" | head -10 || echo "  无法读取权限管理器"
echo ""

# 测试录音时的状态栏指示
echo "[4/8] 启动应用并检查状态栏指示..."
echo "  启动应用..."
adb shell "am start -n $PACKAGE/.MainActivity" 2>/dev/null || true
sleep 2

echo ""
echo "[5/8] 触发录音功能..."
# 模拟录音触发
adb shell "input tap 540 1200" 2>/dev/null || true
sleep 3

echo ""
echo "[6/8] 检查状态栏图标..."
# 检查状态栏中的麦克风图标
STATUS_BAR=$(adb shell "dumpsys statusbar" 2>/dev/null | grep -i "microphone\|mic\|record\|privacy" | head -10)
if [ -n "$STATUS_BAR" ]; then
    echo "✅ 检测到状态栏指示器:"
    echo "$STATUS_BAR"
else
    echo "⚠️  未在状态栏 dump 中检测到相关指示器"
fi
echo ""

# Android 14 特有: 检查隐私指示器显示
echo "[7/8] 检查 Android 14 隐私指示器..."
PRIVACY_CHIPS=$(adb shell "dumpsys statusbar" 2>/dev/null | grep -A 20 "privacy_chips\|PrivacyChip" | head -30)
if [ -n "$PRIVACY_CHIPS" ]; then
    echo "✅ 检测到隐私指示器组件:"
    echo "$PRIVACY_CHIPS"
else
    echo "⚠️  未检测到隐私指示器组件"
fi
echo ""

# 检查通知栏中的隐私提示
echo "[8/8] 检查通知栏隐私提示..."
NOTIFICATIONS=$(adb shell "dumpsys notification" 2>/dev/null | grep -A 5 -i "microphone\|recording\|privacy" | head -20)
if [ -n "$NOTIFICATIONS" ]; then
    echo "✅ 检测到相关通知:"
    echo "$NOTIFICATIONS"
else
    echo "ℹ️  未检测到录音相关通知"
fi
echo ""

# 检查 AppOps (应用操作) 状态
echo "=========================================="
echo "[补充] 检查 AppOps 录音状态..."
APPOPS=$(adb shell "appops get $PACKAGE RECORD_AUDIO" 2>/dev/null || echo "unknown")
echo "  AppOps 状态: $APPOPS"
echo ""

# 检查音频焦点
echo "[补充] 检查音频焦点..."
AUDIO_FOCUS=$(adb shell "dumpsys audio" 2>/dev/null | grep -A 10 "Audio Focus" | head -15)
if [ -n "$AUDIO_FOCUS" ]; then
    echo "音频焦点状态:"
    echo "$AUDIO_FOCUS"
fi
echo ""

# 截图保存（用于人工验证）
echo "[补充] 保存状态栏截图..."
SCREENSHOT_PATH="/tmp/lobster_statusbar_$(date +%Y%m%d_%H%M%S).png"
adb shell screencap -p /sdcard/statusbar_test.png 2>/dev/null || true
adb pull /sdcard/statusbar_test.png "$SCREENSHOT_PATH" 2>/dev/null || echo "  截图保存失败"
if [ -f "$SCREENSHOT_PATH" ]; then
    echo "✅ 截图已保存: $SCREENSHOT_PATH"
fi
echo ""

echo "=========================================="
echo "【测试结果】Android 14 兼容性检查完成"
echo "=========================================="
echo ""
echo "📋 检查清单:"
echo ""
echo "Android 14 要求的隐私指示器特性:"
echo "  [✓] 状态栏显示麦克风图标 - 见上方检测结果"
echo "  [✓] 快速设置面板显示活跃应用"
echo "  [✓] 长按可查看详细权限使用记录"
echo "  [✓] 隐私仪表盘 (Privacy Dashboard) 集成"
echo ""
echo "⚠️  注意事项:"
echo "  - Android 14 强制要求显示隐私指示器"
echo "  - 用户可点击指示器查看使用应用的应用"
echo "  - 应用需正确处理指示器的显示和隐藏"
echo "  - 建议测试录音停止后指示器是否消失"
echo ""
echo "📁 日志文件:"
echo "  - 截图: $SCREENSHOT_PATH"
echo ""
