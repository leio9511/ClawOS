#!/bin/bash
# ============================================================================
# 龙虾项目 - Pixel 6 冒烟测试环境监控脚本
# ============================================================================
# 目的: 在测试执行期间持续监控 CPU/内存负载，记录数据用于分析
# 适用: Pixel 6 (Android 14) / 可扩展至其他 Android 设备
# 日期: 2026-03-08
# ============================================================================

set -e

# 配置
LAUNCHER_PACKAGE="${LAUNCHER_PACKAGE:-com.lobster.shell}"
DEVICE_SERIAL="${DEVICE_SERIAL:-}"
ADB="adb ${DEVICE_SERIAL:+-s $DEVICE_SERIAL}"

# 输出配置
OUTPUT_DIR="${OUTPUT_DIR:-./reports/monitor}"
TIMESTAMP=$(date +%Y%m%d_%H%M%S)
LOG_FILE="$OUTPUT_DIR/resource_monitor_${TIMESTAMP}.csv"
SUMMARY_FILE="$OUTPUT_DIR/resource_summary_${TIMESTAMP}.txt"
ALERT_LOG="$OUTPUT_DIR/alerts_${TIMESTAMP}.log"

# 监控配置
INTERVAL="${INTERVAL:-2}"           # 采样间隔 (秒)
DURATION="${DURATION:-0}"           # 总时长 (0=无限)
CPU_THRESHOLD="${CPU_THRESHOLD:-80}" # CPU 警告阈值 (%)
MEM_THRESHOLD="${MEM_THRESHOLD:-85}" # 内存警告阈值 (%)
TEMP_THRESHOLD="${TEMP_THRESHOLD:-45}" # 温度警告阈值 (°C)

# 颜色输出
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
NC='\033[0m'

# ============================================================================
# 初始化
# ============================================================================

init() {
    # 创建输出目录
    mkdir -p "$OUTPUT_DIR"
    
    # 检查设备连接
    if ! $ADB get-state &>/dev/null; then
        echo -e "${RED}[错误]${NC} 设备未连接"
        exit 1
    fi
    
    # 获取设备信息
    DEVICE_MODEL=$($ADB shell getprop ro.product.model | tr -d '\r')
    ANDROID_VERSION=$($ADB shell getprop ro.build.version.release | tr -d '\r')
    SDK_VERSION=$($ADB shell getprop ro.build.version.sdk | tr -d '\r')
    TOTAL_MEM=$($ADB shell cat /proc/meminfo | grep MemTotal | awk '{print $2}')
    
    # 初始化 CSV 文件头
    echo "timestamp,epoch,cpu_total,cpu_launcher,mem_total_kb,mem_used_kb,mem_launcher_kb,mem_launcher_pct,launcher_pid,temp_cpu,temp_gpu,temp_battery,freq_cpu0,freq_cpu4,freq_gpu,thread_count,fd_count,anr_count,crash_count" > "$LOG_FILE"
    
    echo ""
    echo "╔═══════════════════════════════════════════════════════════════╗"
    echo "║  🦞 龙虾项目 - 资源监控脚本                                    ║"
    echo "╚═══════════════════════════════════════════════════════════════╝"
    echo ""
    echo -e "设备:     ${CYAN}$DEVICE_MODEL${NC}"
    echo -e "系统:     ${CYAN}Android $ANDROID_VERSION (SDK $SDK_VERSION)${NC}"
    echo -e "总内存:   ${CYAN}$(( TOTAL_MEM / 1024 )) MB${NC}"
    echo -e "目标应用: ${CYAN}$LAUNCHER_PACKAGE${NC}"
    echo -e "采样间隔: ${CYAN}${INTERVAL}s${NC}"
    echo -e "输出文件: ${CYAN}$LOG_FILE${NC}"
    echo ""
    echo -e "阈值配置: CPU > ${YELLOW}${CPU_THRESHOLD}%${NC} | 内存 > ${YELLOW}${MEM_THRESHOLD}%${NC} | 温度 > ${YELLOW}${TEMP_THRESHOLD}°C${NC}"
    echo ""
    echo "按 Ctrl+C 停止监控..."
    echo "=========================================="
    echo ""
}

# ============================================================================
# 数据采集函数
# ============================================================================

# 获取 CPU 使用率
get_cpu_usage() {
    # 方法1: 使用 top (更通用)
    local cpu_info=$($ADB shell top -b -n 1 -o %CPU,NAME 2>/dev/null | head -20)
    
    # 计算 Launcher 的 CPU 使用率
    local launcher_cpu=$(echo "$cpu_info" | grep "$LAUNCHER_PACKAGE" | awk '{sum+=$1} END {printf "%.1f", sum}')
    
    # 计算总 CPU 使用率
    local total_cpu=$($ADB shell "top -b -n 1 | head -1" 2>/dev/null | grep -oP 'CPU: \K[0-9.]+%' | tr -d '%' || echo "0")
    
    echo "${total_cpu:-0},${launcher_cpu:-0}"
}

# 获取内存使用
get_memory_usage() {
    # 系统内存
    local mem_info=$($ADB shell cat /proc/meminfo 2>/dev/null)
    local total=$(echo "$mem_info" | grep MemTotal | awk '{print $2}')
    local free=$(echo "$mem_info" | grep MemFree | awk '{print $2}')
    local buffers=$(echo "$mem_info" | grep Buffers | awk '{print $2}')
    local cached=$(echo "$mem_info" | grep "^Cached" | awk '{print $2}')
    
    local used=$((total - free - buffers - cached))
    
    # Launcher 内存 (使用 dumpsys meminfo)
    local launcher_mem=$($ADB shell dumpsys meminfo $LAUNCHER_PACKAGE 2>/dev/null | grep "TOTAL" | head -1 | awk '{print $2}')
    local launcher_mem=${launcher_mem:-0}
    
    # Launcher 内存占比
    local launcher_pct=0
    if [ "$total" -gt 0 ]; then
        launcher_pct=$(echo "scale=2; $launcher_mem * 100 / $total" | bc)
    fi
    
    echo "${total},${used},${launcher_mem},${launcher_pct}"
}

# 获取进程信息
get_process_info() {
    local pid=$($ADB shell pidof $LAUNCHER_PACKAGE 2>/dev/null | tr -d '\r')
    
    if [ -z "$pid" ] || [ "$pid" = "" ]; then
        echo "0,0,0"  # PID, threads, fd count
        return
    fi
    
    # 线程数
    local threads=$($ADB shell "ls /proc/$pid/task 2>/dev/null | wc -l" | tr -d '\r')
    
    # 文件描述符数
    local fds=$($ADB shell "ls /proc/$pid/fd 2>/dev/null | wc -l" | tr -d '\r')
    
    echo "${pid},${threads:-0},${fds:-0}"
}

# 获取温度
get_temperatures() {
    # Pixel 6 温度传感器路径
    local cpu_temp=$($ADB shell "cat /sys/devices/virtual/thermal/thermal_zone*/temp 2>/dev/null | sort -rn | head -1" | tr -d '\r')
    local gpu_temp=$($ADB shell "cat /sys/class/kgsl/kgsl-3d0/devfreq/kgsl-3d0/cur_freq 2>/dev/null" | tr -d '\r')
    local battery_temp=$($ADB shell dumpsys battery 2>/dev/null | grep temperature | awk -F= '{print $2}')
    
    # 电池温度转换 (单位是 0.1°C)
    if [ -n "$battery_temp" ]; then
        battery_temp=$(echo "scale=1; $battery_temp / 10" | bc)
    fi
    
    # CPU 温度转换 (单位可能是毫度)
    if [ -n "$cpu_temp" ] && [ "$cpu_temp" -gt 1000 ]; then
        cpu_temp=$(echo "scale=1; $cpu_temp / 1000" | bc)
    fi
    
    echo "${cpu_temp:-0},${gpu_temp:-0},${battery_temp:-0}"
}

# 获取 CPU 频率
get_cpu_frequencies() {
    # CPU 0 (小核)
    local freq0=$($ADB shell cat /sys/devices/system/cpu/cpu0/cpufreq/scaling_cur_freq 2>/dev/null | tr -d '\r')
    # CPU 4 (大核)
    local freq4=$($ADB shell cat /sys/devices/system/cpu/cpu4/cpufreq/scaling_cur_freq 2>/dev/null | tr -d '\r')
    # GPU 频率
    local gpu_freq=$($ADB shell cat /sys/class/kgsl/kgsl-3d0/devfreq/kgsl-3d0/cur_freq 2>/dev/null | tr -d '\r')
    
    # 转换为 MHz
    freq0=$(( ${freq0:-0} / 1000 ))
    freq4=$(( ${freq4:-0} / 1000 ))
    gpu_freq=$(( ${gpu_freq:-0} / 1000000 ))
    
    echo "${freq0},${freq4},${gpu_freq}"
}

# 检查 ANR 和崩溃
check_anr_crash() {
    # 检查最近的 ANR
    local anr_count=$($ADB shell "dumpsys activity anr 2>/dev/null | grep -c '$LAUNCHER_PACKAGE'" | tr -d '\r')
    
    # 检查最近的崩溃
    local crash_count=$($ADB shell "dropbox --print 2>/dev/null | grep -c '$LAUNCHER_PACKAGE'" | tr -d '\r')
    
    echo "${anr_count:-0},${crash_count:-0}"
}

# ============================================================================
# 主监控循环
# ============================================================================

monitor_loop() {
    local count=0
    local start_time=$(date +%s)
    local alerts_count=0
    
    while true; do
        # 检查是否达到时长限制
        if [ "$DURATION" -gt 0 ]; then
            local elapsed=$(($(date +%s) - start_time))
            if [ "$elapsed" -ge "$DURATION" ]; then
                echo ""
                log_info "监控时长已达到 ${DURATION}s，停止监控"
                break
            fi
        fi
        
        # 获取当前时间戳
        local timestamp=$(date '+%Y-%m-%d %H:%M:%S')
        local epoch=$(date +%s)
        
        # 采集数据
        local cpu_data=$(get_cpu_usage)
        local mem_data=$(get_memory_usage)
        local proc_data=$(get_process_info)
        local temp_data=$(get_temperatures)
        local freq_data=$(get_cpu_frequencies)
        local anr_crash=$(check_anr_crash)
        
        # 解析数据
        local cpu_total=$(echo $cpu_data | cut -d',' -f1)
        local cpu_launcher=$(echo $cpu_data | cut -d',' -f2)
        local mem_total=$(echo $mem_data | cut -d',' -f1)
        local mem_used=$(echo $mem_data | cut -d',' -f2)
        local mem_launcher=$(echo $mem_data | cut -d',' -f3)
        local mem_launcher_pct=$(echo $mem_data | cut -d',' -f4)
        local launcher_pid=$(echo $proc_data | cut -d',' -f1)
        local thread_count=$(echo $proc_data | cut -d',' -f2)
        local fd_count=$(echo $proc_data | cut -d',' -f3)
        local temp_cpu=$(echo $temp_data | cut -d',' -f1)
        local temp_gpu=$(echo $temp_data | cut -d',' -f2)
        local temp_battery=$(echo $temp_data | cut -d',' -f3)
        local freq_cpu0=$(echo $freq_data | cut -d',' -f1)
        local freq_cpu4=$(echo $freq_data | cut -d',' -f2)
        local freq_gpu=$(echo $freq_data | cut -d',' -f3)
        local anr_count=$(echo $anr_crash | cut -d',' -f1)
        local crash_count=$(echo $anr_crash | cut -d',' -f2)
        
        # 写入 CSV
        echo "$timestamp,$epoch,$cpu_total,$cpu_launcher,$mem_total,$mem_used,$mem_launcher,$mem_launcher_pct,$launcher_pid,$temp_cpu,$temp_gpu,$temp_battery,$freq_cpu0,$freq_cpu4,$freq_gpu,$thread_count,$fd_count,$anr_count,$crash_count" >> "$LOG_FILE"
        
        # 实时显示
        printf "\r${BLUE}[%s]${NC} CPU: ${GREEN}%5s%%${NC} (App: %5s%%) | Mem: ${GREEN}%5s MB${NC} (${CYAN}%4s%%${NC}) | Temp: ${GREEN}%4s°C${NC} | PID: %s  " \
            "$timestamp" "$cpu_total" "$cpu_launcher" \
            "$((mem_launcher / 1024))" "$mem_launcher_pct" \
            "$temp_cpu" "$launcher_pid"
        
        # 阈值检查和告警
        local alert_msg=""
        
        # CPU 告警
        if [ "$(echo "$cpu_total > $CPU_THRESHOLD" | bc 2>/dev/null || echo 0)" -eq 1 ]; then
            alert_msg="CPU ${cpu_total}% > ${CPU_THRESHOLD}%"
        fi
        
        # 内存告警
        local mem_used_pct=$(echo "scale=1; $mem_used * 100 / $mem_total" | bc)
        if [ "$(echo "$mem_used_pct > $MEM_THRESHOLD" | bc 2>/dev/null || echo 0)" -eq 1 ]; then
            alert_msg="${alert_msg:+$alert_msg; }内存使用 ${mem_used_pct}% > ${MEM_THRESHOLD}%"
        fi
        
        # 温度告警
        if [ "$(echo "$temp_cpu > $TEMP_THRESHOLD" | bc 2>/dev/null || echo 0)" -eq 1 ]; then
            alert_msg="${alert_msg:+$alert_msg; }温度 ${temp_cpu}°C > ${TEMP_THRESHOLD}°C"
        fi
        
        # 记录告警
        if [ -n "$alert_msg" ]; then
            echo "" >> "$ALERT_LOG"
            echo "[$timestamp] WARNING: $alert_msg" >> "$ALERT_LOG"
            ((alerts_count++))
            printf "\n${YELLOW}[!]${NC} %s\n" "$alert_msg"
        fi
        
        # ANR/崩溃检测
        if [ "$anr_count" -gt 0 ] || [ "$crash_count" -gt 0 ]; then
            printf "\n${RED}[!!]${NC} 检测到 ANR: %s, 崩溃: %s\n" "$anr_count" "$crash_count"
            echo "[$timestamp] CRITICAL: ANR=$anr_count, Crash=$crash_count" >> "$ALERT_LOG"
        fi
        
        ((count++))
        sleep "$INTERVAL"
    done
    
    echo ""
    echo ""
    
    # 生成摘要报告
    generate_summary "$count" "$alerts_count"
}

# ============================================================================
# 报告生成
# ============================================================================

generate_summary() {
    local sample_count=$1
    local alert_count=$2
    
    echo "生成摘要报告..."
    
    cat > "$SUMMARY_FILE" << EOF
================================================================================
                    🦞 龙虾项目 - 资源监控摘要报告
================================================================================

监控时间: $(date '+%Y-%m-%d %H:%M:%S')
设备型号: $DEVICE_MODEL
系统版本: Android $ANDROID_VERSION (SDK $SDK_VERSION)
目标应用: $LAUNCHER_PACKAGE

--------------------------------------------------------------------------------
采样统计
--------------------------------------------------------------------------------
采样次数: $sample_count
采样间隔: ${INTERVAL}s
告警次数: $alert_count

--------------------------------------------------------------------------------
CPU 使用率统计
--------------------------------------------------------------------------------
$(awk -F, 'NR>1 {sum+=$3; if($3>max)max=$3; if(NR==2||$3<min)min=$3} END {printf "平均: %.1f%%\n最大: %.1f%%\n最小: %.1f%%\n", sum/(NR-1), max, min}' "$LOG_FILE" 2>/dev/null || echo "无数据")

Launcher CPU 使用率:
$(awk -F, 'NR>1 {sum+=$4; if($4>max)max=$4; if(NR==2||$4<min)min=$4} END {printf "平均: %.1f%%\n最大: %.1f%%\n最小: %.1f%%\n", sum/(NR-1), max, min}' "$LOG_FILE" 2>/dev/null || echo "无数据")

--------------------------------------------------------------------------------
内存使用统计
--------------------------------------------------------------------------------
Launcher 内存:
$(awk -F, 'NR>1 {sum+=$7; if($7>max)max=$7; if(NR==2||$7<min)min=$7} END {printf "平均: %.1f MB\n最大: %.1f MB\n最小: %.1f MB\n", sum/(NR-1)/1024, max/1024, min/1024}' "$LOG_FILE" 2>/dev/null || echo "无数据")

内存占比:
$(awk -F, 'NR>1 {sum+=$8; if($8>max)max=$8; if(NR==2||$8<min)min=$8} END {printf "平均: %.2f%%\n最大: %.2f%%\n最小: %.2f%%\n", sum/(NR-1), max, min}' "$LOG_FILE" 2>/dev/null || echo "无数据")

--------------------------------------------------------------------------------
温度统计
--------------------------------------------------------------------------------
CPU 温度:
$(awk -F, 'NR>1 {sum+=$10; if($10>max)max=$10; if(NR==2||$10<min)min=$10} END {printf "平均: %.1f°C\n最高: %.1f°C\n最低: %.1f°C\n", sum/(NR-1), max, min}' "$LOG_FILE" 2>/dev/null || echo "无数据")

电池温度:
$(awk -F, 'NR>1 {sum+=$12; if($12>max)max=$12; if(NR==2||$12<min)min=$12} END {printf "平均: %.1f°C\n最高: %.1f°C\n最低: %.1f°C\n", sum/(NR-1), max, min}' "$LOG_FILE" 2>/dev/null || echo "无数据")

--------------------------------------------------------------------------------
进程统计
--------------------------------------------------------------------------------
线程数峰值: $(awk -F, 'NR>1 && $16>max{max=$16} END{print max}' "$LOG_FILE" 2>/dev/null || echo "无数据")
文件描述符峰值: $(awk -F, 'NR>1 && $17>max{max=$17} END{print max}' "$LOG_FILE" 2>/dev/null || echo "无数据")

--------------------------------------------------------------------------------
稳定性
--------------------------------------------------------------------------------
ANR 次数: $(awk -F, 'NR>1{sum+=$18}END{print sum}' "$LOG_FILE" 2>/dev/null || echo "无数据")
崩溃次数: $(awk -F, 'NR>1{sum+=$19}END{print sum}' "$LOG_FILE" 2>/dev/null || echo "无数据")

================================================================================
数据文件: $LOG_FILE
告警日志: $ALERT_LOG
================================================================================
EOF
    
    echo ""
    echo "=========================================="
    echo "摘要报告已保存: $SUMMARY_FILE"
    echo "详细数据已保存: $LOG_FILE"
    if [ "$alert_count" -gt 0 ]; then
        echo "告警日志已保存: $ALERT_LOG"
    fi
    echo "=========================================="
    
    # 显示摘要
    cat "$SUMMARY_FILE"
}

# ============================================================================
# 清理函数
# ============================================================================

cleanup() {
    echo ""
    echo ""
    log_info "收到中断信号，正在生成最终报告..."
    
    if [ -f "$LOG_FILE" ] && [ -s "$LOG_FILE" ]; then
        local sample_count=$(wc -l < "$LOG_FILE")
        sample_count=$((sample_count - 1))  # 减去表头
        
        local alert_count=0
        if [ -f "$ALERT_LOG" ]; then
            alert_count=$(grep -c "WARNING\|CRITICAL" "$ALERT_LOG" 2>/dev/null || echo 0)
        fi
        
        generate_summary "$sample_count" "$alert_count"
    fi
    
    exit 0
}

# 捕获中断信号
trap cleanup SIGINT SIGTERM

# ============================================================================
# 主入口
# ============================================================================

main() {
    init
    monitor_loop
}

main "$@"
