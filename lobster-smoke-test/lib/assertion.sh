#!/bin/bash
# 断言函数库

# 断言：期望真
assert_true() {
    local condition=$1
    local message=$2
    
    if [ "$condition" = true ] || [ "$condition" -eq 0 ]; then
        log_success "✓ $message" "$REPORT_FILE"
        return 0
    else
        log_error "✗ $message" "$REPORT_FILE"
        return 1
    fi
}

# 断言：期望假
assert_false() {
    local condition=$1
    local message=$2
    
    if [ "$condition" != true ] && [ "$condition" -ne 0 ]; then
        log_success "✓ $message (预期失败)" "$REPORT_FILE"
        return 0
    else
        log_error "✗ $message (应失败但成功)" "$REPORT_FILE"
        return 1
    fi
}

# 断言：期望相等
assert_equals() {
    local expected=$1
    local actual=$2
    local message=$3
    
    if [ "$expected" = "$actual" ]; then
        log_success "✓ $message (期望: '$expected', 实际: '$actual')" "$REPORT_FILE"
        return 0
    else
        log_error "✗ $message (期望: '$expected', 实际: '$actual')" "$REPORT_FILE"
        return 1
    fi
}

# 断言：包含字符串
assert_contains() {
    local haystack=$1
    local needle=$2
    local message=$3
    
    if echo "$haystack" | grep -q "$needle"; then
        log_success "✓ $message (包含: '$needle')" "$REPORT_FILE"
        return 0
    else
        log_error "✗ $message (未找到: '$needle')" "$REPORT_FILE"
        return 1
    fi
}

# 断言：进程运行中
assert_process_running() {
    local package=$1
    local message=$2
    
    if is_process_running "$package"; then
        log_success "✓ $message (进程运行中)" "$REPORT_FILE"
        return 0
    else
        log_error "✗ $message (进程未运行)" "$REPORT_FILE"
        return 1
    fi
}

# 断言：Launcher 在前台
assert_launcher_foreground() {
    local message=$1
    
    if is_launcher_foreground; then
        log_success "✓ $message (Launcher 在前台)" "$REPORT_FILE"
        return 0
    else
        log_error "✗ $message (Launcher 不在前台)" "$REPORT_FILE"
        return 1
    fi
}

# 测试用例包装器
run_test_case() {
    local test_name=$1
    local test_func=$2
    
    log_info "  执行: $test_name" "$REPORT_FILE"
    if $test_func; then
        log_success "  [PASS] $test_name" "$REPORT_FILE"
        return 0
    else
        log_error "  [FAIL] $test_name" "$REPORT_FILE"
        return 1
    fi
}
