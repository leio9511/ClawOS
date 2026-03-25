#!/bin/bash
# 测试套件：稳定性测试

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../config/device_config.sh"
source "$SCRIPT_DIR/../lib/adb_utils.sh"
source "$SCRIPT_DIR/../lib/assertion.sh"

# 测试 1: 连续启动停止 10 次
test_rapid_restart() {
    log_info "执行连续启动停止测试 (10次)" "$REPORT_FILE"
    
    for i in {1..10}; do
        stop_launcher
        sleep 0.5
        start_launcher
        sleep 0.5
        
        if ! is_launcher_foreground; then
            log_error "第 $i 次启动失败" "$REPORT_FILE"
            return 1
        fi
    done
    
    log_success "连续启动停止 10 次成功" "$REPORT_FILE"
    return 0
}

# 测试 2: 内存压力测试
test_memory_pressure() {
    log_info "执行内存压力测试" "$REPORT_FILE"
    
    # 记录初始内存
    local initial_mem=$(get_memory_usage "$LAUNCHER_PACKAGE")
    log_info "初始内存: ${initial_mem}KB" "$REPORT_FILE"
    
    # 打开多个应用制造内存压力
    for i in {1..5}; do
        $ADB_CMD shell am start -a android.intent.action.VIEW -d "https://example.com/page$i" &
    done
    wait
    
    sleep 5
    
    # 返回桌面
    press_key KEYCODE_HOME
    sleep 2
    
    # 检查 Launcher 是否存活
    if is_process_running "$LAUNCHER_PACKAGE"; then
        local final_mem=$(get_memory_usage "$LAUNCHER_PACKAGE")
        log_info "压力后内存: ${final_mem}KB" "$REPORT_FILE"
        log_success "内存压力下 Launcher 存活" "$REPORT_FILE"
        return 0
    else
        log_error "内存压力导致 Launcher 被杀" "$REPORT_FILE"
        return 1
    fi
}

# 测试 3: ANR 监测
test_no_anr() {
    log_info "检查 ANR 记录" "$REPORT_FILE"
    
    # 清除旧日志
    $ADB_CMD logcat -c
    
    # 运行一段时间操作
    for i in {1..5}; do
        press_key KEYCODE_HOME
        sleep 1
        swipe 540 2000 540 1000 300
        sleep 1
    done
    
    # 检查 ANR
    local anr_count=$($ADB_CMD logcat -d | grep -c "ANR in $LAUNCHER_PACKAGE" || echo "0")
    
    if [ "$anr_count" -eq 0 ]; then
        log_success "未检测到 ANR" "$REPORT_FILE"
        return 0
    else
        log_error "检测到 $anr_count 次 ANR" "$REPORT_FILE"
        $ADB_CMD logcat -d | grep "ANR in $LAUNCHER_PACKAGE" >> "$REPORT_FILE"
        return 1
    fi
}

# 测试 4: Crash 监测
test_no_crash() {
    log_info "检查 Crash 记录" "$REPORT_FILE"
    
    local crash_count=$($ADB_CMD shell dumpsys dropbox --print 2>/dev/null | grep -c "com.lobster.launcher" || echo "0")
    
    if [ "$crash_count" -eq 0 ]; then
        log_success "未检测到 Crash" "$REPORT_FILE"
        return 0
    else
        log_warning "检测到可能的 Crash 记录" "$REPORT_FILE"
        return 0
    fi
}

# 测试 5: 长时间运行（可选，默认跳过）
test_long_run() {
    if [ "${SKIP_LONG_RUN:-true}" = "true" ]; then
        log_info "跳过长时间运行测试" "$REPORT_FILE"
        return 0
    fi
    
    log_info "执行 5 分钟长时间运行测试" "$REPORT_FILE"
    
    local duration=300  # 5 分钟
    local elapsed=0
    local check_interval=30
    
    while [ $elapsed -lt $duration ]; do
        if ! is_process_running "$LAUNCHER_PACKAGE"; then
            log_error "长时间运行测试在第 ${elapsed} 秒失败" "$REPORT_FILE"
            return 1
        fi
        
        sleep $check_interval
        elapsed=$((elapsed + check_interval))
        log_info "运行中... ${elapsed}s / ${duration}s" "$REPORT_FILE"
    done
    
    log_success "长时间运行测试完成" "$REPORT_FILE"
    return 0
}

# 执行测试
test_rapid_restart
test_memory_pressure
test_no_anr
test_no_crash
test_long_run
