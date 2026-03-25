#!/bin/bash
# ============================================================================
# 龙虾项目 - Launcher 权限自动授予脚本 (Android 14)
# ============================================================================
# 目的: APK 安装后自动通过 ADB 获得必要的 Launcher 权限
#       无需用户手动在系统菜单中翻找
# 适用: Android 14 (API 34) / Pixel 6
# 日期: 2026-03-08
# ============================================================================

set -e

# 配置
LAUNCHER_PACKAGE="${LAUNCHER_PACKAGE:-com.lobster.shell}"
DEVICE_SERIAL="${DEVICE_SERIAL:-}"
ADB="adb ${DEVICE_SERIAL:+-s $DEVICE_SERIAL}"

# 颜色输出
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

log_info() { echo -e "${BLUE}[INFO]${NC} $1"; }
log_success() { echo -e "${GREEN}[✓]${NC} $1"; }
log_warn() { echo -e "${YELLOW}[!]${NC} $1"; }
log_error() { echo -e "${RED}[✗]${NC} $1"; }

# ============================================================================
# 前置检查
# ============================================================================

check_device() {
    log_info "检查设备连接..."
    if ! $ADB get-state &>/dev/null; then
        log_error "设备未连接，请检查 ADB"
        exit 1
    fi
    
    DEVICE_MODEL=$($ADB shell getprop ro.product.model | tr -d '\r')
    ANDROID_VERSION=$($ADB shell getprop ro.build.version.release | tr -d '\r')
    SDK_VERSION=$($ADB shell getprop ro.build.version.sdk | tr -d '\r')
    
    log_success "设备已连接: $DEVICE_MODEL (Android $ANDROID_VERSION, SDK $SDK_VERSION)"
    
    if [ "$SDK_VERSION" -lt 29 ]; then
        log_error "需要 Android 10 (API 29) 或更高版本"
        exit 1
    fi
}

check_launcher_installed() {
    log_info "检查 Launcher 是否已安装..."
    if $ADB shell pm list packages | grep -q "$LAUNCHER_PACKAGE"; then
        VERSION=$($ADB shell dumpsys package $LAUNCHER_PACKAGE | grep versionName | head -1 | cut -d= -f2)
        log_success "Launcher 已安装: $LAUNCHER_PACKAGE (v$VERSION)"
    else
        log_error "Launcher 未安装: $LAUNCHER_PACKAGE"
        log_info "请先安装 APK: adb install lobster-shell.apk"
        exit 1
    fi
}

# ============================================================================
# 核心权限授予函数
# ============================================================================

# 设置默认 Launcher (HOME 角色)
set_default_launcher() {
    log_info "设置默认 Launcher (HOME 角色)..."
    
    # Android 14: 使用 cmd role 命令
    # 方法1: 直接添加角色持有者 (需要 root 或特权)
    if $ADB shell cmd role add-role-holder android.app.role.role.home $LAUNCHER_PACKAGE 2>/dev/null; then
        log_success "已通过 cmd role 设置默认 Launcher"
        return 0
    fi
    
    # 方法2: 使用权限管理器 (需要 root)
    if $ADB shell "su -c 'pm set-home-activity $LAUNCHER_PACKAGE/$LAUNCHER_PACKAGE.HomeActivity'" 2>/dev/null; then
        log_success "已通过 root 权限设置默认 Launcher"
        return 0
    fi
    
    # 方法3: 模拟用户选择 (非 root 设备)
    log_warn "无法自动设置默认 Launcher (需要 root 或特权)"
    log_info "请手动设置: 设置 > 应用 > 默认应用 > 主屏幕应用"
    
    # 尝试触发默认应用选择器
    $ADB shell am start -a android.settings.SET_DEFAULT_BROWSER 2>/dev/null || true
    $ADB shell am start -a android.settings.HOME_SETTINGS 2>/dev/null || true
    
    return 1
}

# 授予运行时权限
grant_runtime_permissions() {
    log_info "授予运行时权限..."
    
    # Android 14 核心权限列表
    local permissions=(
        # 语音交互必需
        "android.permission.RECORD_AUDIO"           # 录音 (语音识别)
        "android.permission.INTERNET"               # 网络访问 (AI 服务)
        
        # 系统状态访问
        "android.permission.ACCESS_NETWORK_STATE"   # 网络状态
        "android.permission.ACCESS_WIFI_STATE"      # WiFi 状态
        "android.permission.BLUETOOTH"              # 蓝牙状态
        "android.permission.BLUETOOTH_CONNECT"      # 蓝牙连接 (Android 12+)
        
        # 通知与提醒
        "android.permission.POST_NOTIFICATIONS"     # 发送通知 (Android 13+)
        "android.permission.VIBRATE"                # 震动反馈
        "android.permission.RECEIVE_BOOT_COMPLETED" # 开机自启动
        
        # 存储访问 (如需要)
        "android.permission.READ_EXTERNAL_STORAGE"  # 读取存储
        "android.permission.WRITE_EXTERNAL_STORAGE" # 写入存储
        
        # 设备信息
        "android.permission.READ_PHONE_STATE"       # 设备信息 (可选)
        
        # 位置 (可选，用于天气等 Skills)
        "android.permission.ACCESS_COARSE_LOCATION"
        "android.permission.ACCESS_FINE_LOCATION"
        
        # 相机 (可选，用于拍照 Skills)
        "android.permission.CAMERA"
        
        # 联系人 (可选)
        "android.permission.READ_CONTACTS"
        "android.permission.WRITE_CONTACTS"
        
        # 日历 (可选)
        "android.permission.READ_CALENDAR"
        "android.permission.WRITE_CALENDAR"
    )
    
    local success_count=0
    local fail_count=0
    
    for perm in "${permissions[@]}"; do
        if $ADB shell pm grant $LAUNCHER_PACKAGE $perm 2>/dev/null; then
            ((success_count++))
        else
            # 某些权限可能不存在于 APK manifest 中，这是正常的
            ((fail_count++))
        fi
    done
    
    log_success "已尝试授予 ${#permissions[@]} 个权限 (成功: $success_count, 跳过: $fail_count)"
}

# 授予 App Op 权限 (Android 特殊权限)
grant_app_ops() {
    log_info "授予 App Ops 权限..."
    
    # Android 14 的特殊操作权限
    local app_ops=(
        "TOAST_WINDOW"           # Toast 显示
        "SYSTEM_ALERT_WINDOW"    # 悬浮窗 (可选)
        "FOREGROUND_SERVICE"     # 前台服务
        "FOREGROUND_SERVICE_MICROPHONE"  # 麦克风前台服务 (Android 14)
        "FOREGROUND_SERVICE_LOCATION"    # 位置前台服务
        "FOREGROUND_SERVICE_CAMERA"      # 相机前台服务
        "FOREGROUND_SERVICE_DATA_SYNC"   # 数据同步前台服务
    )
    
    for op in "${app_ops[@]}"; do
        $ADB shell cmd appops set $LAUNCHER_PACKAGE $op allow 2>/dev/null || true
    done
    
    log_success "已授予 App Ops 权限"
}

# 配置电池优化豁免 (防止后台被杀)
configure_battery_optimization() {
    log_info "配置电池优化豁免..."
    
    # 添加到电池优化白名单
    if $ADB shell dumpsys deviceidle whitelist +$LAUNCHER_PACKAGE 2>/dev/null; then
        log_success "已添加到电池优化白名单"
    else
        log_warn "无法自动添加电池优化白名单 (需要 root)"
        log_info "请手动设置: 设置 > 应用 > $LAUNCHER_PACKAGE > 电池 > 无限制"
    fi
}

# 设置进程优先级相关
configure_process_priority() {
    log_info "配置进程优先级..."
    
    # 设置持久化属性 (需要 root 或特权)
    $ADB shell "setprop persist.launcher.always_on 1" 2>/dev/null || true
    
    # 禁止系统杀死 Launcher (需要 root)
    $ADB shell "su -c 'echo -17 > /proc/\$(pidof $LAUNCHER_PACKAGE)/oom_adj'" 2>/dev/null || true
    
    log_success "已尝试配置进程优先级"
}

# 授予通知监听权限 (如需要)
grant_notification_listener() {
    log_info "检查通知监听权限..."
    
    # 通知监听服务需要用户在系统设置中手动授权
    if $ADB shell settings get secure enabled_notification_listeners | grep -q "$LAUNCHER_PACKAGE"; then
        log_success "通知监听权限已授予"
    else
        log_warn "通知监听权限需手动授权"
        log_info "请手动设置: 设置 > 应用 > 特殊应用权限 > 通知访问权限"
        
        # 打开通知监听设置页面
        $ADB shell am start -a android.settings.ACTION_NOTIFICATION_LISTENER_SETTINGS
    fi
}

# 授予辅助功能服务权限 (如需要)
grant_accessibility_service() {
    log_info "检查辅助功能服务..."
    
    # 辅助功能服务需要用户手动在设置中开启
    if $ADB shell settings get secure enabled_accessibility_services | grep -q "$LAUNCHER_PACKAGE"; then
        log_success "辅助功能服务已启用"
    else
        log_warn "辅助功能服务需手动启用"
        log_info "请手动设置: 设置 > 辅助功能 > 已安装的服务"
        
        # 打开辅助功能设置页面
        $ADB shell am start -a android.settings.ACCESSIBILITY_SETTINGS
    fi
}

# ============================================================================
# Android 14 特定配置
# ============================================================================

configure_android_14_specifics() {
    log_info "配置 Android 14 特定权限..."
    
    # Android 14 (API 34) 新增的权限要求
    
    # 1. 照片和视频的部分访问权限 (Photo Picker)
    $ADB shell pm grant $LAUNCHER_PACKAGE android.permission.READ_MEDIA_IMAGES 2>/dev/null || true
    $ADB shell pm grant $LAUNCHER_PACKAGE android.permission.READ_MEDIA_VIDEO 2>/dev/null || true
    $ADB shell pm grant $LAUNCHER_PACKAGE android.permission.READ_MEDIA_AUDIO 2>/dev/null || true
    
    # 2. 前台服务类型 (已在 App Ops 中处理)
    
    # 3. 精确闹钟权限 (如需要定时任务)
    $ADB shell pm grant $LAUNCHER_PACKAGE android.permission.SCHEDULE_EXACT_ALARM 2>/dev/null || true
    $ADB shell pm grant $LAUNCHER_PACKAGE android.permission.USE_EXACT_ALARM 2>/dev/null || true
    
    log_success "已配置 Android 14 特定权限"
}

# ============================================================================
# 验证函数
# ============================================================================

verify_permissions() {
    log_info "验证权限状态..."
    
    echo ""
    echo "=========================================="
    echo "权限状态报告"
    echo "=========================================="
    
    # 检查运行时权限
    echo ""
    echo "[运行时权限]"
    $ADB shell dumpsys package $LAUNCHER_PACKAGE | grep -A 100 "requested permissions:" | grep -A 100 "install permissions:" | head -50
    
    # 检查 HOME 角色
    echo ""
    echo "[默认 Launcher]"
    local home_holder=$($ADB shell cmd role get-role-holder android.app.role.role.home 2>/dev/null | tr -d '\r')
    if [ "$home_holder" = "$LAUNCHER_PACKAGE" ]; then
        log_success "已是默认 Launcher: $LAUNCHER_PACKAGE"
    else
        log_warn "当前默认 Launcher: ${home_holder:-无}"
    fi
    
    # 检查电池优化状态
    echo ""
    echo "[电池优化状态]"
    if $ADB shell dumpsys deviceidle whitelist | grep -q $LAUNCHER_PACKAGE; then
        log_success "已在电池优化白名单中"
    else
        log_warn "不在电池优化白名单中"
    fi
    
    # 检查前台进程状态
    echo ""
    echo "[进程状态]"
    local pid=$($ADB shell pidof $LAUNCHER_PACKAGE 2>/dev/null | tr -d '\r')
    if [ -n "$pid" ]; then
        log_success "进程运行中 (PID: $pid)"
        $ADB shell ps -p $pid -o NAME,RSIZE,PCPU,PMEM 2>/dev/null || true
    else
        log_warn "进程未运行"
    fi
    
    echo ""
    echo "=========================================="
}

# ============================================================================
# 主流程
# ============================================================================

main() {
    echo ""
    echo "╔═══════════════════════════════════════════════════════════════╗"
    echo "║  🦞 龙虾项目 - Launcher 权限自动配置脚本 (Android 14)           ║"
    echo "╚═══════════════════════════════════════════════════════════════╝"
    echo ""
    
    check_device
    check_launcher_installed
    
    echo ""
    log_info "开始配置权限..."
    echo ""
    
    # 核心权限授予
    grant_runtime_permissions
    grant_app_ops
    configure_android_14_specifics
    
    # 系统级配置
    set_default_launcher
    configure_battery_optimization
    configure_process_priority
    
    # 可选服务权限
    grant_notification_listener
    grant_accessibility_service
    
    echo ""
    # 验证
    verify_permissions
    
    echo ""
    log_info "权限配置完成！"
    echo ""
    
    # 提示需要手动完成的步骤
    echo "📋 需要手动完成的步骤:"
    echo "   1. 设置默认 Launcher (如未自动完成)"
    echo "   2. 启用通知监听服务 (如需要)"
    echo "   3. 启用辅助功能服务 (如需要)"
    echo "   4. 设置电池优化豁免 (如未自动完成)"
    echo ""
    echo "🚀 快捷方式:"
    echo "   打开默认应用设置: adb shell am start -a android.settings.HOME_SETTINGS"
    echo "   打开应用详情页:     adb shell am start -a android.settings.APPLICATION_DETAILS_SETTINGS -d package:$LAUNCHER_PACKAGE"
    echo ""
}

# 执行
main "$@"
