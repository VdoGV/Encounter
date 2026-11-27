# encounter/

「邂逅 / Encounter」的全部改动都收在这一个文件夹里，编译前由 `apply.py` 盖到上游代码上。

```
encounter/
├── apply.py          # 先把 overlay 覆盖过去，再改 .strings 的值（可重复执行）
└── overlay/
    ├── project.yml                 # 显示名 Encounter
    └── App/
        ├── RootView.swift          # 底栏模式、sheet 承接、路由
        ├── PhoneDock.swift         # 胶囊 + 独立搜索圆钮
        ├── MeView.swift            # 我的：历史/收藏/缓存/网盘/音乐/直播
        ├── MoreView.swift          # 系统底栏（iPad/mac/tv）的入口表
        ├── SitesView.swift         # 点播源页标题 → 资源库
        └── SettingsView.swift      # 删掉积分/反馈/Telegram/贡献者与底栏编辑器
```

用法：

```sh
python3 encounter/apply.py      # 在仓库根目录执行
xcodegen generate
```

注意：

- `overlay/` 是**整文件覆盖**，上游对同名文件的改动会被盖掉。要跟进上游的新功能，就重新对比 `overlay` 与上游版本再合并。
- `apply.py` 只动 `Sources/TVCore/Resources/*.lproj/Localizable.strings` 的**值**，不动键名，因此不会破坏上游新增的词条；缺的新词条会追加在文件末尾。
- 覆盖范围只有手机底栏和入口整理，iPad / Mac / tvOS 仍走系统标签栏与原来的「更多」页。
