#!/usr/bin/env python3
"""Encounter: the phone dock, the Me page and the new name.

Run from the repository root before `xcodegen generate`, e.g.

    python3 encounter/apply.py

It copies `encounter/overlay/` over the checkout and rewrites the localization values, so the build
matches Encounter even when upstream has moved on. Idempotent: running it twice changes nothing.
"""
from __future__ import annotations

import pathlib
import re
import shutil
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
OVERLAY = pathlib.Path(__file__).resolve().parent / "overlay"

NEW_STRINGS = {
    "zh-Hans": {
        '"Me"': "我的",
        '"Navigation"': "导航",
        '"Your history, favorites and files, all in one place."': "播放历史、收藏、离线缓存、网盘和音乐，都在这里。",
        '"Pick up where you stopped"': "接着上次看到的地方",
        '"Shows, channels and songs you kept"': "收藏的影视、频道和歌曲",
        '"Episodes and movies kept offline"': "已下载的剧集和电影",
        '"Quark, UC and AList drives"': "夸克、UC 与 AList 网盘",
        '"Search, albums and playlists"': "搜索、专辑与歌单",
        '"Channels from your playlists"': "订阅里的直播频道",
        '"Pocket"': "邂逅",
        '"Resource Card Badge"': "资源卡片徽章",
        '"Import a Badge Pack by URL or from a local JSON file. Badges matching the video\'s parameters show above the player\'s seek bar."': "通过网址或本地 JSON 文件导入徽章包。匹配视频参数的徽章会显示在播放器进度条上方。",
        '"Paste Badge JSON URL"': "粘贴徽章 JSON 地址",
        '"Enter a Badge JSON URL"': "请输入徽章 JSON 地址",
        '"Enter a valid http(s) URL"': "请输入有效的 http(s) 地址",
        '"Couldn\'t import the Badge Pack (HTTP %d)"': "无法导入徽章包（HTTP %d）",
        '"Import Badge Pack from File"': "从文件导入徽章包",
        '"Couldn\'t read the Badge Pack file"': "无法读取徽章包文件",
        '"Couldn\'t read the Badge Pack file: %@"': "无法读取徽章包文件：%@",
        '"No badge rules found in this JSON"': "该 JSON 中没有徽章规则",
        '"Imported %d badge rules"': "已导入 %d 条徽章规则",
        '"Couldn\'t import the Badge Pack: %@"': "无法导入徽章包：%@",
        '"Imported Badge Packs"': "已导入的徽章包",
        '"Badge Pack"': "徽章包",
        '"%lld rules · cached"': "%lld 条规则 · 已缓存",
        '"Preview"': "预览",
        '"Import a Badge Pack to see the preview"': "导入徽章包后查看预览",
        '"No badges match these video parameters"': "没有徽章匹配这些视频参数",
        '"Every video parameter gets a built-in badge. An imported Badge Pack replaces the matching ones with its own artwork."': "每个视频参数都有一枚内置徽章。导入徽章包后，匹配的参数会替换为包内图片徽章。",
        '"Import"': "导入",
    },
    "zh-Hant": {
        '"Me"': "我的",
        '"Navigation"': "導覽",
        '"Your history, favorites and files, all in one place."': "播放歷史、收藏、離線快取、網盤和音樂，都在這裡。",
        '"Pick up where you stopped"': "接著上次看到的地方",
        '"Shows, channels and songs you kept"': "收藏的影視、頻道和歌曲",
        '"Episodes and movies kept offline"': "已下載的劇集和電影",
        '"Quark, UC and AList drives"': "夸克、UC 與 AList 網盤",
        '"Search, albums and playlists"': "搜尋、專輯與歌單",
        '"Channels from your playlists"': "訂閱裡的直播頻道",
        '"Pocket"': "邂逅",
        '"Resource Card Badge"': "資源卡片徽章",
        '"Import a Badge Pack by URL or from a local JSON file. Badges matching the video\'s parameters show above the player\'s seek bar."': "透過網址或本機 JSON 檔案匯入徽章包。符合影片參數的徽章會顯示在播放器進度列上方。",
        '"Paste Badge JSON URL"': "貼上徽章 JSON 網址",
        '"Enter a Badge JSON URL"': "請輸入徽章 JSON 網址",
        '"Enter a valid http(s) URL"': "請輸入有效的 http(s) 網址",
        '"Couldn\'t import the Badge Pack (HTTP %d)"': "無法匯入徽章包（HTTP %d）",
        '"Import Badge Pack from File"': "從檔案匯入徽章包",
        '"Couldn\'t read the Badge Pack file"': "無法讀取徽章包檔案",
        '"Couldn\'t read the Badge Pack file: %@"': "無法讀取徽章包檔案：%@",
        '"No badge rules found in this JSON"': "此 JSON 中沒有徽章規則",
        '"Imported %d badge rules"': "已匯入 %d 條徽章規則",
        '"Couldn\'t import the Badge Pack: %@"': "無法匯入徽章包：%@",
        '"Imported Badge Packs"': "已匯入的徽章包",
        '"Badge Pack"': "徽章包",
        '"%lld rules · cached"': "%lld 條規則 · 已快取",
        '"Preview"': "預覽",
        '"Import a Badge Pack to see the preview"': "匯入徽章包後查看預覽",
        '"No badges match these video parameters"': "沒有徽章符合這些影片參數",
        '"Every video parameter gets a built-in badge. An imported Badge Pack replaces the matching ones with its own artwork."': "每個影片參數都有一枚內建徽章。匯入徽章包後，符合的參數會替換為包內圖片徽章。",
        '"Import"': "匯入",
    },
    "ja": {
        '"Me"': "マイページ",
        '"Navigation"': "ナビゲーション",
        '"Your history, favorites and files, all in one place."': "履歴・お気に入り・ファイルをここにまとめています。",
        '"Pick up where you stopped"': "前回の続きから",
        '"Shows, channels and songs you kept"': "保存した作品・チャンネル・曲",
        '"Episodes and movies kept offline"': "オフライン保存したエピソードと映画",
        '"Quark, UC and AList drives"': "Quark・UC・AList のドライブ",
        '"Search, albums and playlists"': "検索・アルバム・プレイリスト",
        '"Channels from your playlists"': "プレイリストのチャンネル",
        '"Pocket"': "Encounter",
        '"Resource Card Badge"': "リソースカード バッジ",
        '"Import a Badge Pack by URL or from a local JSON file. Badges matching the video\'s parameters show above the player\'s seek bar."': "URL またはローカルの JSON ファイルからバッジパックを読み込みます。動画のパラメータに一致するバッジがシークバーの上に表示されます。",
        '"Paste Badge JSON URL"': "バッジ JSON の URL を貼り付け",
        '"Enter a Badge JSON URL"': "バッジ JSON の URL を入力",
        '"Enter a valid http(s) URL"': "有効な http(s) URL を入力してください",
        '"Couldn\'t import the Badge Pack (HTTP %d)"': "バッジパックを読み込めませんでした（HTTP %d）",
        '"Import Badge Pack from File"': "ファイルからバッジパックを読み込む",
        '"Couldn\'t read the Badge Pack file"': "バッジパック ファイルを読み込めませんでした",
        '"Couldn\'t read the Badge Pack file: %@"': "バッジパック ファイルを読み込めませんでした：%@",
        '"No badge rules found in this JSON"': "この JSON にバッジ ルールがありません",
        '"Imported %d badge rules"': "%d 件のバッジ ルールを読み込みました",
        '"Couldn\'t import the Badge Pack: %@"': "バッジパックを読み込めませんでした：%@",
        '"Imported Badge Packs"': "読み込んだバッジパック",
        '"Badge Pack"': "バッジパック",
        '"%lld rules · cached"': "%lld ルール · キャッシュ済み",
        '"Preview"': "プレビュー",
        '"Import a Badge Pack to see the preview"': "バッジパックを読み込むとプレビューが表示されます",
        '"No badges match these video parameters"': "これらの動画パラメータに一致するバッジがありません",
        '"Every video parameter gets a built-in badge. An imported Badge Pack replaces the matching ones with its own artwork."': "すべての動画パラメータに組み込みバッジが表示されます。バッジパックを読み込むと、一致するものがパックの画像に置き換わります。",
        '"Import"': "読み込み",
    },
}

VALUE_REPLACEMENTS = {"映匣": "邂逅", "Yingxia": "Encounter", "口袋": "邂逅"}


def copy_overlay() -> None:
    for source in OVERLAY.rglob("*"):
        if source.is_dir():
            continue
        target = ROOT / source.relative_to(OVERLAY)
        target.parent.mkdir(parents=True, exist_ok=True)
        shutil.copy2(source, target)
        print(f"overlay: {target.relative_to(ROOT)}")


def rewrite_strings() -> None:
    for lang, additions in NEW_STRINGS.items():
        path = ROOT / "Sources/TVCore/Resources" / f"{lang}.lproj" / "Localizable.strings"
        if not path.exists():
            print(f"skip {lang}: no {path.relative_to(ROOT)}")
            continue
        lines = path.read_text(encoding="utf-8").split("\n")
        output = []
        for line in lines:
            match = re.match(r'^(\s*"[^"]*"\s*=\s*")(.*)("\s*;.*)$', line)
            if match:
                value = match.group(2)
                for old, new in VALUE_REPLACEMENTS.items():
                    value = value.replace(old, new)
                line = match.group(1) + value + match.group(3)
            output.append(line)
        text = "\n".join(output)
        if lang == "zh-Hans":
            text = text.replace('"Library" = "资料库";', '"Library" = "资源库";')
        missing = [f"{key} = \"{value}\";" for key, value in additions.items() if f"{key} =" not in text]
        if missing:
            text = text.rstrip("\n") + "\n\n// Encounter: the phone dock and its Me page\n" + "\n".join(missing) + "\n"
        path.write_text(text, encoding="utf-8")
        print(f"strings: {lang} ({len(missing)} added)")


def main() -> int:
    if not (ROOT / "project.yml").exists():
        print("run this from the yingxia checkout", file=sys.stderr)
        return 1
    copy_overlay()
    rewrite_strings()
    print("Encounter applied.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
