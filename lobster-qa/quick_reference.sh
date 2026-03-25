#!/bin/bash
# ============================================
# 快速测试命令参考
# ============================================

cat << 'EOF'
╔════════════════════════════════════════════════════════════╗
║          🦞 龙虾项目 - QA 测试快速参考                      ║
╚════════════════════════════════════════════════════════════╝

📦 测试目录: /root/.openclaw/workspace/lobster-qa/

━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

🚀 执行所有测试:
   cd /root/.openclaw/workspace/lobster-qa && ./run_all_tests.sh

━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

📋 单独测试:

   【任务1】麦克风权限验证
   ./01_mic_permission_test.sh

   【任务2】高并发压力测试
   ./02_stress_test.sh [迭代次数] [并发线程数]
   
   示例:
   ./02_stress_test.sh 100 10    # 默认
   ./02_stress_test.sh 500 20    # 更高强度

   【任务3】Android 14 兼容性
   ./03_android14_indicator_test.sh

━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

🔧 辅助命令:

   检查设备连接:
   adb devices -l

   查看应用信息:
   adb shell dumpsys package com.lobster.shell

   实时监控日志:
   adb logcat -v time | grep -E "lobster|ANR|FATAL"

   查看权限状态:
   adb shell dumpsys package com.lobster.shell | grep RECORD_AUDIO

   截图:
   adb shell screencap -p /sdcard/test.png && adb pull /sdcard/test.png

━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

📁 报告位置:
   /tmp/lobster_qa_report_YYYYMMDD_HHMMSS/

━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

EOF
