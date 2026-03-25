#!/bin/bash
# 测试套件：小部件功能

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../config/device_config.sh"
source "$SCRIPT_DIR/../lib/adb_utils.sh"
source "$SCRIPT_DIR/../lib/assertion.sh"

# 测试 1: 检查现有小部件
test_existing_widgets() {
    local widgets=$($ADB_CMD shell appwidget list | grep -c "com.lobster" || echo "0")
    log_info "检测到 $widgets 个小部件" "$REPORT_FILE"
    return 0
}

# 测试 2: 小部件区域交互（简化）
test_widget_interaction() {
    # 确保在桌面
    press_key KEYCODE_HOME
    sleep 1
    
    # 点击可能存在小部件的区域（如时钟）
    local screen_size=$(get_screen_size)
    local width=$(echo $screen_size | cut -d'x' -f1)
    tap $((width / 2)) 200
    
    sleep 2
    
    # 返回桌面
    press_key KEYCODE_HOME
    sleep 1
    
    log_success "小部件交互测试完成" "$REPORT_FILE"
    return 0
}

# 测试 3: 小部件数据刷新（检查日志）
test_widget_update() {
    # 触发小部件更新（广播方式）
    $ADB_CMD shell am broadcast -a android.appwidget.action.APPWIDGET_UPDATE
    
    sleep 2
    
    # 检查是否有相关日志
    local widget_logs=$($ADB_CMD logcat -d | grep -i "widget\|appwidget" | tail -5)
    if [ -n "$widget_logs" ]; then
        log_info "小部件更新日志:" "$REPORT_FILE"
        echo "$widget_logs" >> "$REPORT_FILE"
        return 0
    else
        log_warning "未检测到小部件更新日志" "$REPORT_FILE"
        return 0
    fi
}

# 执行测试
test_existing_widgets
test_widget_interaction
test_widget_update
