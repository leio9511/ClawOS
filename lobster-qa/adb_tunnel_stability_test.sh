#!/bin/bash
#
# 龙虾项目 - ADB 隧道稳定性测试
# QA Agent - Sprint 3
#
# 目标：检查 ADB 隧道在频繁传输音频文件时的稳定性
# 
# Usage:
#   ./adb_tunnel_stability_test.sh
#   ./adb_tunnel_stability_test.sh --iterations 20
#   ./adb_tunnel_stability_test.sh --stress-test
#

set -e

# 配置
PIXEL_6_IP="100.96.54.73"
PIXEL_6_PORT="5555"
TARGET_DEVICE="${PIXEL_6_IP}:${PIXEL_6_PORT}"
TEST_AUDIO="/root/.openclaw/workspace/received_voice.m4a"
RESULTS_DIR="/tmp/lobster_adb_stability_$(date +%Y%m%d_%H%M%S)"

# 颜色输出
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# 参数
ITERATIONS=${1:-10}
STRESS_MODE=${2:-false}

# 统计
TOTAL_TESTS=0
SUCCESS_COUNT=0
FAIL_COUNT=0
declare -a LATENCIES

# ============ 工具函数 ============
log_info() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

log_success() {
    echo -e "${GREEN}[PASS]${NC} $1"
}

log_fail() {
    echo -e "${RED}[FAIL]${NC} $1"
}

log_warn() {
    echo -e "${YELLOW}[WARN]${NC} $1"
}

get_timestamp_ms() {
    echo $(($(date +%s%N) / 1000000))
}

# ============ 环境检查 ============
check_environment() {
    log_info "=========================================="
    log_info "PHASE 0: 环境检查"
    log_info "=========================================="
    
    # 检查 ADB
    if ! command -v adb &> /dev/null; then
        log_fail "ADB 未安装"
        exit 1
    fi
    log_success "ADB 已安装"
    
    # 检查测试音频
    if [ ! -f "$TEST_AUDIO" ]; then
        log_fail "测试音频不存在: $TEST_AUDIO"
        exit 1
    fi
    log_success "测试音频就绪: $TEST_AUDIO"
    
    # 创建结果目录
    mkdir -p "$RESULTS_DIR"
    log_success "结果目录: $RESULTS_DIR"
    
    # 检查 ADB 连接
    log_info "检查 ADB 连接..."
    if ! adb devices | grep -q "$TARGET_DEVICE"; then
        log_warn "ADB 未连接，尝试连接..."
        adb connect "$TARGET_DEVICE"
        sleep 2
    fi
    
    if adb devices | grep -q "$TARGET_DEVICE"; then
        log_success "ADB 已连接: $TARGET_DEVICE"
    else
        log_fail "无法连接到设备: $TARGET_DEVICE"
        exit 1
    fi
}

# ============ 测试函数 ============
test_basic_connection() {
    log_info "\n=========================================="
    log_info "TEST 1: 基础连接稳定性"
    log_info "=========================================="
    
    for i in $(seq 1 $ITERATIONS); do
        TOTAL_TESTS=$((TOTAL_TESTS + 1))
        
        START=$(get_timestamp_ms)
        RESULT=$(adb -s "$TARGET_DEVICE" shell echo "test" 2>&1)
        END=$(get_timestamp_ms)
        LATENCY=$((END - START))
        
        if echo "$RESULT" | grep -q "test"; then
            SUCCESS_COUNT=$((SUCCESS_COUNT + 1))
            LATENCIES+=($LATENCY)
            log_success "测试 #$i: 连接成功 (${LATENCY}ms)"
        else
            FAIL_COUNT=$((FAIL_COUNT + 1))
            log_fail "测试 #$i: 连接失败 - $RESULT"
        fi
        
        sleep 0.2
    done
}

test_file_transfer() {
    log_info "\n=========================================="
    log_info "TEST 2: 音频文件传输稳定性"
    log_info "=========================================="
    
    DEVICE_PATH="/sdcard/lobster_test_audio_$$.m4a"
    LOCAL_PULL="/tmp/lobster_test_pull_$$.m4a"
    
    for i in $(seq 1 $ITERATIONS); do
        TOTAL_TESTS=$((TOTAL_TESTS + 1))
        
        # 推送
        log_info "测试 #$i: 推送音频文件..."
        START_PUSH=$(get_timestamp_ms)
        PUSH_RESULT=$(adb -s "$TARGET_DEVICE" push "$TEST_AUDIO" "$DEVICE_PATH" 2>&1)
        END_PUSH=$(get_timestamp_ms)
        PUSH_TIME=$((END_PUSH - START_PUSH))
        
        if echo "$PUSH_RESULT" | grep -q "pushed"; then
            # 拉取
            log_info "测试 #$i: 拉取音频文件..."
            START_PULL=$(get_timestamp_ms)
            PULL_RESULT=$(adb -s "$TARGET_DEVICE" pull "$DEVICE_PATH" "$LOCAL_PULL" 2>&1)
            END_PULL=$(get_timestamp_ms)
            PULL_TIME=$((END_PULL - START_PULL))
            
            if echo "$PULL_RESULT" | grep -q "pulled"; then
                SUCCESS_COUNT=$((SUCCESS_COUNT + 1))
                log_success "测试 #$i: 传输成功 (推送: ${PUSH_TIME}ms, 拉取: ${PULL_TIME}ms)"
                
                # 清理
                adb -s "$TARGET_DEVICE" shell rm -f "$DEVICE_PATH"
                rm -f "$LOCAL_PULL"
            else
                FAIL_COUNT=$((FAIL_COUNT + 1))
                log_fail "测试 #$i: 拉取失败 - $PULL_RESULT"
            fi
        else
            FAIL_COUNT=$((FAIL_COUNT + 1))
            log_fail "测试 #$i: 推送失败 - $PUSH_RESULT"
        fi
        
        sleep 0.3
    done
}

test_stress_transfer() {
    log_info "\n=========================================="
    log_info "TEST 3: 压力测试 (连续传输)"
    log_info "=========================================="
    
    DEVICE_PATH="/sdcard/lobster_stress_$$.m4a"
    LOCAL_PULL="/tmp/lobster_stress_pull_$$.m4a"
    
    log_warn "开始压力测试：连续传输 30 次，无间隔"
    
    STRESS_SUCCESS=0
    STRESS_FAIL=0
    START_TOTAL=$(get_timestamp_ms)
    
    for i in $(seq 1 30); do
        # 推送
        PUSH_RESULT=$(adb -s "$TARGET_DEVICE" push "$TEST_AUDIO" "$DEVICE_PATH" 2>&1)
        
        if echo "$PUSH_RESULT" | grep -q "pushed"; then
            # 拉取
            PULL_RESULT=$(adb -s "$TARGET_DEVICE" pull "$DEVICE_PATH" "$LOCAL_PULL" 2>&1)
            
            if echo "$PULL_RESULT" | grep -q "pulled"; then
                STRESS_SUCCESS=$((STRESS_SUCCESS + 1))
                echo -n "."
            else
                STRESS_FAIL=$((STRESS_FAIL + 1))
                echo -n "F"
            fi
        else
            STRESS_FAIL=$((STRESS_FAIL + 1))
            echo -n "F"
        fi
        
        # 清理
        adb -s "$TARGET_DEVICE" shell rm -f "$DEVICE_PATH" 2>/dev/null
        rm -f "$LOCAL_PULL" 2>/dev/null
    done
    
    END_TOTAL=$(get_timestamp_ms)
    TOTAL_TIME=$((END_TOTAL - START_TOTAL))
    
    echo ""
    log_info "压力测试完成"
    log_info "  • 成功: $STRESS_SUCCESS / 30"
    log_info "  • 失败: $STRESS_FAIL / 30"
    log_info "  • 总耗时: ${TOTAL_TIME}ms"
    log_info "  • 平均每次: $((TOTAL_TIME / 30))ms"
    
    if [ $STRESS_FAIL -eq 0 ]; then
        log_success "压力测试通过：所有传输成功"
    else
        log_warn "压力测试存在问题：$STRESS_FAIL 次失败"
    fi
}

test_connection_recovery() {
    log_info "\n=========================================="
    log_info "TEST 4: 断线重连能力"
    log_info "=========================================="
    
    log_info "测试场景：主动断开连接后重连"
    
    # 断开
    log_info "断开连接..."
    adb disconnect "$TARGET_DEVICE"
    sleep 2
    
    # 重连
    log_info "重新连接..."
    RECONNECT_START=$(get_timestamp_ms)
    RECONNECT_RESULT=$(adb connect "$TARGET_DEVICE" 2>&1)
    RECONNECT_END=$(get_timestamp_ms)
    RECONNECT_TIME=$((RECONNECT_END - RECONNECT_START))
    
    if echo "$RECONNECT_RESULT" | grep -q "connected"; then
        log_success "重连成功 (${RECONNECT_TIME}ms)"
        
        # 验证连接
        if adb -s "$TARGET_DEVICE" shell echo "test" | grep -q "test"; then
            log_success "连接验证通过"
        else
            log_fail "连接验证失败"
        fi
    else
        log_fail "重连失败: $RECONNECT_RESULT"
    fi
}

# ============ 报告生成 ============
generate_report() {
    log_info "\n=========================================="
    log_info "测试报告"
    log_info "=========================================="
    
    SUCCESS_RATE=$(awk "BEGIN {printf \"%.1f\", ($SUCCESS_COUNT / $TOTAL_TESTS) * 100}")
    
    echo ""
    echo "════════════════════════════════════════"
    echo "🔌 ADB 隧道稳定性测试报告"
    echo "════════════════════════════════════════"
    echo ""
    echo "📊 测试统计:"
    echo "  • 总测试次数: $TOTAL_TESTS"
    echo "  • 成功次数: $SUCCESS_COUNT"
    echo "  • 失败次数: $FAIL_COUNT"
    echo "  • 成功率: ${SUCCESS_RATE}%"
    
    if [ ${#LATENCIES[@]} -gt 0 ]; then
        # 计算延迟统计
        MIN_LATENCY=${LATENCIES[0]}
        MAX_LATENCY=${LATENCIES[0]}
        SUM_LATENCY=0
        
        for lat in "${LATENCIES[@]}"; do
            SUM_LATENCY=$((SUM_LATENCY + lat))
            if [ $lat -lt $MIN_LATENCY ]; then
                MIN_LATENCY=$lat
            fi
            if [ $lat -gt $MAX_LATENCY ]; then
                MAX_LATENCY=$lat
            fi
        done
        
        AVG_LATENCY=$((SUM_LATENCY / ${#LATENCIES[@]}))
        
        echo ""
        echo "⏱️  延迟统计:"
        echo "  • 最小延迟: ${MIN_LATENCY}ms"
        echo "  • 最大延迟: ${MAX_LATENCY}ms"
        echo "  • 平均延迟: ${AVG_LATENCY}ms"
    fi
    
    echo ""
    echo "════════════════════════════════════════"
    
    # 判定
    if [ $(echo "$SUCCESS_RATE >= 95" | bc) -eq 1 ]; then
        echo -e "${GREEN}🟢 判定: STABLE - ADB 隧道稳定可靠${NC}"
    elif [ $(echo "$SUCCESS_RATE >= 80" | bc) -eq 1 ]; then
        echo -e "${YELLOW}🟡 判定: WARNING - ADB 隧道偶发问题${NC}"
    else
        echo -e "${RED}🔴 判定: UNSTABLE - ADB 隧道不稳定${NC}"
    fi
    
    echo "════════════════════════════════════════"
    
    # 保存结果
    REPORT_FILE="$RESULTS_DIR/stability_report.json"
    cat > "$REPORT_FILE" <<EOF
{
    "test_time": "$(date -Iseconds)",
    "device": "$TARGET_DEVICE",
    "total_tests": $TOTAL_TESTS,
    "success_count": $SUCCESS_COUNT,
    "fail_count": $FAIL_COUNT,
    "success_rate": $SUCCESS_RATE,
    "min_latency_ms": ${MIN_LATENCY:-0},
    "max_latency_ms": ${MAX_LATENCY:-0},
    "avg_latency_ms": ${AVG_LATENCY:-0}
}
EOF
    
    log_info "报告已保存: $REPORT_FILE"
}

# ============ 主函数 ============
main() {
    echo ""
    echo "🦞 龙虾项目 - ADB 隧道稳定性测试"
    echo "   目标: Pixel 6 ($TARGET_DEVICE)"
    echo "   迭代: $ITERATIONS 次"
    echo ""
    
    # 环境检查
    check_environment
    
    # 执行测试
    test_basic_connection
    test_file_transfer
    
    if [ "$STRESS_MODE" = "--stress-test" ]; then
        test_stress_transfer
    fi
    
    test_connection_recovery
    
    # 生成报告
    generate_report
}

# 执行
main
