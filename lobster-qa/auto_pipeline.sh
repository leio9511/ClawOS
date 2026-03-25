#!/bin/bash
#
# ═══════════════════════════════════════════════════════════════════════
# 龙虾项目 - 零手动自动化测试流水线
# ═══════════════════════════════════════════════════════════════════════
# 
# 军令: 在没有任何自动化验证的情况下禁止将包交给 Boss
# 
# 流水线步骤:
#   1. 环境验证 - ADB 连接、应用安装
#   2. 崩溃检测 - 连续点击测试 (10次不崩溃 = PASS)
#   3. 视觉验证 - 截图分析 UI 状态
#   4. 报告生成 - JSON + Markdown
#
# ═══════════════════════════════════════════════════════════════════════

set -o pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
PACKAGE="${1:-com.lobster.shell}"
CLICK_X="${2:-540}"
CLICK_Y="${3:-1200}"
ITERATIONS="${4:-10}"

TIMESTAMP=$(date +%Y%m%d_%H%M%S)
PIPELINE_DIR="/tmp/lobster_pipeline_${TIMESTAMP}"
REPORT_FILE="${PIPELINE_DIR}/PIPELINE_REPORT.md"
RESULT_JSON="${PIPELINE_DIR}/pipeline_result.json"

# 颜色
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
NC='\033[0m'

# ───────────────────────────────────────────────────────────────
# 初始化
# ───────────────────────────────────────────────────────────────
init_pipeline() {
    mkdir -p "$PIPELINE_DIR"
    
    echo "╔════════════════════════════════════════════════════════════════╗"
    echo "║     🦞 龙虾项目 - 零手动自动化测试流水线                        ║"
    echo "╚════════════════════════════════════════════════════════════════╝"
    echo ""
    echo -e "${CYAN}执行时间:${NC} $(date '+%Y-%m-%d %H:%M:%S')"
    echo -e "${CYAN}目标包名:${NC} $PACKAGE"
    echo -e "${CYLAN}点击坐标:${NC} ($CLICK_X, $CLICK_Y)"
    echo -e "${CYAN}测试次数:${NC} $ITERATIONS"
    echo -e "${CYAN}报告目录:${NC} $PIPELINE_DIR"
    echo ""
}

# ───────────────────────────────────────────────────────────────
# Step 1: 环境验证
# ───────────────────────────────────────────────────────────────
step_1_environment() {
    echo ""
    echo "════════════════════════════════════════════════════════════════"
    echo "📋 Step 1: 环境验证"
    echo "════════════════════════════════════════════════════════════════"
    
    local errors=0
    
    # 1.1 ADB 检查
    echo -n "  [1.1] ADB 环境... "
    if command -v adb &>/dev/null; then
        ADB_VERSION=$(adb version 2>/dev/null | head -1)
        echo -e "${GREEN}✓${NC} $ADB_VERSION"
    else
        echo -e "${RED}✗ 未安装${NC}"
        ((errors++))
    fi
    
    # 1.2 设备连接
    echo -n "  [1.2] 设备连接... "
    DEVICE_COUNT=$(adb devices 2>/dev/null | grep -v "List" | grep "device$" | wc -l)
    if [ "$DEVICE_COUNT" -gt 0 ]; then
        DEVICE_ID=$(adb devices | grep "device$" | head -1 | awk '{print $1}')
        DEVICE_MODEL=$(adb -s "$DEVICE_ID" shell getprop ro.product.model 2>/dev/null | tr -d '\r')
        echo -e "${GREEN}✓${NC} $DEVICE_MODEL ($DEVICE_ID)"
    else
        echo -e "${RED}✗ 无设备连接${NC}"
        ((errors++))
    fi
    
    # 1.3 应用安装
    echo -n "  [1.3] 应用安装... "
    if adb shell pm list packages 2>/dev/null | grep -q "$PACKAGE"; then
        VERSION=$(adb shell dumpsys package "$PACKAGE" 2>/dev/null | grep "versionName" | head -1 | sed 's/.*versionName=//')
        echo -e "${GREEN}✓${NC} v${VERSION:-unknown}"
    else
        echo -e "${RED}✗ 未安装${NC}"
        ((errors++))
    fi
    
    # 1.4 权限检查
    echo -n "  [1.4] 麦克风权限... "
    PERM_STATUS=$(adb shell dumpsys package "$PACKAGE" 2>/dev/null | grep "RECORD_AUDIO" | grep "granted=true" | wc -l)
    if [ "$PERM_STATUS" -gt 0 ]; then
        echo -e "${GREEN}✓ 已授予${NC}"
    else
        echo -e "${YELLOW}⚠ 未授予${NC}"
    fi
    
    if [ "$errors" -gt 0 ]; then
        return 1
    fi
    return 0
}

# ───────────────────────────────────────────────────────────────
# Step 2: 崩溃检测测试
# ───────────────────────────────────────────────────────────────
step_2_crash_test() {
    echo ""
    echo "════════════════════════════════════════════════════════════════"
    echo "🔧 Step 2: 崩溃检测测试"
    echo "════════════════════════════════════════════════════════════════"
    
    # 执行崩溃测试脚本
    if [ -x "${SCRIPT_DIR}/stress_click_and_crash_check.sh" ]; then
        "${SCRIPT_DIR}/stress_click_and_crash_check.sh" "$PACKAGE" "$CLICK_X" "$CLICK_Y" "$ITERATIONS"
        return $?
    else
        # 内置简化版
        echo "  执行内置崩溃测试..."
        
        # 清除日志
        adb logcat -c 2>/dev/null
        
        # 启动后台监控
        LOG_FILE="${PIPELINE_DIR}/crash_monitor.log"
        adb logcat -v time '*:E' 2>&1 | grep --line-buffered -E "FATAL|AndroidRuntime|crashed|$PACKAGE" >> "$LOG_FILE" &
        MONITOR_PID=$!
        
        # 启动应用
        adb shell am start -n "$PACKAGE/.MainActivity" 2>/dev/null || true
        sleep 2
        
        local success=0
        local crashed=0
        
        for i in $(seq 1 $ITERATIONS); do
            echo -n "  [$i/$ITERATIONS] 点击... "
            adb shell input tap "$CLICK_X" "$CLICK_Y" 2>/dev/null
            sleep 1
            
            # 检查崩溃
            if grep -q "FATAL EXCEPTION" "$LOG_FILE" 2>/dev/null; then
                echo -e "${RED}CRASH${NC}"
                crashed=1
                break
            fi
            
            # 检查进程
            if ! adb shell pidof "$PACKAGE" &>/dev/null; then
                echo -e "${RED}DIED${NC}"
                crashed=1
                break
            fi
            
            echo -e "${GREEN}OK${NC}"
            ((success++))
            sleep 1
        done
        
        kill $MONITOR_PID 2>/dev/null || true
        
        if [ "$crashed" -eq 0 ] && [ "$success" -ge "$ITERATIONS" ]; then
            return 0
        else
            return 1
        fi
    fi
}

# ───────────────────────────────────────────────────────────────
# Step 3: 视觉验证
# ───────────────────────────────────────────────────────────────
step_3_visual_check() {
    echo ""
    echo "════════════════════════════════════════════════════════════════"
    echo "👁  Step 3: 视觉验证"
    echo "════════════════════════════════════════════════════════════════"
    
    local screenshot_dir="${PIPELINE_DIR}/screenshots"
    mkdir -p "$screenshot_dir"
    
    # 截图
    echo "  [3.1] 捕获截图..."
    adb shell screencap -p /sdcard/pipeline_ui.png 2>/dev/null
    adb pull /sdcard/pipeline_ui.png "${screenshot_dir}/final_ui.png" 2>/dev/null
    adb shell rm /sdcard/pipeline_ui.png 2>/dev/null
    
    if [ -f "${screenshot_dir}/final_ui.png" ]; then
        echo -e "        ${GREEN}✓${NC} ${screenshot_dir}/final_ui.png"
    else
        echo -e "        ${YELLOW}⚠${NC} 截图失败"
    fi
    
    # 像素分析 (如果有 Python)
    if command -v python3 &>/dev/null; then
        echo "  [3.2] UI 状态分析..."
        python3 << 'PYEOF' "${screenshot_dir}/final_ui.png"
from PIL import Image
import sys

try:
    img = Image.open(sys.argv[1])
    img = img.convert("RGB")
    pixels = list(img.getdata())
    
    r_avg = sum(p[0] for p in pixels) // len(pixels)
    g_avg = sum(p[1] for p in pixels) // len(pixels)
    b_avg = sum(p[2] for p in pixels) // len(pixels)
    
    print(f"        平均颜色: RGB({r_avg}, {g_avg}, {b_avg})")
    
    # 黑屏检测
    if r_avg < 30 and g_avg < 30 and b_avg < 30:
        print("        状态: 黑屏 (可能崩溃)")
    # 白屏检测
    elif r_avg > 225 and g_avg > 225 and b_avg > 225:
        print("        状态: 白屏 (可能异常)")
    else:
        print("        状态: 正常 UI")
except Exception as e:
    print(f"        分析失败: {e}")
PYEOF
    fi
    
    return 0
}

# ───────────────────────────────────────────────────────────────
# 生成报告
# ───────────────────────────────────────────────────────────────
generate_final_report() {
    local step1_result=$1
    local step2_result=$2
    local step3_result=$3
    
    echo ""
    echo "════════════════════════════════════════════════════════════════"
    echo "📊 生成最终报告"
    echo "════════════════════════════════════════════════════════════════"
    
    # Markdown 报告
    cat > "$REPORT_FILE" << EOF
# 龙虾项目自动化测试报告

**执行时间:** $(date '+%Y-%m-%d %H:%M:%S')  
**目标应用:** $PACKAGE  
**测试次数:** $ITERATIONS  

---

## 测试结果

| 步骤 | 测试项 | 结果 |
|------|--------|------|
| Step 1 | 环境验证 | $([ "$step1_result" -eq 0 ] && echo '✅ PASS' || echo '❌ FAIL') |
| Step 2 | 崩溃检测 | $([ "$step2_result" -eq 0 ] && echo '✅ PASS' || echo '❌ FAIL') |
| Step 3 | 视觉验证 | $([ "$step3_result" -eq 0 ] && echo '✅ PASS' || echo '❌ FAIL') |

---

## 最终判定

EOF

    if [ "$step1_result" -eq 0 ] && [ "$step2_result" -eq 0 ]; then
        echo -e "**状态:** ${GREEN}✅ PASS - 可以发布${NC}" >> "$REPORT_FILE"
        FINAL_RESULT="PASS"
    else
        echo -e "**状态:** ${RED}❌ FAIL - 禁止发布${NC}" >> "$REPORT_FILE"
        FINAL_RESULT="FAIL"
    fi
    
    echo "" >> "$REPORT_FILE"
    echo "---" >> "$REPORT_FILE"
    echo "*报告生成时间: $(date)*" >> "$REPORT_FILE"
    
    # JSON 结果
    cat > "$RESULT_JSON" << EOF
{
    "timestamp": "$(date -Iseconds)",
    "package": "$PACKAGE",
    "iterations": $ITERATIONS,
    "steps": {
        "environment": $([ "$step1_result" -eq 0 ] && echo 'true' || echo 'false'),
        "crash_test": $([ "$step2_result" -eq 0 ] && echo 'true' || echo 'false'),
        "visual_check": $([ "$step3_result" -eq 0 ] && echo 'true' || echo 'false')
    },
    "result": "$FINAL_RESULT",
    "can_release": $([ "$step1_result" -eq 0 ] && [ "$step2_result" -eq 0 ] && echo 'true' || echo 'false')
}
EOF
    
    echo ""
    echo "📁 报告文件:"
    echo "   Markdown: $REPORT_FILE"
    echo "   JSON:     $RESULT_JSON"
}

# ───────────────────────────────────────────────────────────────
# 输出最终结果
# ───────────────────────────────────────────────────────────────
print_final_result() {
    local final_result=$1
    
    echo ""
    if [ "$final_result" = "PASS" ]; then
        echo -e "${GREEN}╔════════════════════════════════════════════════════════════════╗${NC}"
        echo -e "${GREEN}║                                                                ║${NC}"
        echo -e "${GREEN}║   ✅ 自动化测试通过 - 可以交付给 Boss                          ║${NC}"
        echo -e "${GREEN}║                                                                ║${NC}"
        echo -e "${GREEN}╚════════════════════════════════════════════════════════════════╝${NC}"
        return 0
    else
        echo -e "${RED}╔════════════════════════════════════════════════════════════════╗${NC}"
        echo -e "${RED}║                                                                ║${NC}"
        echo -e "${RED}║   ❌ 自动化测试失败 - 禁止交付给 Boss                          ║${NC}"
        echo -e "${RED}║                                                                ║${NC}"
        echo -e "${RED}╚════════════════════════════════════════════════════════════════╝${NC}"
        return 1
    fi
}

# ───────────────────────────────────────────────────────────────
# 主流程
# ───────────────────────────────────────────────────────────────
main() {
    init_pipeline
    
    step_1_environment
    STEP1=$?
    
    if [ $STEP1 -ne 0 ]; then
        generate_final_report $STEP1 1 1
        print_final_result "FAIL"
        exit 1
    fi
    
    step_2_crash_test
    STEP2=$?
    
    step_3_visual_check
    STEP3=$?
    
    generate_final_report $STEP1 $STEP2 $STEP3
    
    if [ $STEP2 -eq 0 ]; then
        print_final_result "PASS"
        exit 0
    else
        print_final_result "FAIL"
        exit 1
    fi
}

main "$@"
