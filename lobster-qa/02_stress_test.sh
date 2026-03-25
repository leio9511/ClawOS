#!/bin/bash
# ============================================
# 龙虾项目 QA - 任务2: 高并发录音压力测试
# 目标: 模拟高并发录音点击，检测是否导致 Launcher 崩溃或 ANR
# ============================================

set -e

PACKAGE="com.lobster.shell"
ITERATIONS=${1:-100}
THREADS=${2:-10}

echo "=========================================="
echo "【测试2】高并发录音压力测试"
echo "=========================================="
echo "配置: $ITERATIONS 次迭代, $THREADS 个并发线程"
echo ""

# 创建监控脚本
MONITOR_SCRIPT=$(cat <<'EOF'
#!/bin/bash
# ANR 和崩溃监控
LOG_FILE="$1"
adb logcat -c 2>/dev/null || true
adb logcat -v time | grep -E "ANR|FATAL|crashed|died" >> "$LOG_FILE" &
echo $!
EOF
)

# 启动监控
echo "[准备] 启动 ANR/崩溃监控..."
MONITOR_LOG="/tmp/lobster_stress_monitor.log"
rm -f "$MONITOR_LOG"
touch "$MONITOR_LOG"
adb logcat -c 2>/dev/null || true
adb logcat -v time 2>&1 | grep --line-buffered -E "ANR in|FATAL EXCEPTION|crashed|died|com.lobster.shell" >> "$MONITOR_LOG" &
MONITOR_PID=$!
echo "监控进程 PID: $MONITOR_PID"
sleep 1
echo ""

# 清除旧日志
adb logcat -c 2>/dev/null || true

echo "[阶段1] 启动应用..."
adb shell "am start -n $PACKAGE/.MainActivity" 2>/dev/null || true
sleep 2
echo ""

echo "[阶段2] 执行高并发点击测试..."
echo "开始时间: $(date '+%Y-%m-%d %H:%M:%S')"
START_TIME=$(date +%s)

# 创建并发测试函数
run_stress_test() {
    local thread_id=$1
    local count=$2
    
    for i in $(seq 1 $count); do
        # 模拟快速点击录音按钮
        adb shell "input tap 540 1200" 2>/dev/null || true
        adb shell "input tap 540 1200" 2>/dev/null || true
        sleep 0.05
        
        # 随机间隔
        if [ $((RANDOM % 10)) -eq 0 ]; then
            sleep 0.1
        fi
    done
}

# 方案1: 使用 Monkey 进行压力测试
echo "  使用 Monkey 进行 $ITERATIONS 次随机事件..."
adb shell monkey -p $PACKAGE -v $ITERATIONS --throttle 50 --pct-touch 80 2>&1 | tail -20
echo ""

# 方案2: 并发 input tap 模拟高并发
echo "  执行并发点击测试 ($THREADS 线程)..."
for t in $(seq 1 $THREADS); do
    (
        for i in $(seq 1 $((ITERATIONS / THREADS))); do
            adb shell "input tap 540 1200" 2>/dev/null || true
            adb shell "input tap 540 1200" 2>/dev/null || true
            sleep 0.02
        done
    ) &
done
wait
echo ""

END_TIME=$(date +%s)
DURATION=$((END_TIME - START_TIME))
echo "结束时间: $(date '+%Y-%m-%d %H:%M:%S')"
echo "总耗时: ${DURATION} 秒"
echo ""

echo "[阶段3] 检查 ANR 和崩溃..."
sleep 2  # 等待日志刷新

# 停止监控
sleep 2
kill $MONITOR_PID 2>/dev/null || true
wait $MONITOR_PID 2>/dev/null || true

# 分析结果
ANR_COUNT=$(grep -c "ANR in" "$MONITOR_LOG" 2>/dev/null || echo "0")
CRASH_COUNT=$(grep -c "FATAL EXCEPTION" "$MONITOR_LOG" 2>/dev/null || echo "0")
APP_CRASH=$(grep -c "$PACKAGE" "$MONITOR_LOG" 2>/dev/null || echo "0")

echo ""
echo "=========================================="
echo "【测试结果】压力测试完成"
echo "=========================================="
echo ""
echo "📊 统计数据:"
echo "  - 总操作数: $ITERATIONS"
echo "  - 并发线程: $THREADS"
echo "  - 测试时长: ${DURATION}秒"
echo "  - ANR 次数: $ANR_COUNT"
echo "  - 崩溃次数: $CRASH_COUNT"
echo "  - 应用相关错误: $APP_CRASH"
echo ""

if [ "$ANR_COUNT" -gt 0 ]; then
    echo "❌ 检测到 ANR!"
    echo "ANR 日志:"
    grep "ANR in" "$MONITOR_LOG" | head -5
    echo ""
fi

if [ "$CRASH_COUNT" -gt 0 ]; then
    echo "❌ 检测到崩溃!"
    echo "崩溃日志:"
    grep "FATAL EXCEPTION" "$MONITOR_LOG" | head -5
    echo ""
fi

if [ "$ANR_COUNT" -eq 0 ] && [ "$CRASH_COUNT" -eq 0 ]; then
    echo "✅ 测试通过: 未检测到 ANR 或崩溃"
fi

echo ""
echo "📁 完整日志: $MONITOR_LOG"
echo ""
echo "=========================================="
