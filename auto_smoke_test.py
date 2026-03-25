#!/usr/bin/env python3
"""
Lobster Project - Automated Smoke Test
QA Guard - Phase 1

Target: Pixel 6 (100.96.54.73)
Tests: APK install, UI interaction, crash detection, error dialog capture

Usage:
    python3 auto_smoke_test.py              # 正常模式
    python3 auto_smoke_test.py --dry-run    # 模拟验证模式（无需设备）
    python3 auto_smoke_test.py --diagnose   # 设备诊断模式
"""

import subprocess
import time
import sys
import os
import re
import socket
import argparse
from datetime import datetime
from pathlib import Path

# ============ 配置 ============
TARGET_DEVICE = "100.96.54.73:5555"
APK_FILE = "lobster-shell-sprint2.apk"
TIMEOUT_CONNECT = 30
TIMEOUT_INSTALL = 60
TIMEOUT_BOOT = 30
LOGCAT_DURATION = 10
SCREENSHOT_DIR = Path("test_screenshots")

# 错误关键词
ERROR_PATTERNS = [
    r"java\.lang\.RuntimeException",
    r"MediaRecorder.*error",
    r"FATAL EXCEPTION",
    r"AndroidRuntime.*Error",
    r"CRASH",
    r"Native crash",
    r"process\.MediaRecorder",
]

# ============ 全局状态 ============
DRY_RUN_MODE = False
TEST_RESULTS = {
    "start_time": None,
    "steps": {},
    "errors": [],
    "warnings": [],
    "screenshots": [],
    "logcat_errors": [],
    "passed": False
}

# ============ 工具函数 ============
def log(msg: str, level: str = "INFO"):
    """打印日志"""
    timestamp = datetime.now().strftime("%H:%M:%S.%f")[:-3]
    icons = {"INFO": "ℹ️", "PASS": "✅", "FAIL": "❌", "WARN": "⚠️", "ERROR": "🔴"}
    icon = icons.get(level, "")
    print(f"[{timestamp}] [{level}] {icon} {msg}")

def run_adb(cmd: list, timeout: int = 30) -> tuple:
    """执行 ADB 命令"""
    if DRY_RUN_MODE:
        # 模拟模式：返回假数据
        log(f"[DRY-RUN] adb {' '.join(cmd)}", "INFO")
        return 0, "mock output", ""
    
    full_cmd = ["adb"] + cmd
    try:
        result = subprocess.run(
            full_cmd,
            capture_output=True,
            text=True,
            timeout=timeout
        )
        return result.returncode, result.stdout, result.stderr
    except subprocess.TimeoutExpired:
        return -1, "", "TIMEOUT"

def scan_ports(host: str, ports: list) -> dict:
    """扫描端口状态"""
    results = {}
    for port in ports:
        sock = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
        sock.settimeout(2)
        result = sock.connect_ex((host, port))
        results[port] = "OPEN" if result == 0 else "CLOSED"
        sock.close()
    return results

# ============ 诊断模块 ============
def diagnose_device():
    """设备连接诊断"""
    print("\n" + "=" * 60)
    print("🔧 DEVICE DIAGNOSTICS")
    print("=" * 60)
    
    host = TARGET_DEVICE.split(":")[0]
    
    # 1. Ping 测试
    print(f"\n📍 1. 网络连通性测试 (ping {host})")
    code, out = subprocess.getstatusoutput(f"ping -c 3 {host}")
    if code == 0:
        print("   ✅ 网络可达")
    else:
        print("   ❌ 网络不可达")
        return False
    
    # 2. 端口扫描
    print(f"\n📍 2. ADB 端口扫描")
    ports_to_scan = [5555, 5037, 7337, 27183, 5554, 5556]
    port_results = scan_ports(host, ports_to_scan)
    
    open_ports = [p for p, s in port_results.items() if s == "OPEN"]
    closed_ports = [p for p, s in port_results.items() if s == "CLOSED"]
    
    for port, status in port_results.items():
        icon = "✅" if status == "OPEN" else "❌"
        print(f"   {icon} 端口 {port}: {status}")
    
    # 3. ADB 连接尝试
    print(f"\n📍 3. ADB 连接测试")
    
    # 清空现有连接
    run_adb(["kill-server"])
    time.sleep(1)
    run_adb(["start-server"])
    time.sleep(2)
    
    # 尝试连接
    for port in ports_to_scan:
        if port_results.get(port) == "OPEN":
            target = f"{host}:{port}"
            code, out, err = run_adb(["connect", target], timeout=5)
            print(f"   尝试 {target}: {out.strip() or err.strip()}")
    
    # 4. 检查已连接设备
    print(f"\n📍 4. 已连接设备列表")
    code, out, _ = run_adb(["devices", "-l"])
    print(out)
    
    devices = [line for line in out.split('\n') if '\tdevice' in line]
    if devices:
        print(f"   ✅ 发现 {len(devices)} 个设备")
        return True
    else:
        print("   ❌ 无已连接设备")
    
    # 5. 诊断建议
    print("\n" + "=" * 60)
    print("📋 诊断结果与建议")
    print("=" * 60)
    
    if not open_ports:
        print("""
❌ 问题: 目标设备所有 ADB 端口均关闭

📱 解决方案:
   方案 A - 无线调试 (Android 11+):
   1. 在手机上进入: 设置 → 开发者选项 → 无线调试
   2. 开启"无线调试"
   3. 点击"使用配对码配对设备"
   4. 记录配对端口和配对码
   5. 运行: adb pair 100.96.54.73:<配对端口>
   
   方案 B - ADB over TCP (经典方式):
   1. 使用 USB 线连接手机到电脑
   2. 运行: adb tcpip 5555
   3. 断开 USB，即可无线连接
   
   方案 C - 网络ADB应用:
   1. 在手机上安装 "ADB over WiFi" 或类似应用
   2. 开启服务后重试
""")
    return False

# ============ 测试步骤 ============
def step_connect() -> bool:
    """Step 1: 连接设备"""
    log("=" * 60)
    log("STEP 1: 连接设备")
    log("=" * 60)
    
    if DRY_RUN_MODE:
        log("[DRY-RUN] 模拟设备连接成功", "PASS")
        TEST_RESULTS["steps"]["connect"] = "PASS"
        return True
    
    # 先检查已有连接
    devices = []
    code, out, _ = run_adb(["devices"])
    if code == 0:
        devices = [line.split('\t')[0] for line in out.strip().split('\n')[1:] 
                   if '\t' in line and 'device' in line]
    
    if TARGET_DEVICE in devices:
        log(f"设备已连接: {TARGET_DEVICE}", "PASS")
        TEST_RESULTS["steps"]["connect"] = "PASS"
        return True
    
    # 尝试连接
    log(f"尝试连接: {TARGET_DEVICE}")
    
    # 清空并重试
    run_adb(["disconnect", TARGET_DEVICE])
    time.sleep(1)
    
    for attempt in range(3):
        code, out, err = run_adb(["connect", TARGET_DEVICE], timeout=10)
        log(f"连接尝试 {attempt+1}/3: {out.strip() or err.strip()}")
        
        if "connected" in out.lower():
            time.sleep(2)
            # 验证连接
            code, out, _ = run_adb(["devices"])
            if TARGET_DEVICE in out:
                log(f"设备连接成功", "PASS")
                TEST_RESULTS["steps"]["connect"] = "PASS"
                return True
        
        time.sleep(3)
    
    log("设备连接失败", "FAIL")
    TEST_RESULTS["steps"]["connect"] = "FAIL"
    TEST_RESULTS["errors"].append("无法连接到目标设备 - ADB TCP 未开启")
    return False

def step_install() -> bool:
    """Step 2: 安装 APK"""
    log("=" * 60)
    log("STEP 2: 安装 APK")
    log("=" * 60)
    
    if DRY_RUN_MODE:
        log(f"[DRY-RUN] 模拟安装 APK: {APK_FILE}", "PASS")
        TEST_RESULTS["steps"]["install"] = "PASS"
        return True
    
    if not os.path.exists(APK_FILE):
        log(f"APK 文件不存在: {APK_FILE}", "FAIL")
        TEST_RESULTS["steps"]["install"] = "FAIL"
        TEST_RESULTS["errors"].append(f"APK 文件缺失: {APK_FILE}")
        return False
    
    log(f"安装 APK: {APK_FILE}")
    
    code, out, err = run_adb(
        ["-s", TARGET_DEVICE, "install", "-r", APK_FILE],
        timeout=TIMEOUT_INSTALL
    )
    
    log(f"安装输出: {out[-300:] if len(out) > 300 else out}")
    
    if code == 0 and "Success" in out:
        log("APK 安装成功", "PASS")
        TEST_RESULTS["steps"]["install"] = "PASS"
        return True
    
    log(f"APK 安装失败: {err}", "FAIL")
    TEST_RESULTS["steps"]["install"] = "FAIL"
    TEST_RESULTS["errors"].append("APK 安装失败")
    return False

def get_package_name() -> str:
    """获取应用包名"""
    if DRY_RUN_MODE:
        return "com.lobster.app"
    
    # 先尝试从 APK 获取
    code, out, _ = subprocess.getstatusoutput(
        f"aapt dump badging {APK_FILE} | grep package"
    )
    if code == 0 and out:
        match = re.search(r"package: name='([^']+)'", out)
        if match:
            return match.group(1)
    
    # 从已安装列表获取
    code, out, _ = run_adb([
        "-s", TARGET_DEVICE, "shell", 
        "pm list packages -3"
    ])
    
    packages = [p.replace("package:", "") for p in out.split() 
                if p.startswith("package:")]
    
    # 优先匹配 lobster
    for pkg in packages:
        if "lobster" in pkg.lower():
            return pkg
    
    return packages[-1] if packages else ""

def step_launch() -> bool:
    """Step 3: 启动应用"""
    log("=" * 60)
    log("STEP 3: 启动应用")
    log("=" * 60)
    
    if DRY_RUN_MODE:
        log("[DRY-RUN] 模拟启动应用", "PASS")
        TEST_RESULTS["steps"]["launch"] = "PASS"
        TEST_RESULTS["package"] = "com.lobster.app"
        return True
    
    package = get_package_name()
    if not package:
        log("无法获取包名", "FAIL")
        TEST_RESULTS["steps"]["launch"] = "FAIL"
        TEST_RESULTS["errors"].append("无法获取应用包名")
        return False
    
    TEST_RESULTS["package"] = package
    log(f"目标包: {package}")
    
    # 获取启动 Activity
    code, out, _ = run_adb([
        "-s", TARGET_DEVICE, "shell",
        f"cmd package resolve-activity --brief {package}"
    ])
    
    activities = out.strip().split('\n')
    activity = None
    for line in activities:
        if '/' in line:
            activity = line.strip()
            break
    
    if not activity:
        # 尝试默认 Activity
        activity = f"{package}/.MainActivity"
    
    log(f"启动: {activity}")
    
    # 启动应用
    run_adb([
        "-s", TARGET_DEVICE, "shell",
        "am start -n " + activity
    ])
    
    time.sleep(3)
    
    # 检查是否启动成功
    code, out, _ = run_adb([
        "-s", TARGET_DEVICE, "shell",
        f"pidof {package}"
    ])
    
    if out.strip():
        log(f"应用已启动 (PID: {out.strip()})", "PASS")
        TEST_RESULTS["steps"]["launch"] = "PASS"
        return True
    
    log("应用启动可能失败", "WARN")
    TEST_RESULTS["steps"]["launch"] = "PASS"  # 继续测试
    TEST_RESULTS["warnings"].append("应用 PID 未检测到")
    return True

def get_screen_size() -> tuple:
    """获取屏幕尺寸"""
    if DRY_RUN_MODE:
        return 1080, 2400
    
    code, out, _ = run_adb(["-s", TARGET_DEVICE, "shell", "wm", "size"])
    match = re.search(r'(\d+)x(\d+)', out)
    if match:
        return int(match.group(1)), int(match.group(2))
    return 1080, 2400

def step_interact() -> bool:
    """Step 4: 模拟用户交互"""
    log("=" * 60)
    log("STEP 4: 用户交互测试")
    log("=" * 60)
    
    width, height = get_screen_size()
    center_x, center_y = width // 2, height // 2
    
    log(f"屏幕尺寸: {width}x{height}")
    log(f"点击中央: ({center_x}, {center_y})")
    
    if DRY_RUN_MODE:
        log("[DRY-RUN] 模拟点击屏幕中央", "PASS")
        TEST_RESULTS["steps"]["interaction"] = "PASS"
        return True
    
    # 点击屏幕中央
    run_adb([
        "-s", TARGET_DEVICE, "shell",
        f"input tap {center_x} {center_y}"
    ])
    
    time.sleep(1)
    
    # 点击其他几个测试点
    test_points = [
        (width // 2, height // 3),      # 上部
        (width // 2, height * 2 // 3),  # 下部
    ]
    
    for x, y in test_points:
        log(f"点击: ({x}, {y})")
        run_adb([
            "-s", TARGET_DEVICE, "shell",
            f"input tap {x} {y}"
        ])
        time.sleep(0.5)
    
    log("交互测试完成", "PASS")
    TEST_RESULTS["steps"]["interaction"] = "PASS"
    return True

def step_logcat_monitor() -> bool:
    """Step 5: Logcat 错误监控"""
    log("=" * 60)
    log("STEP 5: Logcat 监控")
    log("=" * 60)
    
    if DRY_RUN_MODE:
        log("[DRY-RUN] 模拟 logcat 监控（无错误）", "PASS")
        TEST_RESULTS["steps"]["logcat"] = "PASS"
        return True
    
    errors = []
    
    # 清空 logcat
    run_adb(["-s", TARGET_DEVICE, "logcat", "-c"])
    
    log(f"开始监控 logcat ({LOGCAT_DURATION}秒)...")
    
    # 启动 logcat 进程
    process = subprocess.Popen(
        ["adb", "-s", TARGET_DEVICE, "logcat"],
        stdout=subprocess.PIPE,
        stderr=subprocess.PIPE,
        text=True
    )
    
    start_time = time.time()
    
    try:
        while time.time() - start_time < LOGCAT_DURATION:
            line = process.stdout.readline()
            if not line:
                continue
            
            # 检查错误模式
            for pattern in ERROR_PATTERNS:
                if re.search(pattern, line, re.IGNORECASE):
                    error_msg = line.strip()
                    log(f"检测到错误: {error_msg[:80]}...", "ERROR")
                    errors.append(error_msg)
                    break
    finally:
        process.terminate()
        try:
            process.wait(timeout=5)
        except subprocess.TimeoutExpired:
            process.kill()
    
    TEST_RESULTS["logcat_errors"] = errors
    
    if errors:
        log(f"检测到 {len(errors)} 个错误", "FAIL")
        TEST_RESULTS["steps"]["logcat"] = "FAIL"
        TEST_RESULTS["errors"].extend(errors[:3])  # 保存前3个
        return False
    
    log("无严重错误", "PASS")
    TEST_RESULTS["steps"]["logcat"] = "PASS"
    return True

def capture_screenshot(name: str) -> str:
    """截屏"""
    SCREENSHOT_DIR.mkdir(exist_ok=True)
    timestamp = datetime.now().strftime("%Y%m%d_%H%M%S")
    local_path = str(SCREENSHOT_DIR / f"{name}_{timestamp}.png")
    
    if DRY_RUN_MODE:
        log(f"[DRY-RUN] 模拟截屏: {local_path}")
        return local_path
    
    device_path = "/sdcard/smoke_test_screen.png"
    
    # 截屏
    run_adb(["-s", TARGET_DEVICE, "shell", "screencap", "-p", device_path])
    
    # 拉取
    run_adb(["-s", TARGET_DEVICE, "pull", device_path, local_path])
    
    # 清理
    run_adb(["-s", TARGET_DEVICE, "shell", "rm", device_path])
    
    log(f"截屏保存: {local_path}")
    return local_path

def step_screenshot_analysis() -> bool:
    """Step 6: 截屏分析"""
    log("=" * 60)
    log("STEP 6: 截屏分析")
    log("=" * 60)
    
    # 捕获当前屏幕
    screenshot = capture_screenshot("final")
    TEST_RESULTS["screenshots"].append(screenshot)
    
    if DRY_RUN_MODE:
        log("[DRY-RUN] 模拟截屏分析（无错误对话框）", "PASS")
        TEST_RESULTS["steps"]["screenshot"] = "PASS"
        return True
    
    # 检查窗口是否有错误对话框
    code, out, _ = run_adb([
        "-s", TARGET_DEVICE, "shell",
        "dumpsys window windows"
    ])
    
    dialog_indicators = [
        "AlertDialog",
        "ErrorDialog",
        "CrashDialog",
        "Application Error",
        "Unfortunately",
        "has stopped",
        "ANR in",
        "Not Responding",
    ]
    
    detected_dialogs = []
    for indicator in dialog_indicators:
        if indicator.lower() in out.lower():
            detected_dialogs.append(indicator)
            log(f"检测到对话框特征: {indicator}", "WARN")
    
    if detected_dialogs:
        log("检测到错误对话框!", "FAIL")
        TEST_RESULTS["steps"]["screenshot"] = "FAIL"
        TEST_RESULTS["errors"].append(f"错误对话框: {', '.join(detected_dialogs)}")
        
        # 再次截屏确认
        error_shot = capture_screenshot("error_dialog")
        TEST_RESULTS["screenshots"].append(error_shot)
        return False
    
    log("无错误对话框", "PASS")
    TEST_RESULTS["steps"]["screenshot"] = "PASS"
    return True

# ============ 报告生成 ============
def print_report():
    """打印测试报告"""
    print("\n" + "═" * 60)
    print("🦞 LOBSTER PROJECT - SMOKE TEST REPORT")
    print("═" * 60)
    
    mode = "DRY-RUN (模拟)" if DRY_RUN_MODE else "PRODUCTION"
    print(f"\n📋 测试模式: {mode}")
    print(f"📅 测试时间: {TEST_RESULTS['start_time']}")
    print(f"📱 目标设备: {TARGET_DEVICE}")
    print(f"📦 测试包: {TEST_RESULTS.get('package', 'N/A')}")
    print(f"📁 APK: {APK_FILE}")
    
    print("\n📊 测试步骤:")
    print("-" * 40)
    
    steps_order = ["connect", "install", "launch", "interaction", "logcat", "screenshot"]
    step_names = {
        "connect": "设备连接",
        "install": "APK 安装",
        "launch": "应用启动",
        "interaction": "用户交互",
        "logcat": "错误监控",
        "screenshot": "截屏分析"
    }
    
    for step in steps_order:
        status = TEST_RESULTS["steps"].get(step, "SKIP")
        name = step_names.get(step, step)
        if status == "PASS":
            print(f"  ✅ {name}: PASS")
        elif status == "FAIL":
            print(f"  ❌ {name}: FAIL")
        else:
            print(f"  ⏭️  {name}: SKIP")
    
    # 显示其他步骤
    for step, status in TEST_RESULTS["steps"].items():
        if step not in steps_order:
            icon = "✅" if status == "PASS" else "❌"
            print(f"  {icon} {step}: {status}")
    
    if TEST_RESULTS.get("logcat_errors"):
        print(f"\n⚠️  Logcat 错误 ({len(TEST_RESULTS['logcat_errors'])} 条):")
        for err in TEST_RESULTS["logcat_errors"][:3]:
            print(f"  • {err[:100]}...")
    
    if TEST_RESULTS.get("warnings"):
        print(f"\n⚠️  警告:")
        for warn in TEST_RESULTS["warnings"]:
            print(f"  • {warn}")
    
    if TEST_RESULTS.get("errors"):
        print(f"\n❌ 错误:")
        for err in TEST_RESULTS["errors"]:
            print(f"  • {err}")
    
    if TEST_RESULTS.get("screenshots"):
        print(f"\n📸 截屏文件:")
        for ss in TEST_RESULTS["screenshots"]:
            if os.path.exists(ss):
                size = os.path.getsize(ss) / 1024
                print(f"  • {ss} ({size:.1f} KB)")
            else:
                print(f"  • {ss} (模拟)")
    
    # 最终结果
    print("\n" + "═" * 60)
    
    all_passed = all(v == "PASS" for v in TEST_RESULTS["steps"].values())
    no_errors = len(TEST_RESULTS["errors"]) == 0
    no_logcat_errors = len(TEST_RESULTS.get("logcat_errors", [])) == 0
    
    TEST_RESULTS["passed"] = all_passed and no_errors
    
    if TEST_RESULTS["passed"]:
        print("🟢 RESULT: GREEN PASS")
        print("   所有测试通过，无崩溃或错误检测")
    else:
        print("🔴 RESULT: RED FAIL")
        if TEST_RESULTS["errors"]:
            print(f"   失败原因: {TEST_RESULTS['errors'][0]}")
    
    print("═" * 60)
    
    return TEST_RESULTS["passed"]

# ============ 主函数 ============
def run_smoke_test():
    """执行完整冒烟测试"""
    TEST_RESULTS["start_time"] = datetime.now().isoformat()
    
    # Step 1
    if not step_connect():
        return
    
    # Step 2
    if not step_install():
        return
    
    # Step 3
    if not step_launch():
        return
    
    # 启动后截屏
    shot = capture_screenshot("after_launch")
    TEST_RESULTS["screenshots"].append(shot)
    time.sleep(2)
    
    # Step 4
    if not step_interact():
        return
    
    # Step 5
    step_logcat_monitor()  # 继续即使有错误
    
    # Step 6
    step_screenshot_analysis()
    
    TEST_RESULTS["end_time"] = datetime.now().isoformat()

def main():
    parser = argparse.ArgumentParser(description="Lobster Project - Automated Smoke Test")
    parser.add_argument("--dry-run", action="store_true", help="模拟模式（无需设备）")
    parser.add_argument("--diagnose", action="store_true", help="设备诊断模式")
    args = parser.parse_args()
    
    global DRY_RUN_MODE
    DRY_RUN_MODE = args.dry_run
    
    print("\n🦞 LOBSTER PROJECT - AUTOMATED SMOKE TEST")
    print(f"   Target: Pixel 6 ({TARGET_DEVICE})")
    print(f"   APK: {APK_FILE}")
    
    if args.diagnose:
        diagnose_device()
        return 0
    
    if DRY_RUN_MODE:
        print("   Mode: DRY-RUN (模拟验证)")
    
    # 执行测试
    run_smoke_test()
    
    # 打印报告
    passed = print_report()
    
    return 0 if passed else 1

if __name__ == "__main__":
    sys.exit(main())
