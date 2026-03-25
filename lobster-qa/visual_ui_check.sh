#!/bin/bash
#
# ═══════════════════════════════════════════════════════════════
# 龙虾项目 - UI 状态视觉验证 (截图分析)
# ═══════════════════════════════════════════════════════════════
# 用途: 当 ADB input 无法触达时，使用截图进行 UI 状态验证
# 方法: 截图对比 + 像素分析
# ═══════════════════════════════════════════════════════════════

set -o pipefail

PACKAGE="${1:-com.lobster.shell}"
TIMESTAMP=$(date +%Y%m%d_%H%M%S)
WORK_DIR="/tmp/lobster_visual_${TIMESTAMP}"

mkdir -p "$WORK_DIR"

# ───────────────────────────────────────────────────────────────
# 截图捕获
# ───────────────────────────────────────────────────────────────
capture() {
    local name=$1
    adb shell screencap -p /sdcard/visual_${name}.png 2>/dev/null
    adb pull /sdcard/visual_${name}.png "${WORK_DIR}/${name}.png" 2>/dev/null
    adb shell rm /sdcard/visual_${name}.png 2>/dev/null
    echo "${WORK_DIR}/${name}.png"
}

# ───────────────────────────────────────────────────────────────
# 像素分析 (无需 OpenCV)
# ───────────────────────────────────────────────────────────────
analyze_pixels() {
    local img=$1
    local region=$2  # 格式: "x,y,w,h"
    
    # 使用 ImageMagick 或 Python PIL
    if command -v python3 &>/dev/null; then
        python3 << PYEOF
from PIL import Image
import sys

img = Image.open("$img")
x, y, w, h = map(int, "$region".split(","))
region = img.crop((x, y, x+w, y+h))

# 计算平均颜色
pixels = list(region.getdata())
r = sum(p[0] for p in pixels) // len(pixels)
g = sum(p[1] for p in pixels) // len(pixels)
b = sum(p[2] for p in pixels) // len(pixels)

print(f"avg_color: rgb({r},{g},{b})")

# 检测是否为特定颜色 (如红色错误提示)
if r > 200 and g < 100 and b < 100:
    print("status: ERROR_RED")
elif r < 50 and g > 200 and b < 100:
    print("status: SUCCESS_GREEN")
else:
    print("status: NORMAL")
PYEOF
    else
        echo "status: UNKNOWN (Python/PIL not available)"
    fi
}

# ───────────────────────────────────────────────────────────────
# 截图对比
# ───────────────────────────────────────────────────────────────
compare_images() {
    local img1=$1
    local img2=$2
    
    if command -v compare &>/dev/null; then
        # ImageMagick
        local diff_score=$(compare -metric RMSE "$img1" "$img2" /dev/null 2>&1 | head -1)
        echo "diff_score: $diff_score"
    elif command -v python3 &>/dev/null; then
        python3 << PYEOF
from PIL import Image
import sys

img1 = Image.open("$img1")
img2 = Image.open("$img2")

# 转换为相同模式
img1 = img1.convert("RGB")
img2 = img2.convert("RGB")

# 计算差异
if img1.size != img2.size:
    print("diff: SIZE_MISMATCH")
else:
    pixels1 = list(img1.getdata())
    pixels2 = list(img2.getdata())
    
    diff = 0
    for p1, p2 in zip(pixels1, pixels2):
        diff += sum(abs(a - b) for a, b in zip(p1, p2))
    
    max_diff = len(pixels1) * 255 * 3
    diff_percent = (diff / max_diff) * 100
    
    print(f"diff_percent: {diff_percent:.2f}%")
    if diff_percent > 10:
        print("status: CHANGED")
    else:
        print("status: SIMILAR")
PYEOF
    else
        echo "status: UNKNOWN (no comparison tool)"
    fi
}

# ───────────────────────────────────────────────────────────────
# 检测应用崩溃特征
# ───────────────────────────────────────────────────────────────
detect_crash_visual() {
    local img=$1
    
    # 检测常见崩溃 UI 特征:
    # 1. 对话框 "应用已停止运行"
    # 2. 黑屏/白屏
    # 3. 系统错误提示
    
    if command -v python3 &>/dev/null; then
        python3 << PYEOF
from PIL import Image
import sys

img = Image.open("$img")
img = img.convert("RGB")
pixels = list(img.getdata())

# 检测纯色屏幕 (崩溃特征)
r_sum = sum(p[0] for p in pixels)
g_sum = sum(p[1] for p in pixels)
b_sum = sum(p[2] for p in pixels)
total = len(pixels)

r_avg = r_sum // total
g_avg = g_sum // total
b_avg = b_sum // total

# 黑屏检测
if r_avg < 30 and g_avg < 30 and b_avg < 30:
    print("status: BLACK_SCREEN")
    print("crash_probability: HIGH")
# 白屏检测
elif r_avg > 225 and g_avg > 225 and b_avg > 225:
    print("status: WHITE_SCREEN")
    print("crash_probability: MEDIUM")
# 正常
else:
    print("status: NORMAL_UI")
    print("crash_probability: LOW")
PYEOF
    else
        echo "status: UNKNOWN"
    fi
}

# ───────────────────────────────────────────────────────────────
# 主流程
# ───────────────────────────────────────────────────────────────
main() {
    echo "═══════════════════════════════════════════════════════════════"
    echo "🔍 UI 状态视觉验证"
    echo "═══════════════════════════════════════════════════════════════"
    echo ""
    
    # 启动应用
    adb shell am start -n "$PACKAGE/.MainActivity" 2>/dev/null || true
    sleep 2
    
    # 截图基准
    echo "[1] 捕获基准截图..."
    BASELINE=$(capture "baseline")
    echo "  保存: $BASELINE"
    
    # 分析基准截图
    echo ""
    echo "[2] 分析基准截图..."
    detect_crash_visual "$BASELINE"
    
    # 点击
    echo ""
    echo "[3] 执行点击..."
    adb shell input tap 540 1200 2>/dev/null || true
    sleep 2
    
    # 截图对比
    echo ""
    echo "[4] 捕获点击后截图..."
    AFTER=$(capture "after_click")
    echo "  保存: $AFTER"
    
    # 分析点击后截图
    echo ""
    echo "[5] 分析点击后状态..."
    detect_crash_visual "$AFTER"
    
    # 对比
    echo ""
    echo "[6] 对比截图差异..."
    compare_images "$BASELINE" "$AFTER"
    
    echo ""
    echo "═══════════════════════════════════════════════════════════════"
    echo "📁 截图目录: $WORK_DIR"
    echo "═══════════════════════════════════════════════════════════════"
}

main "$@"
