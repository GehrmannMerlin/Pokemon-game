#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""把渲染出来的 `se_*.wav` 按类别归档成试玩版使用的目录结构。

上游只有 `se_ball_throw` / `se_m_flamethrower` 这种按宏命名的音效，没有「精灵球 /
战斗 / 技能 / 地图 / 道具 / 界面 / 特殊」的分层。本脚本用下面的清单做一次重命名归档：

    源（渲染结果）                        目标（游戏内资源）
    se_ball_throw.wav          →  sfx/ball/se_ball_throw.wav

清单是唯一的映射来源：`scripts/audio/sfx.gd` 里的 preload 路径必须与字典的 value 一致。

用法：
    python scripts/tools/render_pokeemerald_sfx.py --source third_party/pokeemerald_sound \
        --out .tmp_sfx $(...)
    python scripts/tools/archive_emerald_sfx.py --render .tmp_sfx --out assets/audio/sfx
"""

from __future__ import annotations

import argparse
import os
import shutil
import sys
import wave

# 类别 → {渲染文件名: 归档相对路径}
MANIFEST: dict[str, dict[str, str]] = {
    "精灵球": {
        "se_ball_throw": "ball/se_ball_throw",
        "se_ball_open": "ball/se_ball_open",
        "se_ball_trade": "ball/se_ball_recall",
        "se_ball": "ball/se_ball_shake",
        "se_ball_bounce_1": "ball/se_ball_bounce_1",
        "se_ball_bounce_2": "ball/se_ball_bounce_2",
        "se_ball_bounce_3": "ball/se_ball_bounce_3",
        "se_ball_bounce_4": "ball/se_ball_bounce_4",
        "se_ball_tray_enter": "ball/se_ball_tray_enter",
        "se_ball_tray_ball": "ball/se_ball_tray_ball",
        "se_ball_tray_exit": "ball/se_ball_tray_exit",
    },
    "战斗": {
        "se_effective": "battle/se_hit_normal",
        "se_super_effective": "battle/se_hit_super",
        "se_not_effective": "battle/se_hit_weak",
        "se_faint": "battle/se_faint",
        "se_low_health": "battle/se_low_health",
        "se_exp": "battle/se_exp",
        "se_exp_max": "battle/se_exp_max",
        "se_flee": "battle/se_flee",
        "se_bang": "battle/se_bang",
    },
    "技能": {
        "se_m_flamethrower": "move/se_move_fire",
        "se_m_ember": "move/se_move_fire_light",
        "se_m_fire_punch": "move/se_move_fire_punch",
        "se_m_flame_wheel": "move/se_move_fire_wheel",
        "se_m_heat_wave": "move/se_move_fire_wave",
        "se_m_sacred_fire": "move/se_move_fire_sacred",
        "se_m_surf": "move/se_move_water",
        "se_m_hydro_pump": "move/se_move_water_cannon",
        "se_m_bubble_beam": "move/se_move_water_beam",
        "se_m_bubble": "move/se_move_water_bubble",
        "se_m_waterfall": "move/se_move_water_wave",
        "se_m_thunderbolt": "move/se_move_electric",
        "se_m_thunder_wave": "move/se_move_electric_wave",
        "se_thunder": "move/se_move_electric_storm",
        "se_m_charge": "move/se_move_electric_charge",
        "se_m_blizzard": "move/se_move_ice",
        "se_m_icy_wind": "move/se_move_ice_wind",
        "se_m_hail": "move/se_move_ice_hail",
        "se_m_explosion": "move/se_move_explosion",
        "se_m_self_destruct": "move/se_move_self_destruct",
        "se_m_cut": "move/se_move_slash",
        "se_m_scratch": "move/se_move_scratch",
        "se_m_razor_wind": "move/se_move_razor",
    },
    "地图": {
        "se_door": "field/se_door",
        "se_wall_hit": "field/se_wall_hit",
        "se_ledge": "field/se_jump",
        "se_warp_in": "field/se_warp_in",
        "se_warp_out": "field/se_warp_out",
        "se_m_teleport": "field/se_teleport",
        "se_switch": "field/se_switch",
        "se_unlock": "field/se_unlock",
        "se_fall": "field/se_fall",
    },
    "道具": {
        "se_use_item": "item/se_item_use",
        "se_m_milk_drink": "item/se_item_heal",
        "se_m_heal_bell": "item/se_item_heal_bell",
        "se_itemfinder": "item/se_itemfinder",
    },
    "界面": {
        "se_select": "ui/se_select",
        "se_pin": "ui/se_confirm",
        "se_boo": "ui/se_cancel",
        "se_exit": "ui/se_exit",
        "se_click": "ui/se_click",
        "se_win_open": "ui/se_win_open",
        "se_save": "ui/se_save",
        "se_success": "ui/se_success",
        "se_failure": "ui/se_failure",
        "se_dex_scroll": "ui/se_dex_scroll",
        "se_dex_page": "ui/se_dex_page",
        "se_dex_search": "ui/se_dex_search",
        "se_card": "ui/se_card",
    },
    "特殊": {
        "se_shiny": "special/se_shiny",
        "se_egg_hatch": "special/se_egg_hatch",
        "se_orb": "special/se_orb",
        "se_field_poison": "special/se_status_poison",
        "se_m_toxic": "special/se_status_toxic",
        "se_m_confuse_ray": "special/se_status_confuse",
        "se_m_sing": "special/se_status_sleep",
    },
}


def wav_seconds(path: str) -> float:
    with wave.open(path, "rb") as handle:
        return handle.getnframes() / float(handle.getframerate())


def main() -> int:
    parser = argparse.ArgumentParser(description="按类别归档 pokeemerald 音效")
    parser.add_argument("--render", required=True, help="渲染输出目录（扁平）")
    parser.add_argument("--out", required=True, help="归档目标目录，例如 assets/audio/sfx")
    parser.add_argument("--check-only", action="store_true", help="只校验，不写文件")
    args = parser.parse_args()

    missing: list[str] = []
    copied = 0
    for category, mapping in MANIFEST.items():
        for source_name, relative in mapping.items():
            source = os.path.join(args.render, source_name + ".wav")
            target = os.path.join(args.out, relative + ".wav")
            if not os.path.exists(source):
                missing.append("%s（%s）" % (source_name, category))
                continue
            if args.check_only:
                continue
            os.makedirs(os.path.dirname(target), exist_ok=True)
            shutil.copyfile(source, target)
            copied += 1

    total = sum(len(mapping) for mapping in MANIFEST.values())
    for category, mapping in MANIFEST.items():
        print("%-4s %2d 个" % (category, len(mapping)))
    if missing:
        print("缺失 %d 个：%s" % (len(missing), "、".join(missing)))
        return 1
    if not args.check_only:
        print("归档完成：%d / %d 个文件写入 %s" % (copied, total, args.out))
        longest = max(wav_seconds(os.path.join(args.out, relative + ".wav"))
                      for mapping in MANIFEST.values() for relative in mapping.values())
        print("最长音效 %.2fs（自检上限 5.00s）" % longest)
    else:
        print("清单校验通过：%d 个" % total)
    return 0


if __name__ == "__main__":
    sys.exit(main())
