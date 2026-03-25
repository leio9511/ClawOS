# Milestone 1: Launcher Takeover & Panic Switch

**开发任务单 v1.0**  
**创建日期**: 2026-03-08  
**里程碑代号**: M1  
**优先级**: P0（最高）  
**预估工期**: 10个工作日  

---

## 1. 里程碑概述

### 1.1 目标

实现Lobster Shell的核心架构——以"覆盖层"形式接管Android Launcher，并提供可靠、防误触的Panic Switch机制，确保用户随时可以退回原生系统。

### 1.2 交付物

| 编号 | 交付物 | 负责人 | 状态 |
|------|--------|--------|------|
| M1-001 | Launcher Takeover核心模块 | 开发-A | ⬜ 待开始 |
| M1-002 | Panic Switch手势识别模块 | 开发-B | ⬜ 待开始 |
| M1-003 | 退出流程与状态保存模块 | 开发-A | ⬜ 待开始 |
| M1-004 | 交互规范验证测试用例 | 测试 | ⬜ 待开始 |

### 1.3 验收标准

- [ ] Lobster Shell可设置为默认Launcher并正常启动
- [ ] 三指上滑手势识别准确率 > 98%
- [ ] Panic Switch误触发率 < 0.1%
- [ ] 从触发到完全退出时间 < 1秒
- [ ] 退出后状态完整保存，重启后可恢复
- [ ] 兼容Android 10+主流机型

---

## 2. 系统架构

### 2.1 整体架构图

```
┌─────────────────────────────────────────────────────────┐
│                  Android System                          │
├─────────────────────────────────────────────────────────┤
│  ┌─────────────────────────────────────────────────┐   │
│  │         Lobster Shell Launcher                   │   │
│  │  ┌───────────────────────────────────────────┐  │   │
│  │  │  Main UI Layer (主界面层)                  │  │   │
│  │  │  - 语音交互界面                            │  │   │
│  │  │  - 卡片展示系统                            │  │   │
│  │  │  - 通知系统                                │  │   │
│  │  └───────────────────────────────────────────┘  │   │
│  │                      ↓                          │   │
│  │  ┌───────────────────────────────────────────┐  │   │
│  │  │  Gesture Input Layer (手势输入层)          │  │   │
│  │  │  - 长按检测                                │  │   │
│  │  │  - 滑动检测                                │  │   │
│  │  │  - 多指手势检测                            │  │   │
│  │  └───────────────────────────────────────────┘  │   │
│  └─────────────────────────────────────────────────┘   │
│                         ↕                              │
│  ┌─────────────────────────────────────────────────┐   │
│  │    Panic Switch Service (独立守护进程)           │   │
│  │  ┌─────────────────────────────────────────┐    │   │
│  │  │  Gesture Detector (手势识别器)           │    │   │
│  │  │  - 三指上滑检测                          │    │   │
│  │  │  - 物理按键组合检测                      │    │   │
│  │  └─────────────────────────────────────────┘    │   │
│  │  ┌─────────────────────────────────────────┐    │   │
│  │  │  Exit Controller (退出控制器)            │    │   │
│  │  │  - 状态保存                              │    │   │
│  │  │  - 进程清理                              │    │   │
│  │  │  - Launcher切换                          │    │   │
│  │  └─────────────────────────────────────────┘    │   │
│  └─────────────────────────────────────────────────┘   │
│                         ↓                              │
│  ┌─────────────────────────────────────────────────┐   │
│  │           Native Android Launcher               │   │
│  │        (原厂Launcher / 用户已安装的Launcher)      │   │
│  └─────────────────────────────────────────────────┘   │
└─────────────────────────────────────────────────────────┘
```

### 2.2 模块职责

| 模块 | 职责 | 运行进程 |
|------|------|----------|
| Lobster Shell Launcher | 主界面、语音交互、卡片系统 | 主进程 |
| Gesture Input Layer | 普通手势处理（长按、滑动） | 主进程 |
| Panic Switch Service | Panic Switch手势识别与执行 | 独立进程 |

**为何独立进程？**
- 主进程崩溃时，Panic Switch仍可响应
- 保障用户随时可退出的核心承诺
- 隔离故障域，提升可靠性

---

## 3. 任务分解与详细规格

### 3.1 M1-001: Launcher Takeover核心模块

#### 3.1.1 功能描述

将Lobster Shell注册为Android Launcher，实现开机自动启动和界面接管。

#### 3.1.2 技术实现要点

**AndroidManifest.xml配置**:

```xml
<activity
    android:name=".LobsterLauncherActivity"
    android:launchMode="singleTask"
    android:stateNotNeeded="true"
    android:excludeFromRecents="true"
    android:theme="@style/LobsterLauncherTheme">
    
    <intent-filter>
        <action android:name="android.intent.action.MAIN" />
        <category android:name="android.intent.category.HOME" />
        <category android:name="android.intent.category.DEFAULT" />
    </intent-filter>
    
</activity>
```

**启动流程**:

```
系统启动
    ↓
系统查询默认Launcher
    ↓
(如果是Lobster) 启动LobsterLauncherActivity
    ↓
初始化主界面
    ↓
启动Panic Switch Service（独立进程）
    ↓
检查是否首次启动 → 是 → 启动OOBE流程
                        ↓ 否
                   进入主界面
```

#### 3.1.3 子任务清单

| 子任务 | 描述 | 预估时间 |
|--------|------|----------|
| M1-001-A | 实现Launcher Activity基础框架 | 1天 |
| M1-001-B | 实现Launcher选择引导（首次设置） | 0.5天 |
| M1-001-C | 实现开机自启动逻辑 | 0.5天 |
| M1-001-D | 实现主界面空白Canvas（待后续填充） | 0.5天 |
| M1-001-E | 实现Panic Switch Service启动 | 0.5天 |

**总计**: 3天

#### 3.1.4 验收标准

- [ ] 可在系统设置中选择Lobster为默认Launcher
- [ ] 重启后自动启动Lobster
- [ ] 主界面正常渲染（空白界面即可，显示"Long Press to Start"提示）
- [ ] Panic Switch Service正常运行

---

### 3.2 M1-002: Panic Switch手势识别模块

#### 3.2.1 功能描述

实现三指上滑手势的高精度识别，在保证召回率的同时将误触发率降至最低。

#### 3.2.2 交互规范（核心）

##### 手势定义

**标准三指上滑手势**:
```
条件1: 触点数量 = 3
条件2: 三指同时在屏幕底部区域开始接触
条件3: 三指同时向上滑动
条件4: 滑动距离达标
条件5: 滑动速度达标
```

##### 参数定义

| 参数 | 符号 | 默认值 | 说明 |
|------|------|--------|------|
| 触点数量 | N | 3 | 必须为3个触点 |
| 起始区域高度比 | R_start | 0.15 | 起始Y坐标必须在屏幕底部15%区域 |
| 触点到达时间差 | Δt_arrive | 200ms | 三指触达屏幕的时间差不超过200ms |
| 最小滑动距离 | D_min | 0.25 | 滑动距离 ≥ 屏幕高度的25% |
| 最小滑动速度 | V_min | 300px/s | 平均滑动速度 ≥ 300px/s |
| 最大滑动速度 | V_max | 3000px/s | 平均滑动速度 ≤ 3000px/s（防止误触） |
| 滑动方向角度 | θ | ±30° | 滑动方向与垂直向上方向夹角 ≤ 30° |
| 三指轨迹相似度 | S | 0.7 | 三指轨迹的余弦相似度 ≥ 0.7 |

##### 检测流程（详细）

```
┌─────────────────────────────────────────────────────────────┐
│                    手势检测状态机                            │
├─────────────────────────────────────────────────────────────┤
│                                                             │
│  [IDLE] ──检测到触摸──→ [DETECTING]                          │
│     ↑                      │                                │
│     │                      ↓                                 │
│     │              ┌────────────────┐                        │
│     │              │ 检测触点数量    │                        │
│     │              └───────┬────────┘                        │
│     │                      │                                 │
│     │        ┌─────────────┼─────────────┐                   │
│     │        ↓             ↓             ↓                   │
│     │   [N<3]         [N=3]         [N>3]                   │
│     │        │             │             │                   │
│     │        ↓             ↓             ↓                   │
│     │   [CANCEL]    [CHECK_START]   [CANCEL]                 │
│     │                      │                                 │
│     │                      ↓                                 │
│     │              ┌────────────────┐                        │
│     │              │ 检查起始位置    │                        │
│     │              └───────┬────────┘                        │
│     │                      │                                 │
│     │        ┌─────────────┴─────────────┐                   │
│     │        ↓                           ↓                   │
│     │   [不在底部区域]            [在底部区域]               │
│     │        │                           │                   │
│     │        ↓                           ↓                   │
│     │   [CANCEL]                  [CHECK_TIMING]             │
│     │                                  │                     │
│     │                                  ↓                     │
│     │                          ┌────────────────┐            │
│     │                          │ 检查触达时间差  │            │
│     │                          └───────┬────────┘            │
│     │                                  │                     │
│     │                    ┌─────────────┴─────────────┐       │
│     │                    ↓                           ↓       │
│     │              [Δt>200ms]                  [Δt≤200ms]   │
│     │                    │                           │       │
│     │                    ↓                           ↓       │
│     │                [CANCEL]                  [TRACKING]    │
│     │                                              │         │
│     │                                              ↓         │
│     │                                      ┌────────────┐    │
│     │                                      │ 持续追踪    │    │
│     │                                      │ 手指移动    │    │
│     │                                      └─────┬──────┘    │
│     │                                            │           │
│     │                              ┌─────────────┼─────────┐ │
│     │                              ↓             ↓         ↓ │
│     │                        [手指离开]    [滑动达标]  [取消] │
│     │                              │             │         │ │
│     │                              ↓             ↓         ↓ │
│     │                          [CANCEL]     [VALIDATE]  [CANCEL]
│     │                                            │           │
│     │                                            ↓           │
│     │                                    ┌────────────┐      │
│     │                                    │ 验证滑动    │      │
│     │                                    │ 速度/方向   │      │
│     │                                    └─────┬──────┘      │
│     │                                          │             │
│     │                            ┌─────────────┴───────┐     │
│     │                            ↓                     ↓     │
│     │                        [通过]               [不通过]   │
│     │                            │                     │     │
│     │                            ↓                     ↓     │
│     │                     [TRIGGER_EXIT]         [CANCEL]   │
│     │                            │                         │
│     └────────────────────────────┴─────────────────────────┘│
│                                                             │
└─────────────────────────────────────────────────────────────┘
```

##### 防误触逻辑详解

**场景1: 手指依次触碰屏幕（非同时）**

```
时间轴:
t=0ms    手指1触碰
t=150ms  手指2触碰
t=400ms  手指3触碰

判断: Δt_arrive = 400ms > 200ms
结果: CANCEL（不触发）
```

**场景2: 三指在屏幕中间区域触碰**

```
屏幕布局:
┌─────────────────┐
│                 │
│   屏幕中间区域   │  ← 三指在此触碰
│                 │
│                 │
├─────────────────┤
│   底部15%区域   │  ← 允许的起始区域
└─────────────────┘

判断: 起始Y坐标不在底部15%区域
结果: CANCEL（不触发）
```

**场景3: 三指触碰后滑动距离不足**

```
滑动轨迹:
手指1: Y: 1900 → 1850 (滑动50px)
手指2: Y: 1900 → 1840 (滑动60px)
手指3: Y: 1900 → 1860 (滑动40px)

屏幕高度: 2000px
最小滑动距离: 2000 * 0.25 = 500px

判断: 滑动距离 < D_min
结果: CANCEL（不触发）
```

**场景4: 三指触碰后向外滑动（非向上）**

```
滑动轨迹:
手指1: 向左上滑动，角度 = 45°
手指2: 向上滑动，角度 = 10°
手指3: 向右上滑动，角度 = 50°

判断: 手指1和手指3的滑动方向角度 > 30°
结果: CANCEL（不触发）
```

**场景5: 三指轨迹不一致（恶意触发）**

```
滑动轨迹:
手指1: 快速向上滑动
手指2: 缓慢向左滑动
手指3: 快速向右滑动

计算轨迹相似度:
使用余弦相似度计算三指轨迹向量
S = min(sim(f1,f2), sim(f2,f3), sim(f1,f3))

判断: S < 0.7
结果: CANCEL（不触发）
```

**场景6: 滑动速度过慢（可能是误触探索）**

```
滑动数据:
滑动距离: 600px
滑动时间: 3秒
平均速度: 200px/s

判断: V_avg < V_min (300px/s)
结果: CANCEL（不触发）
```

**场景7: 正确的三指上滑手势**

```
时间轴:
t=0ms    手指1触碰 (Y=1920)
t=80ms   手指2触碰 (Y=1900)
t=120ms  手指3触碰 (Y=1910)

判断: Δt_arrive = 120ms ≤ 200ms ✓
判断: 起始Y > 屏幕高度 * 0.85 ✓

滑动过程:
t=120ms → t=320ms (200ms滑动时间)
滑动距离: 520px
平均速度: 2600px/s

判断: 滑动距离 > D_min (500px) ✓
判断: V_min < 速度 < V_max ✓
判断: 三指滑动方向角度均 < 30° ✓
判断: 轨迹相似度 S > 0.7 ✓

结果: TRIGGER_EXIT（触发退出）
```

#### 3.2.3 算法伪代码

```kotlin
class PanicSwitchGestureDetector {
    
    // 参数配置
    private val config = GestureConfig(
        nFingers = 3,
        startRegionRatio = 0.15f,
        maxArriveTimeDiff = 200L, // ms
        minSwipeDistanceRatio = 0.25f,
        minSwipeVelocity = 300f, // px/s
        maxSwipeVelocity = 3000f, // px/s
        maxDirectionAngle = 30f, // degrees
        minTrajectorySimilarity = 0.7f
    )
    
    // 状态机
    private var state: State = State.IDLE
    
    // 触点追踪
    private val fingerTrails = mutableMapOf<Int, MutableList<Point>>()
    private val arriveTimes = mutableMapOf<Int, Long>()
    
    fun onTouchEvent(event: MotionEvent): Boolean {
        when (event.actionMasked) {
            MotionEvent.ACTION_DOWN,
            MotionEvent.ACTION_POINTER_DOWN -> {
                val pointerId = event.getPointerId(event.actionIndex)
                val point = Point(event.getX(event.actionIndex), event.getY(event.actionIndex))
                
                fingerTrails[pointerId] = mutableListOf(point)
                arriveTimes[pointerId] = System.currentTimeMillis()
                
                if (fingerTrails.size == 3) {
                    checkGestureStart()
                }
            }
            
            MotionEvent.ACTION_MOVE -> {
                for (i in 0 until event.pointerCount) {
                    val pointerId = event.getPointerId(i)
                    fingerTrails[pointerId]?.add(
                        Point(event.getX(i), event.getY(i))
                    )
                }
                
                if (state == State.TRACKING) {
                    checkSwipeProgress()
                }
            }
            
            MotionEvent.ACTION_UP,
            MotionEvent.ACTION_POINTER_UP,
            MotionEvent.ACTION_CANCEL -> {
                val pointerId = event.getPointerId(event.actionIndex)
                fingerTrails.remove(pointerId)
                arriveTimes.remove(pointerId)
                
                if (fingerTrails.size < 3 && state == State.TRACKING) {
                    // 手指提前离开，取消手势
                    reset()
                }
            }
        }
        return true
    }
    
    private fun checkGestureStart() {
        if (fingerTrails.size != 3) return
        
        // 检查1: 起始位置是否在底部区域
        val screenHeight = getScreenHeight()
        val startYThreshold = screenHeight * (1 - config.startRegionRatio)
        
        val startPoints = fingerTrails.values.map { it.first() }
        val allInBottomRegion = startPoints.all { it.y >= startYThreshold }
        
        if (!allInBottomRegion) {
            reset()
            return
        }
        
        // 检查2: 触达时间差
        val times = arriveTimes.values.sorted()
        val timeDiff = times.last() - times.first()
        
        if (timeDiff > config.maxArriveTimeDiff) {
            reset()
            return
        }
        
        // 通过检查，进入追踪状态
        state = State.TRACKING
        provideHapticFeedback() // 轻微震动提示
    }
    
    private fun checkSwipeProgress() {
        // 计算滑动距离
        val screenHeight = getScreenHeight()
        val minDistance = screenHeight * config.minSwipeDistanceRatio
        
        val swipeDistances = fingerTrails.values.map { trail ->
            val start = trail.first()
            val current = trail.last()
            start.y - current.y // 向上滑动为正
        }
        
        val avgDistance = swipeDistances.average().toFloat()
        
        if (avgDistance < minDistance) {
            return // 未达到最小距离
        }
        
        // 计算滑动速度
        val swipeTime = System.currentTimeMillis() - arriveTimes.values.min()
        val avgVelocity = avgDistance / swipeTime * 1000 // px/s
        
        if (avgVelocity < config.minSwipeVelocity || avgVelocity > config.maxSwipeVelocity) {
            return // 速度不符合
        }
        
        // 检查滑动方向
        val directionAngles = fingerTrails.values.map { trail ->
            calculateDirectionAngle(trail)
        }
        
        if (directionAngles.any { it > config.maxDirectionAngle }) {
            reset()
            return
        }
        
        // 检查轨迹相似度
        val similarity = calculateTrajectorySimilarity(fingerTrails.values.toList())
        
        if (similarity < config.minTrajectorySimilarity) {
            reset()
            return
        }
        
        // 所有检查通过，触发退出
        triggerExit()
    }
    
    private fun calculateDirectionAngle(trail: List<Point>): Float {
        if (trail.size < 2) return 90f
        
        val start = trail.first()
        val end = trail.last()
        
        val dx = end.x - start.x
        val dy = start.y - end.y // 向上为正
        
        // 计算与垂直向上方向的角度
        val angle = Math.toDegrees(atan2(abs(dx).toDouble(), dy.toDouble())).toFloat()
        
        return angle
    }
    
    private fun calculateTrajectorySimilarity(trails: List<List<Point>>): Float {
        if (trails.size != 3) return 0f
        
        // 提取轨迹向量
        val vectors = trails.map { trail ->
            val start = trail.first()
            val end = trail.last()
            Pair(end.x - start.x, start.y - end.y)
        }
        
        // 计算余弦相似度
        fun cosineSimilarity(v1: Pair<Float, Float>, v2: Pair<Float, Float>): Float {
            val dot = v1.first * v2.first + v1.second * v2.second
            val mag1 = sqrt(v1.first * v1.first + v1.second * v1.second)
            val mag2 = sqrt(v2.first * v2.first + v2.second * v2.second)
            return (dot / (mag1 * mag2)).toFloat()
        }
        
        val sim12 = cosineSimilarity(vectors[0], vectors[1])
        val sim23 = cosineSimilarity(vectors[1], vectors[2])
        val sim13 = cosineSimilarity(vectors[0], vectors[2])
        
        return minOf(sim12, sim23, sim13)
    }
    
    private fun triggerExit() {
        state = State.EXITING
        provideExitHapticFeedback() // 退出震动
        onPanicSwitchTriggered?.invoke()
        reset()
    }
    
    private fun reset() {
        state = State.IDLE
        fingerTrails.clear()
        arriveTimes.clear()
    }
    
    enum class State {
        IDLE, DETECTING, TRACKING, EXITING
    }
}
```

#### 3.2.4 参数调优方案

由于不同设备屏幕尺寸和用户习惯差异，参数需要可配置：

**配置来源优先级**:
1. 服务端下发的配置（远程配置）
2. 本地缓存的配置
3. 默认硬编码值

**配置文件示例**:

```json
{
  "gesture_config": {
    "n_fingers": 3,
    "start_region_ratio": 0.15,
    "max_arrive_time_diff_ms": 200,
    "min_swipe_distance_ratio": 0.25,
    "min_swipe_velocity_px_s": 300,
    "max_swipe_velocity_px_s": 3000,
    "max_direction_angle_deg": 30,
    "min_trajectory_similarity": 0.7
  },
  "device_overrides": {
    "small_screen": {
      "min_swipe_distance_ratio": 0.20
    },
    "large_screen": {
      "min_swipe_distance_ratio": 0.30
    }
  }
}
```

**自适应调整逻辑**:
- 首次使用时，引导用户完成一次校准手势
- 记录用户手势特征（平均速度、滑动距离）
- 动态调整参数以适应用户习惯

#### 3.2.5 子任务清单

| 子任务 | 描述 | 预估时间 |
|--------|------|----------|
| M1-002-A | 实现GestureDetector核心状态机 | 1天 |
| M1-002-B | 实现防误触检查逻辑（6个检查点） | 1天 |
| M1-002-C | 实现参数配置系统（本地+远程） | 0.5天 |
| M1-002-D | 实现手势校准引导UI | 0.5天 |
| M1-002-E | 多设备测试与参数调优 | 1天 |

**总计**: 4天

#### 3.2.6 验收标准

- [ ] 正确手势识别率 > 98%（100次正确手势测试）
- [ ] 误触发率 < 0.1%（1000次随机手势测试）
- [ ] 支持配置参数动态调整
- [ ] 在低端设备上延迟 < 50ms

---

### 3.3 M1-003: 退出流程与状态保存模块

#### 3.3.1 功能描述

当Panic Switch触发后，执行完整的退出流程，包括状态保存、资源清理、Launcher切换。

#### 3.3.2 退出流程时序

```
用户触发Panic Switch
         │
         ├────────────────────────────────────────┐
         │                                        │
         ↓                                        ↓
    [视觉反馈]                              [后台处理]
    显示退出动画                              │
    (0.5s淡出)                               │
                                             ↓
                                    ┌────────────────┐
                                    │ 1. 保存状态     │
                                    │    - 用户设置   │
                                    │    - 对话历史   │
                                    │    - 当前卡片   │
                                    │    - 后台任务   │
                                    └───────┬────────┘
                                            │
                                            ↓
                                    ┌────────────────┐
                                    │ 2. 停止服务     │
                                    │    - 停止语音服务│
                                    │    - 停止AI服务 │
                                    │    - 断开网络   │
                                    └───────┬────────┘
                                            │
                                            ↓
                                    ┌────────────────┐
                                    │ 3. 清理资源     │
                                    │    - 释放内存   │
                                    │    - 关闭文件   │
                                    │    - 取消定时器 │
                                    └───────┬────────┘
                                            │
                                            ↓
                                    ┌────────────────┐
                                    │ 4. 发送通知     │
                                    │    (状态栏提示) │
                                    └───────┬────────┘
                                            │
         ←───────────────────────────────────┘
         │
         ↓
    切换到原生Launcher
         │
         ↓
    Lobster进程终止
```

#### 3.3.3 状态保存规格

**保存内容清单**:

| 类别 | 数据 | 格式 | 大小估算 |
|------|------|------|----------|
| 用户设置 | preferences JSON | JSON | ~2KB |
| 对话历史 | 最近5条对话 | JSON | ~10KB |
| 当前卡片 | 卡片状态快照 | Protobuf | ~5KB |
| 后台任务 | 任务队列 | JSON | ~1KB |
| 运行时状态 | 进程状态标记 | Binary | ~100B |

**总计**: < 20KB

**存储位置**: 
- `/data/data/com.lobster.shell/files/state/exit_state.bin`

**存储格式**:
```protobuf
message ExitState {
    int64 timestamp = 1;
    UserPreferences preferences = 2;
    repeated DialogueHistory dialogues = 3;
    CardSnapshot current_card = 4;
    repeated BackgroundTask tasks = 5;
    bool has_unfinished_task = 6;
}

message UserPreferences {
    map<string, string> settings = 1;
}

message DialogueHistory {
    int64 timestamp = 1;
    string user_input = 2;
    string ai_response = 3;
}

message CardSnapshot {
    string card_type = 1;
    bytes card_data = 2;
}

message BackgroundTask {
    string task_id = 1;
    string task_type = 2;
    float progress = 3;
    bytes task_context = 4;
}
```

#### 3.3.4 退出动画设计

**视觉设计**:

```
时间轴: 0ms → 500ms

第0ms:
┌─────────────────────┐
│                     │
│   [当前界面]         │
│                     │
│                     │
└─────────────────────┘

第150ms:
┌─────────────────────┐
│░░░░░░░░░░░░░░░░░░░░░│
│░░░░░░░░░░░░░░░░░░░░░│
│░░░░░[当前界面]░░░░░░│
│░░░░░░░░░░░░░░░░░░░░░│
│░░░░░░░░░░░░░░░░░░░░░│
└─────────────────────┘
(半透明黑色遮罩)

第300ms:
┌─────────────────────┐
│▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓│
│▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓│
│▓▓▓▓[模糊界面]▓▓▓▓▓▓▓│
│▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓│
│▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓│
└─────────────────────┘
(界面模糊 + 更深遮罩)

第500ms:
┌─────────────────────┐
│█████████████████████│
│█████████████████████│
│█████████████████████│
│█████████████████████│
│█████████████████████│
└─────────────────────┘
(完全黑色)

然后立即显示原生Launcher
```

**动画参数**:
- 遮罩透明度: 0 → 0.5 → 1.0
- 模糊半径: 0 → 10px
- 动画曲线: easeInQuad
- 总时长: 500ms

#### 3.3.5 通知设计

**退出后通知**:

```
┌────────────────────────────────────────┐
│ 🛡️ Lobster已退出                       │
├────────────────────────────────────────┤
│ 点击重新启动                           │
│                                        │
│ [稍后提醒]              [立即重启]     │
└────────────────────────────────────────┘
```

**通知行为**:
- 显示时间: 退出后立即显示
- 持续时间: 5秒后自动消失（可手动滑掉）
- 点击"立即重启": 重新启动Lobster Shell
- 点击"稍后提醒": 1小时后再次提醒（可选）

#### 3.3.6 子任务清单

| 子任务 | 描述 | 预估时间 |
|--------|------|----------|
| M1-003-A | 实现状态保存逻辑（Protobuf序列化） | 1天 |
| M1-003-B | 实现退出动画（遮罩+模糊+淡出） | 1天 |
| M1-003-C | 实现Launcher切换逻辑 | 0.5天 |
| M1-003-D | 实现退出通知 | 0.5天 |

**总计**: 3天

#### 3.3.7 验收标准

- [ ] 退出时状态完整保存（无数据丢失）
- [ ] 退出动画流畅（60fps）
- [ ] 退出时间 < 1秒
- [ ] 通知正确显示
- [ ] 重启后状态恢复正常

---

### 3.4 M1-004: 交互规范验证测试用例

#### 3.4.1 测试矩阵

| 测试ID | 测试场景 | 预期结果 | 优先级 |
|--------|----------|----------|--------|
| TC-001 | 标准三指上滑手势 | 触发退出 | P0 |
| TC-002 | 三指依次触碰（间隔>200ms） | 不触发 | P0 |
| TC-003 | 三指在屏幕中间区域触碰后上滑 | 不触发 | P0 |
| TC-004 | 三指上滑距离不足 | 不触发 | P0 |
| TC-005 | 三指向不同方向滑动 | 不触发 | P1 |
| TC-006 | 三指滑动速度过慢 | 不触发 | P1 |
| TC-007 | 两指上滑 | 不触发 | P1 |
| TC-008 | 四指上滑 | 不触发 | P1 |
| TC-009 | 三指上滑中途取消 | 不触发 | P1 |
| TC-010 | 快速连续尝试三指上滑 | 仅第一次触发 | P2 |

#### 3.4.2 自动化测试脚本

```kotlin
@Test
fun testStandardThreeFingerSwipeUp() {
    val detector = PanicSwitchGestureDetector()
    var exitTriggered = false
    detector.onPanicSwitchTriggered = { exitTriggered = true }
    
    // 模拟标准三指上滑
    val events = listOf(
        MotionEvent.obtain(0, 0, MotionEvent.ACTION_DOWN, 540f, 1900f, 0),
        MotionEvent.obtain(0, 50, MotionEvent.ACTION_POINTER_DOWN, 360f, 1920f, 0),
        MotionEvent.obtain(0, 100, MotionEvent.ACTION_POINTER_DOWN, 720f, 1910f, 0),
        // ... 移动事件
        MotionEvent.obtain(0, 300, MotionEvent.ACTION_UP, 540f, 1380f, 0)
    )
    
    events.forEach { detector.onTouchEvent(it) }
    
    assertTrue(exitTriggered)
}

@Test
fun testSequentialFingerArrival() {
    val detector = PanicSwitchGestureDetector()
    var exitTriggered = false
    detector.onPanicSwitchTriggered = { exitTriggered = true }
    
    // 模拟三指依次触碰（间隔>200ms）
    val events = listOf(
        MotionEvent.obtain(0, 0, MotionEvent.ACTION_DOWN, 540f, 1900f, 0),
        MotionEvent.obtain(0, 250, MotionEvent.ACTION_POINTER_DOWN, 360f, 1920f, 0),
        MotionEvent.obtain(0, 500, MotionEvent.ACTION_POINTER_DOWN, 720f, 1910f, 0)
    )
    
    events.forEach { detector.onTouchEvent(it) }
    
    assertFalse(exitTriggered)
}
```

#### 3.4.3 手动测试Checklist

**设备**: _________________  
**测试人员**: _________________  
**日期**: _________________

| # | 测试项 | 通过 | 失败 | 备注 |
|---|--------|------|------|------|
| 1 | 标准手势触发退出 | ⬜ | ⬜ | |
| 2 | 退出动画流畅 | ⬜ | ⬜ | |
| 3 | 状态正确保存 | ⬜ | ⬜ | |
| 4 | 通知正确显示 | ⬜ | ⬜ | |
| 5 | 重启后状态恢复 | ⬜ | ⬜ | |
| 6 | 误触发测试（随机手势） | ⬜ | ⬜ | |

---

## 4. 技术规格

### 4.1 性能要求

| 指标 | 要求 | 测试方法 |
|------|------|----------|
| 手势识别延迟 | < 50ms | 从手指离开到触发 |
| 退出完成时间 | < 1s | 从触发到原生Launcher显示 |
| 状态保存时间 | < 100ms | 序列化+写入文件 |
| 内存占用 | < 10MB | Panic Switch Service常驻内存 |

### 4.2 可靠性要求

- Panic Switch Service独立进程运行
- 主进程崩溃时Panic Switch仍可响应
- 状态保存支持断电保护（fsync）

### 4.3 兼容性要求

| Android版本 | 支持状态 | 备注 |
|-------------|----------|------|
| Android 10 (API 29) | ✅ 支持 | 最低版本 |
| Android 11 (API 30) | ✅ 支持 | |
| Android 12 (API 31) | ✅ 支持 | |
| Android 13 (API 33) | ✅ 支持 | |
| Android 14 (API 34) | ✅ 支持 | 目标版本 |

---

## 5. 风险与缓解

### 5.1 技术风险

| 风险 | 概率 | 影响 | 缓解措施 |
|------|------|------|----------|
| 手势识别在不同设备表现差异 | 高 | 中 | 设备分级参数配置 |
| Android系统限制后台服务 | 中 | 高 | 使用Foreground Service |
| 状态保存失败 | 低 | 高 | 原子写入+备份机制 |

### 5.2 用户体验风险

| 风险 | 概率 | 影响 | 缓解措施 |
|------|------|------|----------|
| 用户不知道Panic Switch | 中 | 中 | OOBE重点讲解 |
| 用户误触发Panic Switch | 低 | 中 | 严格防误触逻辑 |
| 用户不知道如何重启Lobster | 中 | 低 | 通知引导 |

---

## 6. 附录

### 6.1 相关文档

- PRD v0.1 Draft: `/root/.openclaw/workspace/docs/prd_v0.1_draft.md`
- 设计规范: （待补充）
- API文档: （待补充）

### 6.2 变更历史

| 版本 | 日期 | 修订人 | 修订说明 |
|------|------|--------|----------|
| v1.0 | 2026-03-08 | PM_Agent_Lobster | 初稿创建 |

---

**文档结束**

---

*本开发任务单为Milestone 1的核心规格文档，请开发团队严格按照交互规范实现。*
