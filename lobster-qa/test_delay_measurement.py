#!/usr/bin/env python3
"""
快速验证测试脚本
验证延迟测试脚本的逻辑是否正确（无需真实设备）
"""

import sys
import os

# 添加路径
sys.path.insert(0, '/root/.openclaw/workspace/lobster-qa')

def test_import():
    """测试导入"""
    print("=" * 60)
    print("TEST 1: 导入测试")
    print("=" * 60)
    
    try:
        from latency_test_cross_sea_voice import LatencyTest, ADBStabilityTest
        print("✅ 导入成功")
        return True
    except Exception as e:
        print(f"❌ 导入失败: {e}")
        return False

def test_latency_test_creation():
    """测试延迟测试对象创建"""
    print("\n" + "=" * 60)
    print("TEST 2: 延迟测试对象创建")
    print("=" * 60)
    
    try:
        from latency_test_cross_sea_voice import LatencyTest
        test = LatencyTest()
        print("✅ LatencyTest 对象创建成功")
        print(f"   结果结构: {list(test.results.keys())}")
        return True
    except Exception as e:
        print(f"❌ 对象创建失败: {e}")
        return False

def test_stability_test_creation():
    """测试稳定性测试对象创建"""
    print("\n" + "=" * 60)
    print("TEST 3: 稳定性测试对象创建")
    print("=" * 60)
    
    try:
        from latency_test_cross_sea_voice import ADBStabilityTest
        test = ADBStabilityTest()
        print("✅ ADBStabilityTest 对象创建成功")
        print(f"   结果结构: {list(test.results.keys())}")
        return True
    except Exception as e:
        print(f"❌ 对象创建失败: {e}")
        return False

def test_timestamp_function():
    """测试时间戳函数"""
    print("\n" + "=" * 60)
    print("TEST 4: 时间戳函数")
    print("=" * 60)
    
    try:
        from latency_test_cross_sea_voice import get_timestamp_ms
        ts1 = get_timestamp_ms()
        print(f"   时间戳 1: {ts1}")
        
        import time
        time.sleep(0.1)
        
        ts2 = get_timestamp_ms()
        print(f"   时间戳 2: {ts2}")
        print(f"   差值: {ts2 - ts1}ms")
        
        if ts2 > ts1:
            print("✅ 时间戳函数工作正常")
            return True
        else:
            print("❌ 时间戳函数异常")
            return False
    except Exception as e:
        print(f"❌ 测试失败: {e}")
        return False

def test_summary_calculation():
    """测试统计计算"""
    print("\n" + "=" * 60)
    print("TEST 5: 统计计算")
    print("=" * 60)
    
    try:
        from latency_test_cross_sea_voice import LatencyTest
        test = LatencyTest()
        
        # 模拟测试结果
        test.results["iterations"] = [
            {
                "success": True,
                "total_ms": 2000,
                "stages": {
                    "push_to_device": 150,
                    "pull_to_singapore": 500,
                    "asr_transcription": 1200,
                    "push_card_to_device": 150
                },
                "over_threshold": False
            },
            {
                "success": True,
                "total_ms": 2500,
                "stages": {
                    "push_to_device": 180,
                    "pull_to_singapore": 600,
                    "asr_transcription": 1500,
                    "push_card_to_device": 220
                },
                "over_threshold": False
            }
        ]
        
        test.calculate_summary()
        summary = test.results["summary"]
        
        print(f"   总测试次数: {summary['total_tests']}")
        print(f"   成功次数: {summary['successful_tests']}")
        print(f"   成功率: {summary['success_rate']:.1f}%")
        print(f"   平均延迟: {summary['latency_avg']:.0f}ms")
        print(f"   红线通过率: {summary['red_line_pass_rate']:.1f}%")
        
        print("✅ 统计计算正常")
        return True
    except Exception as e:
        print(f"❌ 统计计算失败: {e}")
        import traceback
        traceback.print_exc()
        return False

def test_file_existence():
    """测试文件存在"""
    print("\n" + "=" * 60)
    print("TEST 6: 测试文件检查")
    print("=" * 60)
    
    test_audio = "/root/.openclaw/workspace/received_voice.m4a"
    
    if os.path.exists(test_audio):
        size = os.path.getsize(test_audio)
        print(f"✅ 测试音频存在: {test_audio}")
        print(f"   文件大小: {size / 1024:.1f} KB")
        return True
    else:
        print(f"⚠️  测试音频不存在: {test_audio}")
        print("   将在正式测试时需要")
        return True  # 不影响脚本验证

def main():
    print("\n🦞 延迟测试脚本验证")
    print("=" * 60)
    
    results = []
    
    results.append(test_import())
    results.append(test_latency_test_creation())
    results.append(test_stability_test_creation())
    results.append(test_timestamp_function())
    results.append(test_summary_calculation())
    results.append(test_file_existence())
    
    # 总结
    print("\n" + "=" * 60)
    print("📊 验证总结")
    print("=" * 60)
    
    passed = sum(results)
    total = len(results)
    
    print(f"通过: {passed}/{total}")
    
    if passed == total:
        print("\n✅ 所有验证通过，脚本可以正常使用")
        return 0
    else:
        print(f"\n❌ {total - passed} 项验证失败")
        return 1

if __name__ == "__main__":
    sys.exit(main())
