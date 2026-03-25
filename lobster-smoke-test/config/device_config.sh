#!/bin/bash
# 设备与测试配置

# 目标设备（多设备时可配置序列号）
DEVICE_SERIAL="${DEVICE_SERIAL:-}"

# Launcher 信息 (来源: implementation_v0.1.json)
LAUNCHER_PACKAGE="com.lobster.shell"
LAUNCHER_ACTIVITY="com.lobster.shell.HomeActivity"

# 设备信息（自动获取）
DEVICE_MODEL=$(adb ${DEVICE_SERIAL:+-s $DEVICE_SERIAL} shell getprop ro.product.model | tr -d '\r')
ANDROID_VERSION=$(adb ${DEVICE_SERIAL:+-s $DEVICE_SERIAL} shell getprop ro.build.version.release | tr -d '\r')
SDK_VERSION=$(adb ${DEVICE_SERIAL:+-s $DEVICE_SERIAL} shell getprop ro.build.version.sdk | tr -d '\r')

# 测试配置
TEST_TIMEOUT=30  # 单个测试超时（秒）
RETRY_COUNT=2    # 失败重试次数
