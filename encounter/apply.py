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
