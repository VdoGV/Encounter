# 在 GitHub Actions 上构建「邂逅 Encounter」

这个仓库（`jo32/tvbox-silicon`，映匣 / Yingxia）上游没有现成的 iOS 出包流水线，而且它的 iOS 版要交叉编译一个 OpenJDK（跑 TVBox 的 JAR 插件源），本机编译要 1.5～2.5 小时。所以这里配了一条 GitHub Actions 流水线：**在你自己的 fork 上点一下，云端编译，最后下载一个未签名的 IPA**，再用免费 Apple ID 自签装到 iPhone。

## 一、这套文件做了什么

| 文件 | 作用 |
| --- | --- |
| `.github/workflows/build-ios-ipa.yml` | 在 macOS runner 上装工具链、编译 Java 宿主 / FFmpeg / LibASS / Node / Apple 运行时，最后打出 `Encounter-<版本>-<构建号>-unsigned.ipa` 并作为 artifact 上传（保留 30 天） |
| `encounter/apply.py` | 在编译前把「邂逅」的改造盖到上游代码上：底栏胶囊 + 搜索圆钮、把「更多」拆成资源库/我的、设置里删掉积分反馈等模块、App 名字改成 Encounter |
| `encounter/overlay/` | 上面那些改造的完整源码（`App/RootView.swift`、`App/PhoneDock.swift`、`App/MeView.swift` 等）。上游改动再快也不会冲突，脚本每次都会把它们覆盖回去 |
| `BUILD_IOS.md` | 本文件 |

改造清单（对着你的要求逐条实现）：

1. 名字：显示名 **Encounter**，中文界面里凡是「映匣」都显示为 **邂逅**（四种语言的值都换过了，键名不动）。
2. 底栏：`发现 / 我的 / 资源库 / 设置` 四项在同一个胶囊里，右边隔开一段距离一个圆形**搜索**钮 —— 整体就是横向的「▭ •」，像个感叹号。
3. 「更多」不再出现：原点播源页变成 **资源库**（`Library`，中文值改为「资源库」）。
4. 播放历史、收藏、离线缓存、网盘文件、音乐（还有直播）全部收进 **我的** 页，两列卡片，点了直接进对应页面。
5. **设置** 保留原样，只删掉：积分（账户/Pro 行）、反馈问题、Telegram 群组、贡献者。顺手也去掉了底栏自定义编辑器（新底栏是写死的，留着它没意义）。

## 二、上手（手机浏览器就能做完）

1. 打开 <https://github.com/jo32/tvbox-silicon>，右上角 **Fork**（默认 `main` 分支即可）。
2. 在你 fork 的仓库里上传三样东西：
   - 打开 `.github/workflows/` 目录 → **Add file → Create new file** → 文件名 `build-ios-ipa.yml` → 把我给你的这个 yml 全文粘进去。
   - 回到仓库根目录 → **Add file → Upload files**，把 `encounter` 整个文件夹（含 `apply.py`、`overlay/…`）拖进去。
   - 再上传一份 `BUILD_IOS.md`（可选，纯说明）。
3. 进 **Actions** 标签页 → 左边选 **Build unsigned IPA** → 右边 **Run workflow** → 分支选 `main` → 绿色按钮。
4. 等第一次跑完（**2～4 小时**是正常的，主要花在编译 Apple 运行时；之后有缓存，一般 20～40 分钟）。中途失败就看下面的「排错」。
5. 构建成功后，点进那次运行，页面底部 **Artifacts** 里下载 `Encounter-unsigned-ipa`，解压得到 `.ipa`（约 200～300 MB）。

> 想改代码：直接改 `encounter/overlay/` 里的文件再提交，就会自动重新触发构建（流水线也接受手动触发）。
> 想把 UI 改动做成 patch 文件而不是覆盖：删掉 `encounter/overlay/` 里同名文件，改用 `patches/*.patch`（`git format-patch` 生成），流水线在上游改动不大时也能干净应用——但上游一天几十个提交，覆盖方式更省心。

## 三、装到 iPhone（免费 Apple ID，7 天有效）

| 方式 | 需要电脑 | 说明 |
| --- | --- | --- |
| **Sideloadly** | 一台 Windows/Mac + 数据线，第一次要 | 最稳。装完把手机上的「开发者模式」打开（设置 → 隐私与安全性 → 开发者模式），7 天后用同一台电脑重新签名安装 |
| **AltStore / SideStore** | AltStore 要电脑；SideStore 配对一次后可纯手机续签 | 会自动帮你每 7 天重签，适合长期用 |
| **ESign / 轻松签** | 不需要 | 需要现成的证书（免费 Apple ID 也能在手机上生成企业/个人证书，但容易掉签） |

关键限制（免费 Apple ID 的硬规则，改不了）：

- 证书 **7 天过期**，到期 App 打不开，必须重新签名安装；同时最多 3 个自签 App。
- 第一次必须有一台电脑 + 数据线（Apple 的配对机制），之后 SideStore 可以纯手机续。
- 想长期不掉签只有两条路：每年 99 美元的开发者账号（证书 1 年），或者用 AltStore/SideStore 自动续签。

## 四、排错

| 现象 | 原因 / 处理 |
| --- | --- |
| `No Xcode with an iPhoneOS SDK >= 26` | 代码里用了 iOS 26 API，runner 的 Xcode 太旧。等 GitHub 更新 runner 镜像，或在 workflow 里换成 `runs-on: macos-26`（镜像上线后可用） |
| `package-apple-runtime.sh` 失败 | 内存/时间不够。重跑一次（缓存会续上已完成的部分）；必要时把 `timeout-minutes` 调大 |
| Release 构建报缺少 Node | `fetch-node-mobile.sh` 没跑成功（Release 不允许缺 Node），重跑该步或检查网络 |
| 构建成功但装不上 | IPA 未签名是正常的；用 Sideloadly 等工具签名后再装，别直接拖进 Finder |
| 装好后闪退 | 大概率是掉签（满 7 天）或证书被吊销，重新签名安装 |

## 五、合规

上游是 **GPL-3.0**。自己改、自己装完全没问题；一旦把改过的版本发给别人（公开分发），就要同样以 GPL-3.0 开源（把 fork 公开即可满足）。只是自用、不对外分发则没有这个义务。
