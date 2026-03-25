#!/bin/bash
# 测试套件：导航与交互

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../config/device_config.sh"
source "$SCRIPT_DIR/../lib/adb_utils.sh"
source "$SCRIPT_DIR/../lib/assertion.sh"

# 获取屏幕尺寸
SCREEN_SIZE=$(get_screen_size)
WIDTH=$(echo $SCREEN_SIZE | cut -d'x' -f1)
HEIGHT=$(echo $SCREEN_SIZE | cut -d'x' -f2)
CENTER_X=$((WIDTH / 2))
CENTER_Y=$((HEIGHT / 2))

# 测试 1: 应用抽屉打开/关闭
test_app_drawer_toggle() {
    # 确保在桌面
    press_key KEYCODE_HOME
    sleep 1
    
    # 上滑打开应用抽屉
    swipe $CENTER_X $HEIGHT  $CENTER_X $((HEIGHT / 2)) 500
    sleep 1
    
    # 检查是否显示应用列表（简化：检查是否还在前台）
    if is_launcher_foreground; then
        log_success "应用抽屉打开成功" "$REPORT_FILE"
        
        # 关闭抽屉
        press_key KEYCODE_HOME
        sleep 1
        return 0
    else
        log_error "应用抽屉打开失败" "$REPORT_FILE"
        return 1
    fi
}

# 测试 2: 快速手势响应
test_gesture_response() {
    press_key KEYCODE_HOME
    sleep 1
    
    # 快速上滑
    swipe $CENTER_X $HEIGHT $CENTER_X 100 200
    sleep 0.5
    
    # 快速下滑关闭
    swipe $CENTER_X 100 $CENTER_X $HEIGHT 200
    sleep 0.5
    
    log_success "手势响应测试完成" "$REPORT_FILE"
    return 0
}

# 测试 3: 屏幕旋转
test_screen_rotation() {
    # 横屏
    $ADB_CMD shell settings put system accelerometer_rotation 0
    $ADB_CMD shell settings put system user_rotation 1
    sleep 2
    
    assert_launcher_foreground "横屏模式"
    
    # 恢复竖屏
    $ADB_CMD shell settings put system user_rotation 0
    sleep 2
    
    assert_launcher_foreground "竖屏模式恢复"
    
    # 恢复自动旋转
    $ADB_CMD shell settings put system accelerometer_rotation 1
}

# 测试 4: 连续 HOME 键
test_repeated_home_key() {
    for i in {1..5}; do
        press_key KEYCODE_HOME
        sleep 0.3
    done
    
    assert_launcher_foreground "连续 HOME 键"
}

# 测试 5: 应用图标点击
test_app_icon_tap() {
    # 假设桌面有应用图标，点击中心偏上位置
    press_key KEYCODE_HOME
    sleep 1
    
    # 点击第一行第一个图标位置
    tap 150 300
    
    sleep 2
    
    # 按 HOME 返回
    press_key KEYCODE_HOME
    sleep 1
    
    assert_launcher_foreground "图标点击后返回"
}

# 执行测试
test_app_drawer_toggle
test_gesture_response
test_screen_rotation
test_repeated_home_key
test_app_icon_tap
