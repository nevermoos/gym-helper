# gym-helper（健身助手）

一款 iOS 健身辅助 App：用 **摄像头实时识别健身动作并自动计数**，同时读取 **iPhone 健康数据**（步数、心率、活动能量、锻炼记录等）形成可视化统计。橘黄主题、简洁现代、全设备端、无云端上传。

- 技术栈：Swift / SwiftUI + AVFoundation + Vision（人体姿态识别）+ HealthKit + Swift Charts
- 目标系统：iOS 17+
- 计数引擎：基于关节角度阈值状态机（数据驱动 11 种动作），支持腿部动作左右独立计数
- 健康：活动三环、步数、心率、锻炼记录、趋势图

## 快速开始

1. 用 Xcode（推荐 15+）打开 `gym-helper.xcodeproj`。
2. 选中 `gym-helper` target → Signing & Capabilities → 选择开发团队（HealthKit 已开启）。
3. 选**真机**运行（摄像头与 Vision 姿态识别、HealthKit 均依赖真机；模拟器仅可预览 UI）。

## 目录

```
Config/        工程配置（Info.plist、entitlements）
gym-helper/    源码（Track / Health / Stats / Charts / Profile / Shared / Resources）
gym-helper.xcodeproj
docs/          项目/产品/交互/技术文档 与 PRD
```

## 文档

| 文档 | 说明 |
| --- | --- |
| [docs/项目文档.md](docs/项目文档.md) | 项目简介、技术栈、目录、构建运行、权限 |
| [docs/产品文档.md](docs/产品文档.md) | 产品定位、用户、功能清单、边界 |
| [docs/交互文档.md](docs/交互文档.md) | 信息架构、各页交互、控件与状态 |
| [docs/技术文档.md](docs/技术文档.md) | 架构、计数算法、姿态管线、数据模型、HealthKit |
| [docs/PRD.md](docs/PRD.md) | 需求、用户故事、功能验收、路线图、风险 |

English version: [README.en.md](README.en.md)
