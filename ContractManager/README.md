# 合同管理器 - macOS App

一个本地运行的 macOS 合同管理应用，支持 PDF 和 Word 合同导入，OCR 智能识别，项目归档和到期提醒。

## 功能特性

- 📄 **文档导入**: 支持 PDF 和 Word (.docx) 格式
- 🔍 **OCR 识别**: 使用 Apple Vision 框架进行文字识别
- 🤖 **智能解析**: 自动提取甲乙方、金额、日期、到期时间、关键条款
- 📁 **项目归档**: 按项目分类管理合同
- 🔔 **到期提醒**: 合同到期前发送系统通知
- 🔒 **本地加密**: 所有数据使用 AES-256 加密存储在本地
- 📊 **数据管理**: CoreData 持久化存储

## 系统要求

- macOS 13.0 或更高版本
- Xcode 15.0 或更高版本
- Swift 5.9

## 项目结构

```
ContractManager/
├── ContractManager/
│   ├── ContractManagerApp.swift    # 应用入口
│   ├── Models/                     # 数据模型
│   │   ├── Contract+CoreDataClass.swift
│   │   ├── Project+CoreDataClass.swift
│   │   └── PersistenceController.swift
│   ├── Services/                   # 业务服务
│   │   ├── DocumentParserService.swift
│   │   ├── ContractInfoExtractor.swift
│   │   ├── EncryptionService.swift
│   │   ├── FileStorageService.swift
│   │   └── ReminderService.swift
│   ├── Views/                      # 视图层
│   │   ├── ContentView.swift
│   │   ├── ContractDetailView.swift
│   │   ├── ImportContractView.swift
│   │   └── NewProjectView.swift
│   └── Resources/                  # 资源文件
│       ├── ContractModel.xcdatamodeld/
│       ├── Info.plist
│       └── ContractManager.entitlements
└── README.md
```

## 快速开始

### 方法一：使用 Xcode 直接运行（推荐）

1. 打开 Xcode
2. 选择 `File` > `New` > `Project`
3. 选择 `macOS` > `App`，点击 Next
4. 填写项目信息：
   - Product Name: `ContractManager`
   - Interface: `SwiftUI`
   - Language: `Swift`
   - 勾选 `Use Core Data`
5. 将本项目中的源代码文件替换到新项目中
6. 确保添加以下 Frameworks:
   - PDFKit
   - Vision
   - UserNotifications
   - CoreData
   - Security
7. 配置 `Signing & Capabilities`:
   - 添加 `App Sandbox`
   - 启用 `User Selected File: Read/Write`
   - 启用 `Downloads Folder: Read/Write`
8. 按 `Cmd + R` 运行

### 方法二：使用 XcodeGen（如果已安装）

```bash
# 安装 XcodeGen
brew install xcodegen

# 进入项目目录
cd ContractManager

# 生成 Xcode 项目
xcodegen generate

# 打开项目
open ContractManager.xcodeproj
```

## 核心功能说明

### 1. 合同导入

- 支持拖放导入或文件选择器导入
- 自动检测文件格式（PDF / DOCX）
- 解析进度实时显示

### 2. OCR 文字识别

- 使用 Apple Vision 框架进行本地 OCR
- 支持中英文混合识别
- 扫描件 PDF 自动启用 OCR

### 3. 智能信息提取

自动提取以下信息：
- 甲方、乙方名称
- 合同金额和货币类型
- 签署日期和到期日期
- 关键条款（违约责任、保密条款等）

### 4. 项目管理

- 创建和管理项目分类
- 将合同归档到对应项目
- 按项目筛选查看合同

### 5. 到期提醒

- 自定义提前提醒天数（默认 30 天）
- 系统通知提醒
- 支持开启/关闭提醒

### 6. 数据加密

- 使用 AES-256-GCM 加密存储合同文件
- 加密密钥存储在 Keychain 中
- 所有数据仅保存在本地

## 使用说明

### 导入合同

1. 点击工具栏「导入合同」按钮或按 `Cmd + N`
2. 拖放 PDF 或 Word 文件到窗口，或点击「选择文件」
3. 等待文档解析和信息提取完成
4. 检查并编辑提取的信息
5. 选择所属项目（可选）
6. 设置提醒选项
7. 点击「保存」

### 创建项目

1. 在左侧边栏「项目」区域点击「新建项目」
2. 输入项目名称和描述
3. 点击「创建」

### 查看和编辑合同

1. 在合同列表中选择合同
2. 在右侧详情面板查看详细信息
3. 点击「编辑」按钮修改信息
4. 点击「预览」查看原始文档

### 管理提醒

1. 打开合同详情
2. 点击「编辑」
3. 在「提醒设置」中配置
4. 保存更改后自动更新提醒

## 数据存储位置

- 合同文件（加密）: `~/Library/Application Support/ContractManager/Contracts/`
- CoreData 数据库: `~/Library/Application Support/ContractManager/`
- 加密密钥: macOS Keychain

## 注意事项

1. **本地存储**: 所有数据仅保存在本地，请定期备份
2. **Word 文档**: 需要系统安装 `unzip` 命令（macOS 默认已安装）
3. **通知权限**: 首次使用需要授予通知权限
4. **文件访问**: 首次访问特定文件夹需要授权

## 许可证

本项目仅供学习和个人使用。
