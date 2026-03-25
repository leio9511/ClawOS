#!/bin/bash
# ADB 工具函数库

ADB_CMD="adb ${DEVICE_SERIAL:+-s $DEVICE_SERIAL}"

# 检查设备连接
check_device_connection() {
    if ! $ADB_CMD get-state &>/dev/null; then
        log_error "设备未连接，请检查 ADB 连接" "$REPORT_FILE"
        exit 1
    fi
    log_success "设备已连接: $DEVICE_MODEL" "$REPORT_FILE"
}

# 检查 Launcher 是否已安装
check_launcher_installed() {
    if $ADB_CMD shell pm list packages | grep -q "$LAUNCHER_PACKAGE"; then
        log_success "Launcher 已安装: $LAUNCHER_PACKAGE" "$REPORT_FILE"
    else
        log_error "Launcher 未安装: $LAUNCHER_PACKAGE" "$REPORT_FILE"
        exit 1
    fi
}

# 启动 Launcher
start_launcher() {
    $ADB_CMD shell am start -n "$LAUNCHER_PACKAGE/$LAUNCHER_ACTIVITY" -W
    sleep 1
}

# 强制停止 Launcher
stop_launcher() {
    $ADB_CMD shell am force-stop "$LAUNCHER_PACKAGE"
    sleep 1
}

# 清除 Launcher 数据
clear_launcher_data() {
    $ADB_CMD shell pm clear "$LAUNCHER_PACKAGE"
    sleep 1
}

# 检查 Launcher 是否在前台运行
is_launcher_foreground() {
    local current=$($ADB_CMD shell dumpsys window windows | grep -E 'mCurrentFocus' | grep -o 'Window{.*}')
    if echo "$current" | grep -q "$LAUNCHER_PACKAGE"; then
        return 0
    else
        return 1
    fi
}

# 等待 Launcher 启动完成
wait_for_launcher() {
    local timeout=${1:-10}
    local count=0
    while [ $count -lt $timeout ]; do
        if is_launcher_foreground; then
            return 0
        fi
        sleep 1
        ((count++))
    done
    return 1
}

# 模拟点击
tap() {
    local x=$1
    local y=$2
    $ADB_CMD shell input tap $x $y
    sleep 0.5
}

# 模拟滑动
swipe() {
    local x1=$1 y1=$2 x2=$3 y2=$4 duration=${5:-300}
    $ADB_CMD shell input swipe $x1 $y1 $x2 $y2 $duration
    sleep 0.5
}

# 模拟按键
press_key() {
    local keycode=$1
    $ADB_CMD shell input keyevent $keycode
    sleep 0.5
}

# 获取屏幕分辨率
get_screen_size() {
    $ADB_CMD shell wm size | grep -oP '\d+x\d+'
}

# 检查进程是否存在
is_process_running() {
    local package=$1
    $ADB_CMD shell pidof "$package" | grep -q '[0-9]'
}

# 获取内存使用
get_memory_usage() {
    local package=$1
    $ADB_CMD shell dumpsys meminfo "$package" | grep "TOTAL" | head -1 | awk '{print $2}'
}

# 截图保存
take_screenshot() {
    local output_path=$1
    $ADB_CMD shell screencap -p /sdcard/screenshot.png
    $ADB_CMD pull /sdcard/screenshot.png "$output_path"
    $ADB_CMD shell rm /sdcard/screenshot.png
}

# 获取日志
get_logcat() {
    local output_path=$1
    $ADB_CMD logcat -d > "$output_path"
}
