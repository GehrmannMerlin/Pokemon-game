# -*- coding: utf-8 -*-
"""
Pokémon Showdown 道具图鉴图标归档脚本（可重复运行）

输入：
  原始数据/BattleItems.js      —— play.pokemonshowdown.com/data/items.js 原文件
  原始数据/items.json          —— 由 Node 从上述 JS 导出的 BattleItems 对象
  原始数据/itemicons-sheet.png —— play.pokemonshowdown.com/sprites/itemicons-sheet.png?v1
输出：
  资源文件/<分类>/<道具ID>.png
  清单/道具资源清单.csv / .json
  清单/站点无图标道具.csv

图标雪碧图规格：384 × 1152，单格 24 × 24，共 16 列 × 48 行；
道具的 spritenum 即格子序号（从 0 开始，col = n % 16，row = n // 16）。
"""
import csv
import json
import os
import sys
from collections import defaultdict

from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
RAW = os.path.join(ROOT, "原始数据")
OUT = os.path.join(ROOT, "资源文件")
MANIFEST_DIR = os.path.join(ROOT, "清单")

SHEET_URL = "https://play.pokemonshowdown.com/sprites/itemicons-sheet.png?v1"
DEX_ITEM_URL = "https://dex.pokemonshowdown.com/items/{id}"
SHEET_SIZE = (384, 1152)
CELL = 24
COLS = 16

# 分类（按优先级从高到低；每个道具只归入一个目录）
CATS = [
    ("01_树果", "树果"),
    ("02_超级石", "超级石"),
    ("03_原始回归宝珠", "原始回归宝珠"),
    ("04_Z纯晶", "Z纯晶"),
    ("05_属性石板", "属性石板"),
    ("06_存储碟", "存储碟"),
    ("07_记忆碟", "记忆碟"),
    ("08_属性宝石", "属性宝石"),
    ("09_精灵球", "精灵球"),
    ("10_招式记录TR", "招式记录TR"),
    ("11_进化与形态道具", "进化与形态道具"),
    ("12_化石", "化石"),
    ("13_属性增强道具", "属性增强道具"),
    ("14_讲究道具", "讲究道具"),
    ("15_训练强化道具", "训练强化道具"),
    ("16_其他携带道具", "其他携带道具"),
]

EVOLVE = set("""
firestone waterstone thunderstone leafstone moonstone sunstone shinystone duskstone dawnstone icestone
kingsrock metalcoat dragonscale upgrade dubiousdisc prismscale sachet whippeddream protector electirizer magmarizer
razorclaw razorfang reapercloth ovalstone deepseatooth deepseascale
metalalloy auspiciousarmor maliciousarmor blackaugurite peatblock galaricacuff galaricawreath
tartapple sweetapple syrupyapple crackedpot chippedpot unremarkableteacup masterpieceteacup
strawberrysweet berrysweet lovesweet starsweet cloversweet flowersweet ribbonsweet
griseousorb griseouscore adamantorb adamantcrystal lustrousorb lustrousglobe
rustedsword rustedshield cornerstonemask wellspringmask hearthflamemask
""".split())

FOSSIL = set("""
helixfossil domefossil oldamber rootfossil clawfossil skullfossil armorfossil coverfossil plumefossil
jawfossil sailfossil fossilizedbird fossilizedfish fossilizeddrake fossilizeddino
""".split())

TYPEBOOST = set("""
silkscarf pinkbow polkadotbow charcoal mysticwater seaincense waveincense magnet miracleseed roseincense
nevermeltice blackbelt poisonbarb softsand sharpbeak twistedspoon oddincense silverpowder hardstone
rockincense spelltag dragonfang blackglasses fairyfeather
""".split())

TRAIN = set("machobrace powerweight powerbracer powerbelt powerlens powerband poweranklet".split())

# 同时具有第二功能的道具，在备注中说明
MULTI_NOTE = {
    "metalcoat": "同时是钢属性增强道具",
    "kingsrock": "同时具有 10% 畏缩的携带效果",
    "deepseatooth": "同时是珍珠贝（Clamperl）特攻专享道具",
    "deepseascale": "同时是珍珠贝（Clamperl）特防专享道具",
    "upgrade": "同时是多边兽（Porygon）专享特攻/特防道具",
}


def classify(iid, it):
    if iid in FOSSIL:
        return "12_化石"
    if iid in EVOLVE:
        return "11_进化与形态道具"
    if it.get("isBerry"):
        return "01_树果"
    if it.get("megaStone"):
        return "02_超级石"
    if it.get("isPrimalOrb"):
        return "03_原始回归宝珠"
    if it.get("zMove"):
        return "04_Z纯晶"
    if it.get("onPlate") or iid in ("blankplate", "legendplate"):
        return "05_属性石板"
    if it.get("onDrive"):
        return "06_存储碟"
    if it.get("onMemory"):
        return "07_记忆碟"
    if it.get("isGem"):
        return "08_属性宝石"
    if it.get("isPokeball"):
        return "09_精灵球"
    if iid.startswith("tr") and iid[2:].isdigit():
        return "10_招式记录TR"
    if iid in TYPEBOOST:
        return "13_属性增强道具"
    if it.get("isChoice"):
        return "14_讲究道具"
    if iid in TRAIN:
        return "15_训练强化道具"
    return "16_其他携带道具"


def main():
    items = json.load(open(os.path.join(RAW, "items.json"), encoding="utf-8"))
    sheet = Image.open(os.path.join(RAW, "itemicons-sheet.png")).convert("RGBA")
    if sheet.size != SHEET_SIZE:
        raise SystemExit(f"雪碧图尺寸异常: {sheet.size}, 预期 {SHEET_SIZE}")

    # 统计同一 spritenum 被多少条道具共用
    sprite_members = defaultdict(list)
    for iid, it in items.items():
        if "spritenum" in it:
            sprite_members[it["spritenum"]].append(iid)

    if os.path.isdir(OUT):
        import shutil
        shutil.rmtree(OUT)
    os.makedirs(OUT)
    os.makedirs(MANIFEST_DIR, exist_ok=True)

    # 站点占位格（cell 0）单独保存，不计入道具图标
    ph_dir = os.path.join(OUT, "_站点占位图")
    os.makedirs(ph_dir, exist_ok=True)
    sheet.crop((0, 0, CELL, CELL)).save(os.path.join(ph_dir, "placeholder_question.png"))

    rows = []
    missing = []
    for iid, it in items.items():
        cat = classify(iid, it)
        name = it["name"]
        gen = it.get("gen", "")
        num = it.get("num", "")
        sp = it.get("spritenum")
        std = it.get("isNonstandard") or "标准"
        note = MULTI_NOTE.get(iid, "")
        if sp is not None:
            row, col = divmod(sp, COLS)
            x, y = col * CELL, row * CELL
            cell = sheet.crop((x, y, x + CELL, y + CELL))
            if cell.getchannel("A").getbbox() is None:
                raise SystemExit(f"空格子: {iid} spritenum={sp}")
            cat_dir = os.path.join(OUT, cat)
            os.makedirs(cat_dir, exist_ok=True)
            local_rel = f"资源文件/{cat}/{iid}.png"
            cell.save(os.path.join(OUT, cat, iid + ".png"))
            status = "已下载"
            src_url = f"{SHEET_URL}#cell={sp}"
            shared = len(sprite_members[sp])
            if shared > 1:
                others = [x for x in sprite_members[sp] if x != iid]
                note = (note + "；" if note else "") + f"官网与 {shared - 1} 条道具共用同一图标格（如 {', '.join(others[:3])}）"
            rows.append(dict(
                道具ID=iid, 道具名称=name, 分类=cat, 世代=gen, 图鉴编号=num,
                是否标准=std, spritenum=sp, 同图道具数=shared, 图标尺寸="24x24",
                本地路径=local_rel, 来源页面=DEX_ITEM_URL.format(id=iid), 图标来源=src_url,
                获取状态=status, 备注=note,
            ))
        else:
            rows.append(dict(
                道具ID=iid, 道具名称=name, 分类=cat, 世代=gen, 图鉴编号=num,
                是否标准=std, spritenum="", 同图道具数=0, 图标尺寸="",
                本地路径="", 来源页面=DEX_ITEM_URL.format(id=iid), 图标来源="",
                获取状态="站点无图标",
                备注="该道具在 Showdown 数据中无 spritenum，图鉴页显示 0 号格「?」占位图，站点未提供独立图标",
            ))
            missing.append(rows[-1])

    order = {c[0]: i for i, c in enumerate(CATS)}
    rows.sort(key=lambda r: (order[r["分类"]], int(r["图鉴编号"]) if str(r["图鉴编号"]).lstrip("-").isdigit() else 99999, r["道具ID"]))

    fields = ["序号", "道具ID", "道具名称", "分类", "世代", "图鉴编号", "是否标准", "spritenum",
              "同图道具数", "图标尺寸", "本地路径", "来源页面", "图标来源", "获取状态", "备注"]
    with open(os.path.join(MANIFEST_DIR, "道具资源清单.csv"), "w", encoding="utf-8-sig", newline="") as f:
        w = csv.DictWriter(f, fieldnames=fields)
        w.writeheader()
        for n, r in enumerate(rows, 1):
            r2 = {"序号": n, **r}
            w.writerow(r2)
    json_rows = [{"序号": n, **r} for n, r in enumerate(rows, 1)]
    with open(os.path.join(MANIFEST_DIR, "道具资源清单.json"), "w", encoding="utf-8") as f:
        json.dump(json_rows, f, ensure_ascii=False, indent=1)
    with open(os.path.join(MANIFEST_DIR, "站点无图标道具.csv"), "w", encoding="utf-8-sig", newline="") as f:
        w = csv.DictWriter(f, fieldnames=["道具ID", "道具名称", "分类", "世代", "来源页面", "获取状态", "备注"])
        w.writeheader()
        for r in missing:
            w.writerow({k: r[k] for k in w.fieldnames})

    from collections import Counter
    print("总条目:", len(rows))
    print("状态:", dict(Counter(r["获取状态"] for r in rows)))
    print("分类:")
    for k, v in sorted(Counter(r["分类"] for r in rows).items()):
        print(f"  {k}: {v}")
    print("唯一 spritenum:", len(set(r["spritenum"] for r in rows if r["spritenum"] != "")))
    print("无图标:", [r["道具ID"] for r in missing])


if __name__ == "__main__":
    main()
