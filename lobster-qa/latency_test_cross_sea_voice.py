#!/usr/bin/env python3
"""
龙虾项目 - 跨海对话延迟测试脚本
QA Agent - Sprint 3

测试目标：测量全链路延迟
流程：[手机松手] -> [文件到新加坡] -> [转文字完成] -> [卡片显示在手机]
红线：全链路延迟必须控制在 3 秒以内

Usage:
    python3 latency_test_cross_sea_voice.py
    python3 latency_test_cross_sea_voice.py --iterations 10
    python3 latency_test_cross_sea_voice.py --diagnose
"""

import subprocess
import time
import sys
import os
import json
import argparse
from datetime import datetime
from pathlib import Path

# ============ 配置 ============
PIXEL_6_IP = "100.96.54.73"
PIXEL_6_ADB_PORT = 5555
SINGAPORE_IP = "100.117.246.87"  # Tailscale IP
MACBOOK_IP = "100.111.202.30"

# 测试音频文件
TEST_AUDIO_LOCAL = "/root/.openclaw/workspace/received_voice.m4a"
TEST_AUDIO_DEVICE = "/sdcard/lobster_test_audio.m4a"
TEST_AUDIO_SINGAPORE = "/tmp/lobster_voice_test.m4a"

# 红线标准
MAX_LATENCY_MS = 3000  # 3秒红线

# 结果文件
RESULTS_DIR = Path("/tmp/lobster_latency_test")
RESULTS_FILE = RESULTS_DIR / f"latency_report_{datetime.now().strftime('%Y%m%d_%H%M%S')}.json"

# ============ 工具函数 ============
def log(msg: str, level: str = "INFO"):
    """打印带时间戳的日志"""
    timestamp = datetime.now().strftime("%H:%M:%S.%f")[:-3]
    icons = {"INFO": "ℹ️", "PASS": "✅", "FAIL": "❌", "WARN": "⚠️", "METRIC": "📊"}
    icon = icons.get(level, "")
    print(f"[{timestamp}] [{level}] {icon} {msg}")

def run_cmd(cmd: list, timeout: int = 30) -> tuple:
    """执行命令并返回结果"""
    try:
        result = subprocess.run(
            cmd,
            capture_output=True,
            text=True,
            timeout=timeout
        )
        return result.returncode, result.stdout, result.stderr
    except subprocess.TimeoutExpired:
        return -1, "", "TIMEOUT"

def run_adb(cmd: list, timeout: int = 30) -> tuple:
    """执行 ADB 命令"""
    return run_cmd(["adb"] + cmd, timeout)

def get_timestamp_ms() -> int:
    """获取当前时间戳（毫秒）"""
    return int(time.time() * 1000)

# ============ 测试阶段 ============
class LatencyTest:
    def __init__(self):
        self.results = {
            "test_time": datetime.now().isoformat(),
            "iterations": [],
            "summary": {},
            "adb_stability": {}
        }
        
    def setup(self) -> bool:
        """环境准备"""
        log("=" * 60)
        log("PHASE 0: 环境准备")
        log("=" * 60)
        
        # 创建结果目录
        RESULTS_DIR.mkdir(parents=True, exist_ok=True)
        
        # 检查测试音频
        if not os.path.exists(TEST_AUDIO_LOCAL):
            log(f"测试音频不存在: {TEST_AUDIO_LOCAL}", "FAIL")
            return False
        
        # 检查 ADB 连接
        code, out, _ = run_adb(["devices"])
        if f"{PIXEL_6_IP}:{PIXEL_6_ADB_PORT}" not in out:
            log(f"ADB 未连接到 {PIXEL_6_IP}:{PIXEL_6_ADB_PORT}", "WARN")
            log("尝试连接...")
            code, out, _ = run_adb(["connect", f"{PIXEL_6_IP}:{PIXEL_6_ADB_PORT}"])
            time.sleep(2)
            
            code, out, _ = run_adb(["devices"])
            if f"{PIXEL_6_IP}:{PIXEL_6_ADB_PORT}" not in out:
                log("ADB 连接失败", "FAIL")
                return False
        
        log("ADB 连接正常", "PASS")
        
        # 检查 Faster-Whisper
        code, _, _ = run_cmd(["which", "ffmpeg"])
        if code != 0:
            log("FFmpeg 未安装", "FAIL")
            return False
        log("FFmpeg 已安装", "PASS")
        
        # 检查 Whisper 虚拟环境
        whisper_python = "/root/whisper_env/bin/python3"
        if not os.path.exists(whisper_python):
            log(f"Whisper 虚拟环境不存在: {whisper_python}", "FAIL")
            return False
        log("Whisper 环境就绪", "PASS")
        
        return True
    
    def test_single_iteration(self, iteration: int) -> dict:
        """单次延迟测试"""
        log(f"\n{'='*60}")
        log(f"ITERATION {iteration}: 开始测试")
        log(f"{'='*60}")
        
        result = {
            "iteration": iteration,
            "timestamp": datetime.now().isoformat(),
            "stages": {},
            "total_ms": None,
            "success": False,
            "error": None
        }
        
        try:
            # ========== 阶段 1: 模拟手机录音完成（松手） ==========
            log("阶段 1: 模拟手机录音完成（松手）")
            t0 = get_timestamp_ms()
            
            # 推送测试音频到手机
            code, out, err = run_adb([
                "push", TEST_AUDIO_LOCAL, TEST_AUDIO_DEVICE
            ])
            
            if code != 0:
                raise Exception(f"推送音频失败: {err}")
            
            t1 = get_timestamp_ms()
            stage1_ms = t1 - t0
            result["stages"]["push_to_device"] = stage1_ms
            log(f"推送音频到手机: {stage1_ms}ms", "METRIC")
            
            # ========== 阶段 2: 文件从手机传输到新加坡服务器 ==========
            log("阶段 2: 文件从手机传输到新加坡服务器")
            t2 = get_timestamp_ms()
            
            # 从手机拉取音频到本地（新加坡服务器）
            code, out, err = run_adb([
                "pull", TEST_AUDIO_DEVICE, TEST_AUDIO_SINGAPORE
            ])
            
            if code != 0:
                raise Exception(f"拉取音频失败: {err}")
            
            t3 = get_timestamp_ms()
            stage2_ms = t3 - t2
            result["stages"]["pull_to_singapore"] = stage2_ms
            log(f"拉取音频到新加坡: {stage2_ms}ms", "METRIC")
            
            # ========== 阶段 3: ASR 语音转文字 ==========
            log("阶段 3: ASR 语音转文字")
            t4 = get_timestamp_ms()
            
            # 调用本地 ASR
            code, out, err = run_cmd([
                "python3", "/root/.openclaw/workspace/local_asr.py", 
                TEST_AUDIO_SINGAPORE
            ], timeout=30)
            
            if code != 0:
                raise Exception(f"ASR 识别失败: {err}")
            
            transcription = out.strip()
            t5 = get_timestamp_ms()
            stage3_ms = t5 - t4
            result["stages"]["asr_transcription"] = stage3_ms
            result["transcription"] = transcription
            log(f"ASR 转文字完成: {stage3_ms}ms", "METRIC")
            log(f"识别结果: {transcription[:50]}...", "INFO")
            
            # ========== 阶段 4: 模拟卡片显示在手机 ==========
            log("阶段 4: 模拟卡片显示在手机")
            t6 = get_timestamp_ms()
            
            # 创建结果卡片（模拟 JSON 数据）
            card_data = {
                "type": "text_reply",
                "content": transcription,
                "timestamp": t5
            }
            
            # 推送卡片数据到手机
            card_json = json.dumps(card_data, ensure_ascii=False)
            card_file_local = "/tmp/lobster_card.json"
            card_file_device = "/sdcard/lobster_card.json"
            
            with open(card_file_local, "w", encoding="utf-8") as f:
                f.write(card_json)
            
            code, out, err = run_adb([
                "push", card_file_local, card_file_device
            ])
            
            if code != 0:
                raise Exception(f"推送卡片失败: {err}")
            
            t7 = get_timestamp_ms()
            stage4_ms = t7 - t6
            result["stages"]["push_card_to_device"] = stage4_ms
            log(f"推送卡片到手机: {stage4_ms}ms", "METRIC")
            
            # ========== 计算总延迟 ==========
            total_ms = t7 - t0
            result["total_ms"] = total_ms
            result["success"] = True
            
            log(f"\n{'='*60}")
            log(f"总延迟: {total_ms}ms", "METRIC")
            
            # 判断是否超过红线
            if total_ms > MAX_LATENCY_MS:
                log(f"❌ 超过红线 ({MAX_LATENCY_MS}ms)", "FAIL")
                result["over_threshold"] = True
            else:
                log(f"✅ 符合红线标准 (≤{MAX_LATENCY_MS}ms)", "PASS")
                result["over_threshold"] = False
            
        except Exception as e:
            result["error"] = str(e)
            log(f"测试失败: {e}", "FAIL")
        
        return result
    
    def run_test(self, iterations: int = 5):
        """执行多次测试"""
        log("=" * 60)
        log(f"开始延迟测试 (迭代次数: {iterations})")
        log(f"红线标准: ≤{MAX_LATENCY_MS}ms")
        log("=" * 60)
        
        for i in range(1, iterations + 1):
            result = self.test_single_iteration(i)
            self.results["iterations"].append(result)
            
            # 间隔等待
            if i < iterations:
                time.sleep(2)
        
        # 计算统计信息
        self.calculate_summary()
    
    def calculate_summary(self):
        """计算统计信息"""
        successful_tests = [r for r in self.results["iterations"] if r["success"]]
        
        if not successful_tests:
            self.results["summary"] = {
                "success_rate": 0,
                "message": "所有测试均失败"
            }
            return
        
        total_times = [r["total_ms"] for r in successful_tests]
        
        # 各阶段统计
        stages = ["push_to_device", "pull_to_singapore", "asr_transcription", "push_card_to_device"]
        stage_stats = {}
        
        for stage in stages:
            times = [r["stages"][stage] for r in successful_tests if stage in r["stages"]]
            if times:
                stage_stats[stage] = {
                    "min": min(times),
                    "max": max(times),
                    "avg": sum(times) / len(times)
                }
        
        # 红线通过率
        pass_count = sum(1 for r in successful_tests if not r.get("over_threshold", False))
        
        self.results["summary"] = {
            "total_tests": len(self.results["iterations"]),
            "successful_tests": len(successful_tests),
            "success_rate": len(successful_tests) / len(self.results["iterations"]) * 100,
            "latency_min": min(total_times),
            "latency_max": max(total_times),
            "latency_avg": sum(total_times) / len(total_times),
            "red_line_pass_rate": pass_count / len(successful_tests) * 100,
            "stage_stats": stage_stats
        }
    
    def print_report(self):
        """打印测试报告"""
        print("\n" + "═" * 60)
        print("🦞 跨海对话延迟测试报告")
        print("═" * 60)
        
        summary = self.results["summary"]
        
        print(f"\n📊 测试概览:")
        print(f"  • 总测试次数: {summary.get('total_tests', 0)}")
        print(f"  • 成功次数: {summary.get('successful_tests', 0)}")
        print(f"  • 成功率: {summary.get('success_rate', 0):.1f}%")
        
        if summary.get("successful_tests", 0) > 0:
            print(f"\n⏱️  延迟统计:")
            print(f"  • 最小延迟: {summary['latency_min']}ms")
            print(f"  • 最大延迟: {summary['latency_max']}ms")
            print(f"  • 平均延迟: {summary['latency_avg']:.0f}ms")
            print(f"  • 红线通过率: {summary['red_line_pass_rate']:.1f}%")
            
            print(f"\n📈 各阶段耗时:")
            stage_names = {
                "push_to_device": "推送音频到手机",
                "pull_to_singapore": "拉取音频到新加坡",
                "asr_transcription": "ASR 转文字",
                "push_card_to_device": "推送卡片到手机"
            }
            
            for stage, stats in summary.get("stage_stats", {}).items():
                name = stage_names.get(stage, stage)
                print(f"  • {name}:")
                print(f"      - 最小: {stats['min']}ms")
                print(f"      - 最大: {stats['max']}ms")
                print(f"      - 平均: {stats['avg']:.0f}ms")
        
        print("\n" + "═" * 60)
        
        # 最终判定
        pass_rate = summary.get("red_line_pass_rate", 0)
        success_rate = summary.get("success_rate", 0)
        
        if success_rate == 100 and pass_rate == 100:
            print("🟢 判定: PASS - 所有测试通过，延迟符合红线标准")
        elif pass_rate >= 80:
            print("🟡 判定: WARNING - 大部分测试通过，但存在超时情况")
        else:
            print("🔴 判定: FAIL - 延迟不达标或成功率过低")
        
        print("═" * 60)
    
    def save_results(self):
        """保存测试结果"""
        with open(RESULTS_FILE, "w", encoding="utf-8") as f:
            json.dump(self.results, f, ensure_ascii=False, indent=2)
        
        log(f"测试结果已保存: {RESULTS_FILE}")


# ============ ADB 隧道稳定性测试 ============
class ADBStabilityTest:
    """ADB 隧道稳定性测试"""
    
    def __init__(self):
        self.results = {
            "test_time": datetime.now().isoformat(),
            "tests": [],
            "summary": {}
        }
    
    def test_connection_stability(self, iterations: int = 10):
        """测试连接稳定性"""
        log("=" * 60)
        log(f"ADB 隧道稳定性测试 (迭代次数: {iterations})")
        log("=" * 60)
        
        success_count = 0
        fail_count = 0
        latencies = []
        
        for i in range(1, iterations + 1):
            log(f"\n测试 #{i}/{iterations}")
            
            # 测试 ADB 连接
            start = get_timestamp_ms()
            code, out, err = run_adb(["shell", "echo test"])
            latency = get_timestamp_ms() - start
            
            if code == 0 and "test" in out:
                success_count += 1
                latencies.append(latency)
                log(f"  ✅ 连接成功 (延迟: {latency}ms)", "PASS")
                self.results["tests"].append({
                    "iteration": i,
                    "success": True,
                    "latency_ms": latency
                })
            else:
                fail_count += 1
                log(f"  ❌ 连接失败: {err}", "FAIL")
                self.results["tests"].append({
                    "iteration": i,
                    "success": False,
                    "error": err
                })
            
            time.sleep(0.5)
        
        # 统计
        self.results["summary"] = {
            "total_tests": iterations,
            "success_count": success_count,
            "fail_count": fail_count,
            "success_rate": success_count / iterations * 100,
            "avg_latency_ms": sum(latencies) / len(latencies) if latencies else 0,
            "max_latency_ms": max(latencies) if latencies else 0,
            "min_latency_ms": min(latencies) if latencies else 0
        }
    
    def test_file_transfer_stability(self, iterations: int = 10):
        """测试文件传输稳定性"""
        log("=" * 60)
        log(f"文件传输稳定性测试 (迭代次数: {iterations})")
        log("=" * 60)
        
        # 创建测试文件（1MB）
        test_file_local = "/tmp/lobster_test_1mb.bin"
        test_file_device = "/sdcard/lobster_test_1mb.bin"
        
        # 生成 1MB 测试文件
        with open(test_file_local, "wb") as f:
            f.write(os.urandom(1024 * 1024))
        
        success_count = 0
        fail_count = 0
        transfer_times = []
        
        for i in range(1, iterations + 1):
            log(f"\n传输测试 #{i}/{iterations}")
            
            # 推送文件
            start = get_timestamp_ms()
            code, out, err = run_adb(["push", test_file_local, test_file_device])
            push_time = get_timestamp_ms() - start
            
            if code == 0:
                # 拉取文件
                start = get_timestamp_ms()
                code, out, err = run_adb(["pull", test_file_device, "/tmp/lobster_test_pull.bin"])
                pull_time = get_timestamp_ms() - start
                
                if code == 0:
                    success_count += 1
                    transfer_times.append({
                        "push_ms": push_time,
                        "pull_ms": pull_time
                    })
                    log(f"  ✅ 传输成功 (推送: {push_time}ms, 拉取: {pull_time}ms)", "PASS")
                else:
                    fail_count += 1
                    log(f"  ❌ 拉取失败: {err}", "FAIL")
            else:
                fail_count += 1
                log(f"  ❌ 推送失败: {err}", "FAIL")
            
            # 清理设备文件
            run_adb(["shell", "rm", "-f", test_file_device])
            time.sleep(0.5)
        
        # 统计
        if transfer_times:
            avg_push = sum(t["push_ms"] for t in transfer_times) / len(transfer_times)
            avg_pull = sum(t["pull_ms"] for t in transfer_times) / len(transfer_times)
        else:
            avg_push = avg_pull = 0
        
        self.results["file_transfer_summary"] = {
            "total_tests": iterations,
            "success_count": success_count,
            "fail_count": fail_count,
            "success_rate": success_count / iterations * 100,
            "avg_push_ms": avg_push,
            "avg_pull_ms": avg_pull
        }
        
        # 清理
        os.remove(test_file_local)
        if os.path.exists("/tmp/lobster_test_pull.bin"):
            os.remove("/tmp/lobster_test_pull.bin")
    
    def print_report(self):
        """打印稳定性报告"""
        print("\n" + "═" * 60)
        print("🔌 ADB 隧道稳定性测试报告")
        print("═" * 60)
        
        summary = self.results["summary"]
        print(f"\n📊 连接稳定性:")
        print(f"  • 总测试次数: {summary['total_tests']}")
        print(f"  • 成功次数: {summary['success_count']}")
        print(f"  • 失败次数: {summary['fail_count']}")
        print(f"  • 成功率: {summary['success_rate']:.1f}%")
        print(f"  • 平均延迟: {summary['avg_latency_ms']:.0f}ms")
        
        ft_summary = self.results.get("file_transfer_summary", {})
        if ft_summary:
            print(f"\n📁 文件传输稳定性:")
            print(f"  • 总测试次数: {ft_summary['total_tests']}")
            print(f"  • 成功次数: {ft_summary['success_count']}")
            print(f"  • 失败次数: {ft_summary['fail_count']}")
            print(f"  • 成功率: {ft_summary['success_rate']:.1f}%")
            print(f"  • 平均推送时间: {ft_summary['avg_push_ms']:.0f}ms")
            print(f"  • 平均拉取时间: {ft_summary['avg_pull_ms']:.0f}ms")
        
        print("\n" + "═" * 60)
        
        # 判定
        if summary["success_rate"] >= 95:
            print("🟢 判定: STABLE - ADB 连接稳定")
        elif summary["success_rate"] >= 80:
            print("🟡 判定: WARNING - ADB 连接偶发失败")
        else:
            print("🔴 判定: UNSTABLE - ADB 连接不稳定")
        
        print("═" * 60)


# ============ 主函数 ============
def main():
    parser = argparse.ArgumentParser(description="跨海对话延迟测试")
    parser.add_argument("--iterations", type=int, default=5, help="测试迭代次数")
    parser.add_argument("--stability", action="store_true", help="执行稳定性测试")
    parser.add_argument("--diagnose", action="store_true", help="诊断模式")
    args = parser.parse_args()
    
    print("\n🦞 龙虾项目 - 跨海对话延迟测试")
    print(f"   目标: Pixel 6 ({PIXEL_6_IP}:{PIXEL_6_ADB_PORT})")
    print(f"   红线: ≤{MAX_LATENCY_MS}ms")
    
    # 延迟测试
    test = LatencyTest()
    
    if not test.setup():
        print("\n❌ 环境准备失败，无法执行测试")
        return 1
    
    test.run_test(args.iterations)
    test.print_report()
    test.save_results()
    
    # 稳定性测试
    if args.stability:
        stability_test = ADBStabilityTest()
        stability_test.test_connection_stability(10)
        stability_test.test_file_transfer_stability(5)
        stability_test.print_report()
    
    return 0


if __name__ == "__main__":
    sys.exit(main())
