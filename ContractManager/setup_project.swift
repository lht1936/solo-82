#!/usr/bin/env swift

import Foundation

print("=== 合同管理器 - Xcode 项目设置工具 ===\n")

let fileManager = FileManager.default
let currentDir = URL(fileURLWithPath: fileManager.currentDirectoryPath)
let projectName = "ContractManager"

func shell(_ command: String) -> String {
    let task = Process()
    let pipe = Pipe()
    
    task.standardOutput = pipe
    task.standardError = pipe
    task.arguments = ["-c", command]
    task.executableURL = URL(fileURLWithPath: "/bin/zsh")
    
    do {
        try task.run()
        let data = pipe.fileHandleForReading.readDataToEndOfFile()
        return String(data: data, encoding: .utf8) ?? ""
    } catch {
        return "Error: \(error)"
    }
}

print("🔍 检查环境...")

let xcodebuildResult = shell("which xcodebuild")
if xcodebuildResult.isEmpty {
    print("❌ 未找到 Xcode 命令行工具")
    print("请先安装 Xcode 并运行: xcode-select --install")
    exit(1)
}

print("✅ Xcode 命令行工具已安装")

let xcodegenResult = shell("which xcodegen")
if xcodegenResult.isEmpty {
    print("\n⚠️  未找到 xcodegen，尝试安装...")
    
    let brewResult = shell("which brew")
    if brewResult.isEmpty {
        print("❌ 未找到 Homebrew，请手动安装 xcodegen")
        print("或者按照 README.md 中的方法一手动创建项目")
        exit(1)
    }
    
    print("📦 正在安装 xcodegen via Homebrew...")
    let installResult = shell("brew install xcodegen")
    print(installResult)
}

print("✅ xcodegen 已就绪")

print("\n⚙️  生成 Xcode 项目...")
let generateResult = shell("xcodegen generate")
print(generateResult)

let projectPath = currentDir.appendingPathComponent("\(projectName).xcodeproj")
if fileManager.fileExists(atPath: projectPath.path) {
    print("✅ Xcode 项目生成成功!")
    print("\n📂 项目路径: \(projectPath.path)")
    
    print("\n🚀 正在打开 Xcode 项目...")
    shell("open \(projectPath.path)")
    
    print("\n=== 项目已准备好 ===")
    print("请在 Xcode 中:")
    print("1. 选择开发团队 (Signing & Capabilities)")
    print("2. 按 Cmd + R 运行应用")
} else {
    print("❌ 项目生成失败，请检查错误信息")
    print("或者按照 README.md 中的方法一手动创建项目")
}
