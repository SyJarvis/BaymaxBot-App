# BaymaxBot

一个基于 SwiftUI 的 iOS 聊天应用，支持流式对话、多会话管理、图片/文件上传等功能。

## 项目简介

BaymaxBot 是一个现代化的 AI 聊天应用，采用 MVVM 架构模式，使用 SwiftData 进行本地数据持久化，支持与后端 API 的流式通信。

### 主要特性

- 📱 **现代化 UI**: 采用 SwiftUI 构建，支持侧边抽屉导航
- 💬 **流式对话**: 基于 SSE (Server-Sent Events) 的实时流式响应
- 📁 **多会话管理**: 支持创建、切换、删除多个对话会话
- 🖼️ **多媒体支持**: 支持图片和文件上传
- 💾 **本地持久化**: 使用 SwiftData 存储对话历史
- ⚙️ **可配置**: 支持自定义后端 API 地址

## 架构图

```
┌─────────────────────────────────────────────────────────────────┐
│                        BaymaxBot App                             │
├─────────────────────────────────────────────────────────────────┤
│                                                                 │
│  ┌───────────────┐    ┌───────────────┐    ┌───────────────┐  │
│  │   Views       │    │  ViewModels   │    │   Models      │  │
│  ├───────────────┤    ├───────────────┤    ├───────────────┤  │
│  │ ChatView      │◄──►│ ChatViewModel │◄──►│ Conversation  │  │
│  │ InputAreaView │    │ SettingsVM    │    │ Message       │  │
│  │ SettingsView  │    │ Conversation  │    │               │  │
│  │ Conversation  │    │ ListViewModel │    │               │  │
│  │ DrawerView    │    │               │    │               │  │
│  └───────────────┘    └───────────────┘    └───────────────┘  │
│         ▲                                          ▲          │
│         │                                          │          │
│  ┌──────┴──────────────────────────────────────────┴──────┐   │
│  │                    Services                            │   │
│  ├───────────────────────────────────────────────────────┤   │
│  │ ChatAPIService      │  ConversationService             │   │
│  │ SSEHandler          │  PersistenceController          │   │
│  └───────────────────────────────────────────────────────┘   │
│         ▲                                                    │
│         │ HTTP/SSE                                          │
│  ┌──────┴──────────────────┐                                │
│  │  Backend API Server     │                                │
│  │  (http://localhost:8080)│                                │
│  └─────────────────────────┘                                │
└─────────────────────────────────────────────────────────────────┘
```

## 目录结构

```
BaymaxBot/
├── BaymaxBot/
│   ├── App/                          # 应用入口
│   │   ├── BaymaxBotApp.swift        # 主应用文件
│   │   └── AppDelegate.swift         # 应用代理
│   │
│   ├── Models/                       # 数据模型
│   │   ├── SwiftData/                # SwiftData 模型
│   │   │   ├── PersistenceController.swift  # 数据持久化控制器
│   │   │   └── Conversation.swift    # 对话和消息模型
│   │   └── DTO/                      # 数据传输对象
│   │       └── StreamResponse.swift  # 流式响应模型
│   │
│   ├── ViewModels/                   # 视图模型
│   │   ├── ChatViewModel.swift       # 聊天视图模型
│   │   ├── SettingsViewModel.swift   # 设置视图模型
│   │   └── ConversationListViewModel.swift  # 对话列表视图模型
│   │
│   ├── Views/                        # 视图
│   │   ├── Chat/                     # 聊天相关视图
│   │   │   ├── ChatView.swift        # 聊天主视图
│   │   │   ├── InputAreaView.swift   # 输入区域视图
│   │   │   └── MessageBubbleView.swift # 消息气泡视图
│   │   ├── Conversation/             # 对话相关视图
│   │   │   └── ConversationDrawerView.swift  # 对话抽屉视图
│   │   ├── Settings/                 # 设置相关视图
│   │   │   └── SettingsView.swift    # 设置视图
│   │   └── Components/               # 通用组件
│   │       └── EmptyStateView.swift  # 空状态组件
│   │
│   ├── Services/                     # 服务层
│   │   ├── Network/                  # 网络服务
│   │   │   ├── ChatAPIService.swift  # 聊天 API 服务
│   │   │   └── SSEHandler.swift      # SSE 处理器
│   │   └── Persistence/              # 持久化服务
│   │       └── ConversationService.swift  # 对话服务
│   │
│   └── Utilities/                    # 工具类
│       └── Constants/
│           └── APIConstants.swift    # API 常量
│
└── README.md
```

## 文件功能说明

### App 层

| 文件 | 功能 |
|------|------|
| `BaymaxBotApp.swift` | 应用入口，配置数据持久化容器和主题色 |
| `AppDelegate.swift` | 应用生命周期管理 |

### Models 层

| 文件 | 功能 |
|------|------|
| `PersistenceController.swift` | SwiftData 容器管理，处理数据持久化 |
| `Conversation.swift` | 对话 (`Conversation`) 和消息 (`Message`) 数据模型 |
| `StreamResponse.swift` | SSE 流式响应的数据模型 |

### ViewModels 层

| 文件 | 功能 |
|------|------|
| `ChatViewModel.swift` | 聊天业务逻辑：发送消息、处理流式响应、管理会话 |
| `SettingsViewModel.swift` | 设置业务逻辑：API 配置、连接测试 |
| `ConversationListViewModel.swift` | 对话列表业务逻辑：搜索、删除、加载会话 |

### Views 层

#### 聊天模块
| 文件 | 功能 |
|------|------|
| `ChatView.swift` | 聊天主界面，包含消息列表、输入框、侧边抽屉 |
| `InputAreaView.swift` | 输入区域：文本输入、发送按钮、搜索/上传按钮 |
| `MessageBubbleView.swift` | 消息气泡展示：支持文本、图片、Markdown 渲染 |

#### 对话模块
| 文件 | 功能 |
|------|------|
| `ConversationDrawerView.swift` | 侧边抽屉：对话列表、搜索、设置入口 |

#### 设置模块
| 文件 | 功能 |
|------|------|
| `SettingsView.swift` | 设置界面：API 地址配置、连接测试、关于信息 |

#### 通用组件
| 文件 | 功能 |
|------|------|
| `EmptyStateView.swift` | 空状态占位视图 |

### Services 层

#### 网络服务
| 文件 | 功能 |
|------|------|
| `ChatAPIService.swift` | 聊天 API 封装：流式对话、健康检查 |
| `SSEHandler.swift` | SSE 流处理：解析服务器推送事件 |

#### 持久化服务
| 文件 | 功能 |
|------|------|
| `ConversationService.swift` | 对话 CRUD 操作、数据保存 |

### Utilities 层

| 文件 | 功能 |
|------|------|
| `APIConstants.swift` | API 地址、超时时间、应用版本等常量 |

## 技术栈

- **语言**: Swift 5.9+
- **UI 框架**: SwiftUI
- **数据持久化**: SwiftData
- **架构模式**: MVVM
- **最低版本**: iOS 17+

## 主要功能流程

### 发送消息流程

```
用户输入 → ChatViewModel.sendMessage()
         ↓
    创建用户消息 → 保存到 SwiftData
         ↓
    ChatAPIService.streamChat()
         ↓
    SSEHandler 处理流式响应
         ↓
    实时更新 UI 显示助手回复
         ↓
    更新会话元数据
```

### 侧边抽屉交互

```
点击菜单按钮 → 侧边栏滑出 (2/3 屏幕宽度)
              ↓
        主界面右移并缩小 (0.9x)
              ↓
        点击遮罩/选择对话 → 侧边栏关闭
```

## 配置说明

### API 地址配置

在设置页面配置后端 API 地址，默认为 `http://localhost:8080`

### API 端点

| 端点 | 方法 | 说明 |
|------|------|------|
| `/chat/stream` | POST | 流式对话接口 |
| `/health` | GET | 健康检查接口 |

## 开发说明

### 环境要求

- Xcode 15.0+
- iOS 17.0+
- Swift 5.9+

### 运行项目

1. 克隆项目到本地
2. 打开 `BaymaxBot.xcodeproj`
3. 选择目标设备或模拟器
4. 点击运行 (⌘R)

### 数据存储

对话数据存储在应用的 SwiftData 容器中，可通过以下位置访问：

```swift
let container = PersistenceController.shared.container
```

## 许可证

MIT License
