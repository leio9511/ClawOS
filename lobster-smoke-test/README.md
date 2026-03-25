# 🦞 龙虾项目 - Launcher 自动化冒烟测试框架

针对 Pixel 6 (Android 14) 自定义 Launcher 的自动化测试解决方案

---

## 📋 高风险测试点总结

| 序号 | 测试点 | 风险等级 | 核心关注 |
|------|--------|----------|----------|
| 1 | 权限与系统兼容性 | P0 | Android 14 角色权限、默认 Launcher 设置 |
| 2 | 手势导航冲突 | P0 | 系统手势 vs Launcher 手势拦截 |
| 3 | 内存压力与系统级重启 | P1 | LMK 杀进程、状态恢复 |
| 4 | 应用快捷方式与小部件 | P1 | API 兼容性、渲染稳定性 |
| 5 | 屏幕旋转与多窗口 | P2 | 布局适配、状态保持 |

---

## 🚀 快速开始

### 前置要求

- ADB 已安装并配置到 PATH
- Pixel 6 设备已开启 USB 调试
- 设备已连接（可通过 `adb devices` 验证）
- Launcher APK 已安装

### 执行测试

```bash
# 基础执行
./run_tests.sh

# 指定设备（多设备场景）
DEVICE_SERIAL=YOUR_DEVICE_SERIAL ./run_tests.sh

# 包含长时间运行测试
SKIP_LONG_RUN=false ./run_tests.sh
```

### 测试报告

- 位置：`reports/smoke_test_YYYYMMDD_HHMMSS.log`
- 自动生成 HTML 报告（可选）

---

## 📁 项目结构

```
lobster-smoke-test/
├── run_tests.sh              # 主入口
├── config/
│   └── device_config.sh      # 设备配置
├── docs/
│   └── test_matrix_panic_switch.md  # 三指上滑测试矩阵
├── lib/
│   ├── adb_utils.sh          # ADB 工具库
│   ├── assertion.sh          # 断言函数
│   └── reporter.sh           # 报告生成
├── scripts/
│   ├── grant_launcher_permissions.sh  # Android 14 权限自动授予
│   └── monitor_device_resources.sh    # CPU/内存监控脚本
├── tests/
│   ├── test_install.sh       # 安装启动测试
│   ├── test_navigation.sh    # 导航交互测试
│   ├── test_widgets.sh       # 小部件测试
│   └── test_stability.sh     # 稳定性测试
└── reports/                  # 测试报告目录
```

---

## 🔧 配置说明

编辑 `config/device_config.sh`：

```bash
# Launcher 包名
LAUNCHER_PACKAGE="com.lobster.shell"
LAUNCHER_ACTIVITY="com.lobster.shell.HomeActivity"

# 测试超时（秒）
TEST_TIMEOUT=30

# 失败重试次数
RETRY_COUNT=2
```

---

## 📊 测试用例清单

### test_install.sh - 安装与启动
- ✅ Launcher 正常启动
- ✅ 进程存活检查
- ✅ HOME 键导航
- ✅ 强制停止后恢复
- ✅ 内存使用检查

### test_navigation.sh - 导航与交互
- ✅ 应用抽屉开关
- ✅ 手势响应速度
- ✅ 屏幕旋转
- ✅ 连续 HOME 键
- ✅ 应用图标点击

### test_widgets.sh - 小部件
- ✅ 现有小部件检测
- ✅ 小部件交互
- ✅ 小部件数据更新

### test_stability.sh - 稳定性
- ✅ 连续启动停止 10 次
- ✅ 内存压力测试
- ✅ ANR 监测
- ✅ Crash 监测
- ✅ 长时间运行（可选）

---

## 🎯 高风险测试点详解

### 1️⃣ 权限与系统兼容性 (P0)

**风险描述：**
Android 14 对默认 Launcher 权限管理更严格，可能导致：
- 用户无法设置为默认桌面
- 权限对话框行为异常
- 后台运行受限

**测试方法：**
```bash
# 使用自动权限授予脚本
./scripts/grant_launcher_permissions.sh

# 或手动检查默认 Launcher
adb shell cmd role get-role-holder android.app.role.role.home

# 检查权限
adb shell dumpsys package com.lobster.shell | grep permission
```

---

### 2️⃣ 手势导航冲突 (P0)

**风险描述：**
Pixel 6 默认使用手势导航，自定义 Launcher 可能：
- 拦截系统手势导致无法返回
- 手势区域重叠
- 快速操作响应不一致

**测试方法：**
- 从屏幕底部上滑 → 应返回桌面
- 从屏幕边缘滑动 → 应返回上一级
- 连续快速手势 → 应保持响应

---

### 3️⃣ 内存压力与系统级重启 (P1)

**风险描述：**
Launcher 需长期驻留内存，可能被 LMK 杀死：
- 状态丢失（图标排列、小部件位置）
- 重启后白屏/卡顿
- 内存泄漏导致频繁被杀

**测试方法：**
```bash
# 模拟内存压力
adb shell am start -a android.intent.action.MAIN --activity-clear-task

# 检查进程优先级
adb shell dumpsys oom_adj | grep com.lobster.shell
```

---

### 4️⃣ 应用快捷方式与小部件 (P1)

**风险描述：**
第三方小部件可能：
- 显示异常
- 数据不更新
- 崩溃导致 Launcher 不稳定

**测试方法：**
- 添加天气、时钟等常见小部件
- 检查小部件数据刷新
- 长按应用图标查看快捷方式

---

### 5️⃣ 屏幕旋转与多窗口 (P2)

**风险描述：**
分屏、画中画场景下：
- 图标布局错乱
- 小部件位置异常
- 渲染异常

**测试方法：**
```bash
# 强制横屏
adb shell settings put system user_rotation 1

# 分屏模式
adb shell am stack start-display 0
```

---

## 📈 扩展建议

### 集成到 CI/CD

```yaml
# .github/workflows/smoke-test.yml
name: Launcher Smoke Test
on: [push, pull_request]
jobs:
  test:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v3
      - name: Run Smoke Test
        run: |
          ./lobster-smoke-test/run_tests.sh
```

### 添加性能监控

使用内置监控脚本：
```bash
# 启动资源监控 (Ctrl+C 停止)
./scripts/monitor_device_resources.sh

# 自定义参数
INTERVAL=1 DURATION=300 ./scripts/monitor_device_resources.sh

# 输出报告位于 reports/monitor/
```

或手动监控：
```bash
# 帧率监控
adb shell dumpsys gfxinfo com.lobster.shell

# CPU 使用
adb shell top -n 1 | grep com.lobster.shell
```

### Monkey 压力测试

```bash
adb shell monkey -p com.lobster.shell -v 10000
```

---

## 🔧 辅助脚本

### 权限自动授予

```bash
# 安装 APK 后自动配置权限
./scripts/grant_launcher_permissions.sh

# 指定设备
DEVICE_SERIAL=<serial> ./scripts/grant_launcher_permissions.sh
```

### 资源监控

```bash
# 实时监控 CPU/内存/温度
./scripts/monitor_device_resources.sh

# 自定义采样间隔和时长 (秒)
INTERVAL=1 DURATION=300 ./scripts/monitor_device_resources.sh

# 自定义告警阈值
CPU_THRESHOLD=70 MEM_THRESHOLD=80 ./scripts/monitor_device_resources.sh
```

### 测试矩阵

详细的三指上滑 (Panic Switch) 测试矩阵位于：
`docs/test_matrix_panic_switch.md`

---

## 📞 联系方式

**项目：** 龙虾项目  
**角色：** QA Team  
**日期：** 2026-03-08

---

🦞 *用数据说话，让 Bug 无处遁形*
