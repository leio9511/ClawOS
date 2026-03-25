#!/bin/bash
# 龙虾项目环境安装脚本
# 用于在 Mac 构建机上安装 Android 开发环境

set -e

echo "=== 龙虾项目环境安装 ==="

# 检查 Homebrew
if ! command -v brew &> /dev/null; then
    echo "安装 Homebrew..."
    /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
    
    # 添加到 PATH
    echo 'eval "$(/opt/homebrew/bin/brew shellenv)"' >> ~/.zprofile
    eval "$(/opt/homebrew/bin/brew shellenv)"
fi

echo "✓ Homebrew 已就绪"

# 安装 OpenJDK 17
echo "安装 OpenJDK 17..."
brew install openjdk@17

# 创建符号链接
sudo ln -sfn /opt/homebrew/opt/openjdk@17/libexec/openjdk.jdk /Library/Java/JavaVirtualMachines/openjdk-17.jdk

# 设置 JAVA_HOME
echo 'export JAVA_HOME=/opt/homebrew/opt/openjdk@17' >> ~/.zprofile
echo 'export PATH="$JAVA_HOME/bin:$PATH"' >> ~/.zprofile
export JAVA_HOME=/opt/homebrew/opt/openjdk@17
export PATH="$JAVA_HOME/bin:$PATH"

echo "✓ JDK 17 已安装"

# 安装 Android SDK 命令行工具
echo "安装 Android SDK..."
brew install --cask android-commandlinetools

# 设置 ANDROID_HOME
ANDROID_HOME=/opt/homebrew/share/android-commandlinetools
echo "export ANDROID_HOME=$ANDROID_HOME" >> ~/.zprofile
echo "export PATH=$PATH:$ANDROID_HOME/cmdline-tools/latest/bin" >> ~/.zprofile
echo "export PATH=$PATH:$ANDROID_HOME/platform-tools" >> ~/.zprofile

export ANDROID_HOME=$ANDROID_HOME

# 接受许可证
yes | sdkmanager --licenses

# 安装必要组件
sdkmanager "platform-tools" "platforms;android-34" "build-tools;34.0.0"

echo "✓ Android SDK 已安装"

# 验证安装
echo ""
echo "=== 验证安装 ==="
java -version
echo "JAVA_HOME: $JAVA_HOME"
echo "ANDROID_HOME: $ANDROID_HOME"

echo ""
echo "=== 安装完成 ==="
echo "请执行: source ~/.zprofile"
echo "然后: cd ~/Projects/LobsterApp && ./gradlew test"
