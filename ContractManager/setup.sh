#!/bin/bash

echo "=== 合同管理器 - Xcode 项目设置工具 ==="
echo ""

PROJECT_NAME="ContractManager"

echo "🔍 检查环境..."

if ! command -v xcodebuild &> /dev/null; then
    echo "❌ 未找到 Xcode 命令行工具"
    echo "请先安装 Xcode 并运行: xcode-select --install"
    exit 1
fi

echo "✅ Xcode 命令行工具已安装"

if ! command -v xcodegen &> /dev/null; then
    echo ""
    echo "⚠️  未找到 xcodegen，尝试安装..."
    
    if ! command -v brew &> /dev/null; then
        echo "❌ 未找到 Homebrew"
        echo ""
        echo "请选择以下方法之一继续："
        echo ""
        echo "方法 1: 安装 Homebrew 和 xcodegen"
        echo "  /bin/bash -c \"\$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)\""
        echo "  brew install xcodegen"
        echo "  ./setup.sh"
        echo ""
        echo "方法 2: 手动创建 Xcode 项目 (推荐)"
        echo "  请查看 README.md 中的「方法一」详细说明"
        echo ""
        exit 1
    fi
    
    echo "📦 正在安装 xcodegen via Homebrew..."
    brew install xcodegen
fi

echo "✅ xcodegen 已就绪"

echo ""
echo "⚙️  生成 Xcode 项目..."
xcodegen generate

if [ -d "${PROJECT_NAME}.xcodeproj" ]; then
    echo ""
    echo "✅ Xcode 项目生成成功!"
    echo "📂 项目路径: $(pwd)/${PROJECT_NAME}.xcodeproj"
    
    echo ""
    echo "🚀 正在打开 Xcode 项目..."
    open "${PROJECT_NAME}.xcodeproj"
    
    echo ""
    echo "=== 项目已准备好 ==="
    echo "请在 Xcode 中完成以下设置："
    echo "1. 点击左侧项目文件 (ContractManager)"
    echo "2. 选择 TARGETS > ContractManager"
    echo "3. 进入 Signing & Capabilities 标签"
    echo "4. 选择你的开发团队 (Team)"
    echo "5. 按 Cmd + R 运行应用"
    echo ""
    echo "如果遇到任何问题，请查看 README.md 获取详细说明"
else
    echo ""
    echo "❌ 项目生成失败"
    echo "请查看 README.md 中的手动创建方法"
fi
