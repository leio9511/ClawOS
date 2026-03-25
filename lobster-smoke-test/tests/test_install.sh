#!/bin/bash
# 测试套件：安装与启动

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../config/device_config.sh"
source "$SCRIPT_DIR/../lib/adb_utils.sh"
source "$SCRIPT_DIR/../lib/assertion.sh"

# 测试 1: Launcher 正常启动
test_launcher_startup() {
    stop_launcher
    start_launcher
    assert_launcher_foreground "Launcher 启动"
}

# 测试 2: Launcher 进程存活
test_launcher_process_alive() {
    assert_process_running "$LAUNCHER_PACKAGE" "Launcher 进程"
}

# 测试 3: 按 HOME 键返回 Launcher
test_home_key_navigation() {
    # 先打开一个应用
    $ADB_CMD shell am start -a android.intent.action.VIEW -d https://example.com
    sleep 2
    
    # 按 HOME 键
    press_key KEYCODE_HOME
    
    if wait_for_launcher 5; then
        assert_launcher_foreground "HOME 键返回桌面"
    else
        log_error "HOME 键未能返回 Launcher" "$REPORT_FILE"
        return 1
    fi
}

# 测试 4: 强制停止后重启
test_force_stop_recovery() {
    stop_launcher
    sleep 2
    start_launcher
    assert_launcher_foreground "强制停止后重启"
}

# 测试 5: 内存使用检查
test_memory_usage() {
    local mem=$(get_memory_usage "$LAUNCHER_PACKAGE")
    log_info "Launcher 内存使用: ${mem}KB" "$REPORT_FILE"
    
    # 假设内存不应超过 500MB (500000KB)
    if [ "$mem" -lt 500000 ]; then
        log_success "内存使用正常 (<500MB)" "$REPORT_FILE"
        return 0
    else
        log_warning "内存使用较高: ${mem}KB" "$REPORT_FILE"
        return 0  # 警告但不失败
    fi
}

# 执行测试
test_launcher_startup
test_launcher_process_alive
test_home_key_navigation
test_force_stop_recovery
test_memory_usage
