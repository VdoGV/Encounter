<p align="center">
  <img src="encounter/branding/encounter-icon-rounded.png" width="132" height="132" alt="邂逅 Encounter 图标">
</p>

<h1 align="center">邂逅 · Encounter</h1>

<p align="center">
  <strong>一个影视播放器，也是一个音乐播放器</strong><br>
  基于 <a href="https://github.com/jo32/tvbox-silicon">jo32/tvbox-silicon（映匣 Yingxia）</a> 二次开发，保留 TVBox 的解析与播放能力，界面与信息架构整个重做。
</p>

<p align="center">
  <img alt="Version" src="https://img.shields.io/badge/version-1.6%20(16)-0A84FF">
  <img alt="Platforms" src="https://img.shields.io/badge/iOS%2017%2B-iPhone-0A84FF?logo=apple&logoColor=white">
  <img alt="SwiftUI" src="https://img.shields.io/badge/SwiftUI-native-0A84FF?logo=swift&logoColor=white">
  <img alt="License" src="https://img.shields.io/badge/license-GPL--3.0-8e8e93">
</p>

---

## 这是什么

「邂逅」是一个原生 SwiftUI 的 TVBox 客户端。导入 TVBox JSON 订阅之后，可以看点播、看直播、看网盘，也能听歌；订阅、收藏、历史与播放进度都留在本机。

上游把一整套播放内核（AVPlayer、JAR / JS 插件运行时、弹幕、DLNA）都做好了，本项目改的是**入口、页面与观感**：让它在 iPhone 上像一个自己做的 App，而不是移植来的控制台。

## 两个播放器

一个 App，两套播放器，用同一个手势切换。

- **影视**：默认进入的播放器。底栏四项 `发现 / 我的 / 资源库 / 设置` 收在同一颗胶囊里，右侧是独立的圆形**搜索**钮；播放视频时整条底栏会退场。
- **音乐**：独立的音乐播放器，只有音乐——搜索、歌单、正在播放都在这一界面里，右下角有一颗圆形音符按钮。
- **怎么切**：在「发现」上**按住 1 秒**（轻点仍是正常切页），弹出深色玻璃菜单，选「影视」或「音乐」。在音乐播放器里长按那颗音符按钮，会看到同一个菜单，用来切回影视。
- 音乐不再占「我的」的一个格子，它的入口只在这个菜单里。

## 播放界面

横屏播放时，控件都贴着画面边缘走，中间留给画面：

- **左上角是片名**：TMDB 有片名 logo 就显示 logo，没有就退回文件名；logo 只比文件名略大，不抢戏。
- **进度条上方是视频信息**：默认显示编码、分辨率、码率（如 `H265 / 4K / 2.9Mbps`）；导入徽章包后会换成匹配到的彩色徽章。
- **底栏**：播放 / 快退 / 快进 / 下一集在左，选集、倍速在右；竖屏的倍速只在顶部那一栏出现一次，横屏 watch 页不会同时冒出两个功能相同的按钮。
- **进度条与信息栏整体下移**，和底部按钮之间留白收紧，看起来更稳。

手势沿用常见习惯：单击唤出/收起控件，双击播放或暂停，左右滑调整进度，上下滑调亮度（左半屏）与音量（右半屏），双击侧边快进/快退（可在设置里开关）；按住画面可临时加速。控件与触摸可以一键锁定，防止误触。

**资源卡片徽章**：在「设置 › 资源卡片徽章」里粘贴一个 Xperience Badge Pack 的 JSON 地址即可导入。播放器按资源文件名做正则匹配，命中的徽章（4K、HDR10+、Atmos、REMUX、WEB-DL 等）会显示在进度条上方；没有导入包或没有匹配时，仍显示原来的视频编码标签。徽章图片在本地缓存，离线也能看。

画中画、DLNA 投屏与 Play On 接续播放都在；投屏或画中画时进度条预览不会再开第二个播放器。

## 资源库（点播源）

原来的点播源页面在这里重做成了「模块」：

- **一个订阅 = 一个模块**，每种订阅单独一张卡片。
- **两种视图**：方形卡片网格，或整行列表；右上角「编辑」菜单里切换，选择记在本机。
- **自定义排序**：同一个菜单里进入排序页，拖拽即可；聚合搜索的结果也按这个顺序排。
- **模块本身也是一个页面**：点进去是这个订阅下的所有源，同样有方形 / 列表两态，可隐藏个别源，也可单独排序。
- **详情与删除**：列表里向左滑，露出「详情」（绿）与「删除」（红）；方形卡片长按 1 秒弹出深色菜单，同样是这两项。删除前会再确认一次。
- **添加订阅**在这里，不在设置里：资源库右上角的加号。

## 搜索

搜索页分成两半，顶部「媒体库 / TMDB」分段切换：

- **媒体库**：内嵌全局搜索，搜索框下面常驻「聚合搜索 ▾」，可以选全部订阅一起搜，也可以只搜某一个库。
- **TMDB**：按片名与演职人员搜索，`电影和剧集 / 演职人员 / 更多` 三个胶囊常驻；「更多」里是条件搜索（类型、排序、评分、评价人数、题材、年份、地区、语言）。没输入之前不会发请求。
- 点结果直接进详情，点演员直接进演员页，再点作品进作品详情，逐层返回。

## 订阅怎么进来

- **添加订阅**：资源库右上角加号，粘贴 TVBox 地址或导入文件。
- **分享进来即可用**：把 `.json` / `.m3u` / `.txt` / `.js` / `.py` 从「文件」或分享表交给邂逅，会直接解析并加入，不再先问一次。
- **解析不了会说原因**：居中的毛玻璃卡片，写清是读不到文件、没有权限，还是里面没有可添加的订阅，并说明该给什么格式。
- **订阅文件选择器接受任何文件**：iOS 有时把 `.js` 标成 `public.data`，限定类型会让那一行点不动，所以类型判断放到复制之后做。

## 设置与更新

- 设置页顶部是图标、名字与版本，**没有「新版本已推出」的按钮**。
- 「软件更新」只检查：点一下联网查一次，用弹窗回答「已是最新」或「有新版本，说明在关于里」，不会跳到版本说明页。
- 「关于 › 版本新功能」读的是本仓库的 `releases.json`，不是上游的网站。
- 底栏固定四项，原来的底栏自定义编辑器、积分、反馈、Telegram、贡献者都去掉了。

## 还在的功能

直播与节目单、跨源聚合搜索、收藏、播放历史与继续观看、云盘（夸克 / UC / AList / 115 / 123）、离线下载、画中画、DLNA 投屏、Play On 接续播放、JAR / JS 插件、弹幕、小说与漫画、iCloud 同步（收藏、订阅、源顺序）、中英日四种语言。

## 安装

本项目只出**未签名 IPA**，用免费 Apple ID 自签侧载（证书 7 天，到期重签）。完整步骤见 [BUILD_IOS.md](BUILD_IOS.md)。

- 出包：GitHub Actions（`.github/workflows/build-ios-ipa.yml`），`macos-26` 跑 iOS 26 工具链，一次约 16–20 分钟，不需要 Mac。
- 触发：**只有手动触发**，往 `main` 推代码不会自动构建；在 Actions 页面点 “Run workflow”，或用 `gh workflow run build-ios-ipa.yml --repo VdoGV/Encounter --ref main`。
- 取包：构建完成后下载 `Encounter-unsigned-ipa` 这个 artifact，解压得到 `Encounter-1.0-x-unsigned.ipa`。
- 侧载：Sideloadly / AltStore / SideStore / ESign，任选其一。

## 仓库结构

| 路径 | 作用 |
| --- | --- |
| `encounter/apply.py` | 把 `overlay/` 覆盖到 checkout 上，并改写本地化字符串里的品牌名 |
| `encounter/overlay/` | 本项目的全部改动：`App/*.swift`、少量 `Sources/TVCore/*`、图标与 `project.yml` |
| `encounter/branding/` | 图标与字标母版 |
| `releases.json` | 「版本新功能」的数据源，改功能时同步更新 |
| `BUILD_IOS.md` | 构建与侧载说明 |
| `App/`、`Sources/`、`Runtime/` … | 上游原始结构，未改动的部分保持原样 |

改代码只需动 `encounter/overlay/`：先在本地跑 `python3 encounter/apply.py` 确认覆盖干净，再提交，最后手动触发构建。

## 致谢与许可证

上游为 [jo32/tvbox-silicon](https://github.com/jo32/tvbox-silicon)，其原始代码以 **GPL-3.0** 授权，版权归 jo32 及 Yingxia 贡献者所有；本项目作为其修改版，同样遵循 GPL-3.0。第三方组件（FongMi/TV、DexLoom、unidbg、Unicorn、QuickJS-ng 等）保留各自的许可证，详见 [THIRD_PARTY_NOTICES](Docs/THIRD_PARTY_NOTICES.md)。

## 免责声明

本项目只是播放器，不提供、不托管、不推荐任何媒体内容，显示的只是你自行添加的订阅。请只使用你有权访问的源。Apple TV、iPhone、iPad、Mac 是 Apple Inc. 的商标，本项目与 Apple 无关。
