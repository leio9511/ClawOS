# 龙虾应用 (LobsterApp)

Android 应用项目 - 空壳结构，等待 PRD 终稿

## 项目结构

```
LobsterApp/
├── app/
│   ├── src/
│   │   ├── main/
│   │   │   ├── java/com/lobster/app/
│   │   │   │   ├── LobsterApplication.kt    # 应用入口
│   │   │   │   └── MainActivity.kt          # Launcher Activity
│   │   │   ├── res/                          # 资源文件
│   │   │   └── AndroidManifest.xml          # 清单文件 (含 Launcher)
│   │   ├── test/                             # 单元测试 (JVM)
│   │   └── androidTest/                      # 仪器测试 (Espresso)
│   ├── build.gradle.kts                      # 模块级构建配置
│   └── proguard-rules.pro                    # 混淆规则
├── gradle/
│   └── wrapper/
├── build.gradle.kts                          # 项目级构建配置
├── settings.gradle.kts                       # 项目设置
└── gradle.properties                         # Gradle 配置
```

## TDD 环境

### 单元测试 (JVM)
```bash
./gradlew test
```
- JUnit 4
- Mockito + Mockito Kotlin
- Google Truth (断言)
- Kotlin Coroutines Test
- Turbine (Flow 测试)
- Robolectric

### 仪器测试 (Android)
```bash
./gradlew connectedAndroidTest
```
- Espresso
- AndroidX Test
- Hilt Testing

## 环境要求

- JDK 17+
- Android SDK (compileSdk 34)
- Gradle 8.5 (通过 wrapper)

## 状态

✅ 项目结构已创建  
✅ AndroidManifest.xml 已配置 (Launcher 属性)  
✅ TDD 环境已建立  
⏳ 等待 PRD 终稿后实现业务逻辑  

---
*Created by Dev Agent - 2026-03-08*
