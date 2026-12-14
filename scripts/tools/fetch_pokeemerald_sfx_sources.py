#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""补齐 pokeemerald 音效渲染所需的源文件。

`third_party/pokeemerald_sound/` 只缓存了首批 40 个音效要用的 midi、3 个 voicegroup
与 42 个采样。要渲染更多音效时，需要用本脚本补齐：

* `sound/songs/midi/se_*.mid`
* `sound/voicegroups/*.inc`（`midi.cfg` 里 `-G` 指定的那一个）
* `sound/direct_sound_samples/*.wav`（voicegroup 里 `DirectSoundWaveData_*` 指向的采样）

上游 raw.githubusercontent.com 与 git 直连不可用，这里走 jsDelivr 的 gcore 镜像。
脚本只补缺，不覆盖，可重复执行。

用法：
    python scripts/tools/fetch_pokeemerald_sfx_sources.py --source third_party/pokeemerald_sound \
        se_m_flamethrower se_m_surf ...
"""

from __future__ import annotations

import argparse
import os
import re
import sys
import time
import urllib.error
import urllib.request

MIRRORS = [
    "https://gh-proxy.com/https://raw.githubusercontent.com/pret/pokeemerald/master/",
    "https://ghproxy.net/https://raw.githubusercontent.com/pret/pokeemerald/master/",
]
HEADERS = {"User-Agent": "Mozilla/5.0 (Windows NT 10.0; Win64; x64)"}


def download(relative_path: str, destination: str) -> bool:
    """下载单个文件；已存在且非空则跳过。返回是否真的下载了。"""
    if os.path.exists(destination) and os.path.getsize(destination) > 0:
        return False
    os.makedirs(os.path.dirname(destination) or ".", exist_ok=True)
    last_error: Exception | None = None
    payload = b""
    for attempt in range(4):   # 镜像偶发 5xx / 超时，重试即可
        mirror = MIRRORS[attempt % len(MIRRORS)]
        request = urllib.request.Request(mirror + relative_path, headers=HEADERS)
        try:
            with urllib.request.urlopen(request, timeout=90) as response:
                payload = response.read()
            if payload:
                break
            last_error = RuntimeError("空响应")
        except (urllib.error.URLError, urllib.error.HTTPError, TimeoutError, OSError) as error:
            last_error = error
            time.sleep(1.5 * (attempt + 1))
    if not payload:
        raise SystemExit("下载失败 %s：%s" % (relative_path, last_error))
    if not payload:
        raise SystemExit("下载到空文件 %s" % relative_path)
    temporary = destination + ".part"
    with open(temporary, "wb") as handle:
        handle.write(payload)
    os.replace(temporary, destination)
    return True


def parse_midi_cfg(source: str) -> dict[str, str]:
    """se_xxx.mid 行 → voicegroup 名（`-G` 后的内容）。"""
    path = os.path.join(source, "sound", "songs", "midi", "midi.cfg")
    table: dict[str, str] = {}
    for line in open(path, encoding="utf-8", errors="replace"):
        match = re.match(r"\s*(se_[A-Za-z0-9_]+)\.mid:\s*(.*)", line)
        if not match:
            continue
        group = re.search(r"-G_?([A-Za-z0-9_]+)", match.group(2))
        if group:
            table[match.group(1)] = group.group(1)
    return table


def parse_direct_sound_data(source: str) -> dict[str, str]:
    """DirectSoundWaveData_xxx 标签 → 采样文件名。

    上游的标签行以 `::` 结尾，`::` 之后才是 `.incbin`；只按单个冒号解析会漏掉全部条目。
    """
    path = os.path.join(source, "sound", "direct_sound_data.inc")
    table: dict[str, str] = {}
    label: str | None = None
    for raw in open(path, encoding="utf-8", errors="replace"):
        line = raw.split("@")[0].strip()
        if not line:
            continue
        if line.endswith("::"):
            label = line[:-2]
        elif line.startswith(".incbin") and label:
            match = re.search(r'"([^"]+)"', line)
            if match:
                table[label] = os.path.basename(match.group(1)).replace(".bin", "")
            label = None
    return table


def voicegroup_samples(path: str) -> list[str]:
    text = open(path, encoding="utf-8", errors="replace").read()
    return sorted(set(re.findall(r"DirectSoundWaveData_[A-Za-z0-9_]+", text)))


def main() -> int:
    parser = argparse.ArgumentParser(description="补齐 pokeemerald 音效源文件")
    parser.add_argument("--source", required=True, help="third_party/pokeemerald_sound")
    parser.add_argument("names", nargs="+", help="音效名，例如 se_m_surf")
    args = parser.parse_args()

    source = args.source
    groups = parse_midi_cfg(source)
    sounds = parse_direct_sound_data(source)
    downloaded = 0
    missing_groups: set[str] = set()

    for name in args.names:
        midi_rel = "sound/songs/midi/%s.mid" % name
        midi_path = os.path.join(source, midi_rel)
        if download(midi_rel, midi_path):
            downloaded += 1
            with open(midi_path, "rb") as handle:
                if handle.read(4) != b"MThd":
                    raise SystemExit("%s 不是合法 MIDI" % midi_rel)
        group = groups.get(name)
        if group is None:
            raise SystemExit("midi.cfg 里找不到 %s" % name)
        missing_groups.add(group)

    for group in sorted(missing_groups):
        inc_rel = "sound/voicegroups/%s.inc" % group
        inc_path = os.path.join(source, inc_rel)
        if download(inc_rel, inc_path):
            downloaded += 1
        for label in voicegroup_samples(inc_path):
            sample = sounds.get(label)
            if sample is None:
                # voicegroup 里可能有本项目未用到、direct_sound_data 未收录的标签
                print("跳过未收录采样标签 %s（%s）" % (label, group))
                continue
            wav_rel = "sound/direct_sound_samples/%s.wav" % sample
            if download(wav_rel, os.path.join(source, wav_rel)):
                downloaded += 1

    print("补齐完成：新增 %d 个文件；voicegroup = %s" % (downloaded, "、".join(sorted(missing_groups))))
    return 0


if __name__ == "__main__":
    sys.exit(main())
