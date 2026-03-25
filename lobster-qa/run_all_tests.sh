#!/bin/bash
# ============================================
# 龙虾项目 QA - 主测试执行脚本
# ============================================

set -e

echo "=========================================="
echo "🦞 龙虾项目 - 录音功能 QA 测试套件"
echo "=========================================="
echo ""
echo "目标设备: Pixel 6"
echo "目标应用: com.lobster.shell"
echo "测试时间: $(date '+%Y-%m-%d %H:%M:%S')"
echo ""

# 检查 ADB
if ! command -v adb &> /dev/null; then
    echo "❌ 错误: ADB 未安装或不在 PATH 中"
    exit 1
fi

# 检查设备连接
echo "[前置检查] 验证 ADB 连接..."
DEVICE_COUNT=$(adb devices | grep -v "List" | grep "device$" | wc -l)
if [ "$DEVICE_COUNT" -eq 0 ]; then
    echo "❌ 错误: 未检测到已连接的 Android 设备"
    echo ""
    echo "请确保:"
    echo "  1. 设备已通过 USB 连接"
    echo "  2. 已启用开发者选项和 USB 调试"
    echo "  3. 已授权此计算机进行调试"
    exit 1
fi
echo "✅ 已检测到 $DEVICE_COUNT 台设备"
adb devices -l
echo ""

# 创建测试报告目录
REPORT_DIR="/tmp/lobster_qa_report_$(date +%Y%m%d_%H%M%S)"
mkdir -p "$REPORT_DIR"
echo "测试报告目录: $REPORT_DIR"
echo ""

# 执行测试
TEST_PASSED=0
TEST_FAILED=0

run_test() {
    local test_name=$1
    local test_script=$2
    
    echo ""
    echo "=========================================="
    echo "执行: $test_name"
    echo "=========================================="
    
    LOG_FILE="$REPORT_DIR/${test_name}.log"
    
    if bash "$test_script" 2>&1 | tee "$LOG_FILE"; then
        echo ""
        echo "✅ $test_name 完成"
        ((TEST_PASSED++)) || true
    else
        echo ""
        echo "❌ $test_name 失败"
        ((TEST_FAILED++)) || true
    fi
}

# 执行三项测试
run_test "01_麦克风权限验证" "$(dirname "$0")/01_mic_permission_test.sh"
run_test "02_高并发压力测试" "$(dirname "$0")/02_stress_test.sh"
run_test "03_Android14兼容性" "$(dirname "$0")/03_android14_indicator_test.sh"

# 生成报告
echo ""
echo "=========================================="
echo "📊 测试报告汇总"
echo "=========================================="
echo ""
echo "测试时间: $(date '+%Y-%m-%d %H:%M:%S')"
echo "通过测试: $TEST_PASSED"
echo "失败测试: $TEST_FAILED"
echo ""
echo "详细报告: $REPORT_DIR"
echo ""
ls -la "$REPORT_DIR"
echo ""

# 创建汇总报告
SUMMARY_FILE="$REPORT_DIR/SUMMARY.md"
cat > "$SUMMARY_FILE" << EOF
# 龙虾项目 QA 测试报告

**测试时间:** $(date '+%Y-%m-%d %H:%M:%S')  
**目标设备:** Pixel 6  
**目标应用:** com.lobster.shell  

## 测试结果

| 测试项 | 状态 |
|--------|------|
| 麦克风权限验证 | $([ -f "$REPORT_DIR/01_麦克风权限验证.log" ] && echo "✅ 已执行" || echo "❌ 未执行") |
| 高并发压力测试 | $([ -f "$REPORT_DIR/02_高并发压力测试.log" ] && echo "✅ 已执行" || echo "❌ 未执行") |
| Android 14 兼容性 | $([ -f "$REPORT_DIR/03_Android14兼容性.log" ] && echo "✅ 已执行" || echo "❌ 未执行") |

## 统计

- 通过: $TEST_PASSED
- 失败: $TEST_FAILED

---
*报告生成时间: $(date)*
EOF

echo "📄 汇总报告: $SUMMARY_FILE"
echo ""

if [ "$TEST_FAILED" -gt 0 ]; then
    echo "⚠️  存在测试失败，请检查详细日志"
    exit 1
else
    echo "✅ 所有测试已完成"
    exit 0
fi
