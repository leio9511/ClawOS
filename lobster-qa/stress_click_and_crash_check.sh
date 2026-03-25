#!/bin/bash
#
# ═══════════════════════════════════════════════════════════════
# 龙虾项目 v0.2 - 崩溃验证自动化测试
# ═══════════════════════════════════════════════════════════════
# 用途: 零手动自动化崩溃检测
# 标准: 连续 10 次点击不崩溃 = PASS
# 输出: 自动化测试报告 (JSON + 日志)
# ═══════════════════════════════════════════════════════════════
#
# Usage:
#   ./stress_click_and_crash_check.sh [PACKAGE] [CLICK_X] [CLICK_Y] [ITERATIONS]
#   ./stress_click_and_crash_check.sh com.lobster.shell 540 1200 10
#
# ═══════════════════════════════════════════════════════════════

set -o pipefail

# ───────────────────────────────────────────────────────────────
# 配置
# ───────────────────────────────────────────────────────────────
PACKAGE="${1:-com.lobster.shell}"
CLICK_X="${2:-540}"
CLICK_Y="${3:-1200}"
ITERATIONS="${4:-10}"
TIMEOUT_PER_CLICK=3
TIMEOUT_TOTAL=$((ITERATIONS * TIMEOUT_PER_CLICK + 30))

TIMESTAMP=$(date +%Y%m%d_%H%M%S)
REPORT_DIR="/tmp/lobster_qa_crash_${TIMESTAMP}"
LOG_FILE="${REPORT_DIR}/crash_monitor.log"
RESULT_FILE="${REPORT_DIR}/result.json"
SCREENSHOT_DIR="${REPORT_DIR}/screenshots"

# ───────────────────────────────────────────────────────────────
# 颜色输出
# ───────────────────────────────────────────────────────────────
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

log_info()  { echo -e "${BLUE}[INFO]${NC} $1"; }
log_pass()  { echo -e "${GREEN}[PASS]${NC} $1"; }
log_fail()  { echo -e "${RED}[FAIL]${NC} $1"; }
log_warn()  { echo -e "${YELLOW}[WARN]${NC} $1"; }

# ───────────────────────────────────────────────────────────────
# 初始化
# ───────────────────────────────────────────────────────────────
init() {
    mkdir -p "$REPORT_DIR" "$SCREENSHOT_DIR"
    echo "═══════════════════════════════════════════════════════════════"
    echo "🦞 龙虾项目 v0.2 - 崩溃验证自动化测试"
    echo "═══════════════════════════════════════════════════════════════"
    echo ""
    echo "配置:"
    echo "  包名: $PACKAGE"
    echo "  点击坐标: ($CLICK_X, $CLICK_Y)"
    echo "  测试次数: $ITERATIONS"
    echo "  报告目录: $REPORT_DIR"
    echo ""
}

# ───────────────────────────────────────────────────────────────
# 前置检查
# ───────────────────────────────────────────────────────────────
preflight_check() {
    log_info "执行前置检查..."
    
    # 检查 ADB
    if ! command -v adb &> /dev/null; then
        log_fail "ADB 未安装"
        exit 1
    fi
    
    # 检查设备连接
    DEVICE_COUNT=$(adb devices 2>/dev/null | grep -v "List" | grep "device$" | wc -l)
    if [ "$DEVICE_COUNT" -eq 0 ]; then
        log_fail "未检测到已连接的 Android 设备"
        log_warn "请确保:"
        log_warn "  1. 设备已通过 USB 连接"
        log_warn "  2. 已启用 USB 调试"
        log_warn "  3. 已授权此计算机进行调试"
        echo ""
        echo "当前 ADB 设备列表:"
        adb devices
        exit 1
    fi
    
    DEVICE_ID=$(adb devices | grep "device$" | head -1 | awk '{print $1}')
    log_pass "已连接设备: $DEVICE_ID"
    
    # 检查应用安装
    if ! adb shell pm list packages | grep -q "$PACKAGE"; then
        log_fail "应用未安装: $PACKAGE"
        exit 1
    fi
    log_pass "应用已安装: $PACKAGE"
    
    # 获取应用版本
    VERSION=$(adb shell dumpsys package "$PACKAGE" 2>/dev/null | grep "versionName" | head -1 | sed 's/.*versionName=//')
    log_info "应用版本: ${VERSION:-unknown}"
    
    echo ""
}

# ───────────────────────────────────────────────────────────────
# 启动崩溃监控器
# ───────────────────────────────────────────────────────────────
start_crash_monitor() {
    log_info "启动崩溃监控器..."
    
    # 清除旧日志
    adb logcat -c 2>/dev/null
    
    # 启动后台监控进程
    # 捕获: FATAL EXCEPTION, AndroidRuntime, crash, died, ANR
    (
        adb logcat -v time '*:E' 2>&1 | \
        grep --line-buffered -E "FATAL|AndroidRuntime|crashed|died|ANR in|$PACKAGE" \
        >> "$LOG_FILE" 2>&1
    ) &
    MONITOR_PID=$!
    
    # 验证监控器启动
    sleep 1
    if ! kill -0 $MONITOR_PID 2>/dev/null; then
        log_fail "崩溃监控器启动失败"
        exit 1
    fi
    
    log_pass "崩溃监控器已启动 (PID: $MONITOR_PID)"
    echo $MONITOR_PID > "${REPORT_DIR}/.monitor_pid"
}

# ───────────────────────────────────────────────────────────────
# 停止崩溃监控器
# ───────────────────────────────────────────────────────────────
stop_crash_monitor() {
    if [ -f "${REPORT_DIR}/.monitor_pid" ]; then
        MONITOR_PID=$(cat "${REPORT_DIR}/.monitor_pid")
        kill $MONITOR_PID 2>/dev/null || true
        wait $MONITOR_PID 2>/dev/null || true
        rm -f "${REPORT_DIR}/.monitor_pid"
    fi
}

# ───────────────────────────────────────────────────────────────
# 截图分析 (UI 状态确认)
# ───────────────────────────────────────────────────────────────
capture_screenshot() {
    local name=$1
    local path="${SCREENSHOT_DIR}/${name}.png"
    adb shell screencap -p /sdcard/qa_screenshot.png 2>/dev/null
    adb pull /sdcard/qa_screenshot.png "$path" 2>/dev/null
    adb shell rm /sdcard/qa_screenshot.png 2>/dev/null
    
    if [ -f "$path" ]; then
        # 检查文件大小 (非空截图)
        local size=$(stat -c%s "$path" 2>/dev/null || stat -f%z "$path" 2>/dev/null)
        if [ "$size" -gt 1000 ]; then
            echo "$path"
            return 0
        fi
    fi
    return 1
}

# ───────────────────────────────────────────────────────────────
# 检查崩溃
# ───────────────────────────────────────────────────────────────
check_crash() {
    if [ -f "$LOG_FILE" ]; then
        local crash_count=$(grep -c "FATAL EXCEPTION\|AndroidRuntime.*Error\|Process: $PACKAGE.*died" "$LOG_FILE" 2>/dev/null || echo "0")
        echo "$crash_count"
    else
        echo "0"
    fi
}

# ───────────────────────────────────────────────────────────────
# 执行点击测试
# ───────────────────────────────────────────────────────────────
run_click_test() {
    log_info "开始点击测试..."
    echo ""
    
    local success_count=0
    local crash_detected=0
    
    for i in $(seq 1 $ITERATIONS); do
        echo -n "  [$i/$ITERATIONS] 点击 ($CLICK_X, $CLICK_Y)... "
        
        # 执行点击
        adb shell input tap "$CLICK_X" "$CLICK_Y" 2>/dev/null
        
        # 等待响应
        sleep 1
        
        # 检查崩溃
        local crash_count=$(check_crash)
        
        if [ "$crash_count" -gt 0 ]; then
            echo -e "${RED}CRASH${NC}"
            log_fail "检测到崩溃!"
            crash_detected=1
            capture_screenshot "crash_iter_${i}"
            break
        fi
        
        # 检查应用是否仍在运行
        local app_running=$(adb shell pidof $PACKAGE 2>/dev/null)
        if [ -z "$app_running" ]; then
            echo -e "${RED}DIED${NC}"
            log_fail "应用进程已终止!"
            crash_detected=1
            capture_screenshot "died_iter_${i}"
            break
        fi
        
        echo -e "${GREEN}OK${NC}"
        ((success_count++))
        
        # 间隔
        sleep 1
    done
    
    echo ""
    
    # 保存结果
    cat > "$RESULT_FILE" << EOF
{
    "timestamp": "$(date -Iseconds)",
    "package": "$PACKAGE",
    "click_x": $CLICK_X,
    "click_y": $CLICK_Y,
    "iterations": $ITERATIONS,
    "success_count": $success_count,
    "crash_detected": $crash_detected,
    "result": "$([ $crash_detected -eq 0 ] && echo 'PASS' || echo 'FAIL')"
}
EOF
    
    if [ "$crash_detected" -eq 0 ] && [ "$success_count" -ge $ITERATIONS ]; then
        return 0
    else
        return 1
    fi
}

# ───────────────────────────────────────────────────────────────
# 输出崩溃详情
# ───────────────────────────────────────────────────────────────
print_crash_details() {
    if [ -f "$LOG_FILE" ] && [ -s "$LOG_FILE" ]; then
        echo ""
        echo "═══════════════════════════════════════════════════════════════"
        echo "崩溃详情:"
        echo "═══════════════════════════════════════════════════════════════"
        head -100 "$LOG_FILE"
        echo ""
        echo "完整日志: $LOG_FILE"
    fi
}

# ───────────────────────────────────────────────────────────────
# 生成报告
# ───────────────────────────────────────────────────────────────
generate_report() {
    local test_result=$1
    
    echo ""
    echo "═══════════════════════════════════════════════════════════════"
    echo "📊 自动化测试报告"
    echo "═══════════════════════════════════════════════════════════════"
    echo ""
    echo "测试配置:"
    echo "  包名: $PACKAGE"
    echo "  点击坐标: ($CLICK_X, $CLICK_Y)"
    echo "  测试次数: $ITERATIONS"
    echo ""
    
    if [ -f "$RESULT_FILE" ]; then
        echo "测试结果:"
        cat "$RESULT_FILE" | python3 -m json.tool 2>/dev/null || cat "$RESULT_FILE"
    fi
    
    echo ""
    echo "文件输出:"
    echo "  结果文件: $RESULT_FILE"
    echo "  崩溃日志: $LOG_FILE"
    echo "  截图目录: $SCREENSHOT_DIR"
    echo ""
    
    if [ "$test_result" -eq 0 ]; then
        echo -e "${GREEN}═══════════════════════════════════════════════════════════════${NC}"
        echo -e "${GREEN}  ✅ PASS - 连续 $ITERATIONS 次点击无崩溃${NC}"
        echo -e "${GREEN}═══════════════════════════════════════════════════════════════${NC}"
    else
        echo -e "${RED}═══════════════════════════════════════════════════════════════${NC}"
        echo -e "${RED}  ❌ FAIL - 检测到崩溃${NC}"
        echo -e "${RED}═══════════════════════════════════════════════════════════════${NC}"
        print_crash_details
    fi
}

# ───────────────────────────────────────────────────────────────
# 清理
# ───────────────────────────────────────────────────────────────
cleanup() {
    stop_crash_monitor
}

trap cleanup EXIT

# ───────────────────────────────────────────────────────────────
# 主流程
# ───────────────────────────────────────────────────────────────
main() {
    init
    preflight_check
    start_crash_monitor
    
    # 启动应用
    log_info "启动应用..."
    adb shell am start -n "$PACKAGE/.MainActivity" 2>/dev/null || \
    adb shell monkey -p "$PACKAGE" -c android.intent.category.LAUNCHER 1 2>/dev/null
    sleep 2
    
    # 前置截图
    capture_screenshot "before_test"
    
    # 执行测试
    run_click_test
    test_result=$?
    
    # 后置截图
    capture_screenshot "after_test"
    
    # 停止监控
    stop_crash_monitor
    
    # 生成报告
    generate_report $test_result
    
    exit $test_result
}

main "$@"
