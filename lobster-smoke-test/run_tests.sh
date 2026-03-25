#!/bin/bash
# 龙虾项目 - 自动化冒烟测试主入口
# 用途：Pixel 6 (Android 14) 自定义 Launcher 冒烟测试
# 作者：QA Team
# 日期：2026-03-08

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/config/device_config.sh"
source "$SCRIPT_DIR/lib/adb_utils.sh"
source "$SCRIPT_DIR/lib/assertion.sh"
source "$SCRIPT_DIR/lib/reporter.sh"

# 初始化报告
TIMESTAMP=$(date +%Y%m%d_%H%M%S)
REPORT_FILE="$SCRIPT_DIR/reports/smoke_test_$TIMESTAMP.log"
mkdir -p "$SCRIPT_DIR/reports"
init_report "$REPORT_FILE"

log_info "========================================" "$REPORT_FILE"
log_info "龙虾项目 Launcher 冒烟测试" "$REPORT_FILE"
log_info "设备: $DEVICE_MODEL | Android: $ANDROID_VERSION" "$REPORT_FILE"
log_info "时间: $(date '+%Y-%m-%d %H:%M:%S')" "$REPORT_FILE"
log_info "========================================" "$REPORT_FILE"

# 前置检查
log_section "前置检查" "$REPORT_FILE"
check_device_connection
check_launcher_installed

# 执行测试套件
TESTS_PASSED=0
TESTS_FAILED=0

run_test_suite() {
    local suite_name="$1"
    local suite_script="$2"
    
    log_section "测试套件: $suite_name" "$REPORT_FILE"
    if bash "$suite_script" >> "$REPORT_FILE" 2>&1; then
        log_success "[$suite_name] 全部通过" "$REPORT_FILE"
        ((TESTS_PASSED++))
    else
        log_error "[$suite_name] 存在失败" "$REPORT_FILE"
        ((TESTS_FAILED++))
    fi
}

# 执行各测试模块
run_test_suite "安装与启动" "$SCRIPT_DIR/tests/test_install.sh"
run_test_suite "导航与交互" "$SCRIPT_DIR/tests/test_navigation.sh"
run_test_suite "小部件功能" "$SCRIPT_DIR/tests/test_widgets.sh"
run_test_suite "稳定性测试" "$SCRIPT_DIR/tests/test_stability.sh"

# 汇总
log_section "测试汇总" "$REPORT_FILE"
log_info "通过: $TESTS_PASSED | 失败: $TESTS_FAILED" "$REPORT_FILE"
log_info "详细报告: $REPORT_FILE" "$REPORT_FILE"

if [ $TESTS_FAILED -eq 0 ]; then
    log_success "冒烟测试全部通过 ✓" "$REPORT_FILE"
    exit 0
else
    log_error "冒烟测试存在失败项 ✗" "$REPORT_FILE"
    exit 1
fi
