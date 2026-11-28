<p align="center">
  <img src="encounter/branding/encounter-icon-1024.png" width="132" height="132" alt="邂逅 Encounter 图标">
</p>

<h1 align="center">邂逅 · Encounter</h1>

<p align="center">
  <strong>我的 iOS 影视播放器</strong><br>
  基于 <a href="https://github.com/jo32/tvbox-silicon">jo32/tvbox-silicon（映匣 Yingxia）</a> 二次开发，保留全部 TVBox 能力，重做底栏与信息架构。
</p>

<p align="center">
  <img alt="Platforms" src="https://img.shields.io/badge/iOS%2017%2B-iPhone-0A84FF?logo=apple&logoColor=white">
  <img alt="SwiftUI" src="https://img.shields.io/badge/SwiftUI-native-0A84FF?logo=swift&logoColor=white">
  <img alt="License" src="https://img.shields.io/badge/license-GPL--3.0-8e8e93">
</p>

---

## 这是什么

「邂逅」是一个原生 SwiftUI 的 TVBox 播放器，玩法没变：导入 TVBox JSON 订阅，看直播、看点播、跨源搜索、多设备接续播放。改动集中在界面与入口，让它在 iPhone 上更像一个「自己的 App」，而不是移植来的控制器。

## 改了哪些

- **名字**：显示名 `Encounter`，中文界面统一显示「邂逅」。
- **底栏**：`发现 / 我的 / 资源库 / 设置` 四项收在同一个胶囊里，右侧单独一个圆形**搜索**钮，整体是横向的「▭ •」。
- **「更多」不再出现**：原来的点播源页面变成 **资源库**。
- **「我的」是新页面**：播放历史、收藏、离线缓存、网盘文件、音乐、直播都在这一页，两列卡片点击直达。
- **设置精简**：删掉积分、反馈问题、Telegram 群组、贡献者，以及底栏自定义编辑器（底栏已固定）。

其余照旧：直播指南、跨源搜索、收藏、云盘（夸克 / UC / AList）、Play On 接续播放、离线下载、AVPlayer 播放与画中画、JAR/JS 插件运行时、四种语言界面。

## 安装

本项目只出**未签名 IPA**，用免费 Apple ID 自签侧载（证书 7 天，到期重签）。构建与侧载的完整步骤见 [BUILD_IOS.md](BUILD_IOS.md)。

- 构建：GitHub Actions 一键出包（`.github/workflows/build-ios-ipa.yml`），不需要 Mac。
- 侧载：Sideloadly / AltStore / SideStore / ESign，任选其一。

## 仓库结构

| 路径 | 作用 |
| --- | --- |
| `encounter/` | 本项目的全部改动（`apply.py` + `overlay/`），编译前覆盖到上游代码上 |
| `BUILD_IOS.md` | 构建与侧载说明 |
| `App/`、`Sources/`、`Runtime/` … | 上游原始结构，未改动的部分保持原样 |

改代码只需动 `encounter/overlay/`，推上去会自动重新构建。

## 致谢与许可证

上游为 [jo32/tvbox-silicon](https://github.com/jo32/tvbox-silicon)，其原始代码以 **GPL-3.0** 授权，版权归 jo32 及 Yingxia 贡献者所有；本项目作为其修改版，同样遵循 GPL-3.0。第三方组件（FongMi/TV、DexLoom、unidbg、Unicorn、QuickJS-ng 等）保留各自的许可证，详见 [THIRD_PARTY_NOTICES](Docs/THIRD_PARTY_NOTICES.md)。

## 免责声明

本项目只是播放器，不提供、不托管、不推荐任何媒体内容，显示的只是你自行添加的订阅。请只使用你有权访问的源。Apple TV、iPhone、iPad、Mac 是 Apple Inc. 的商标，本项目与 Apple 无关。
