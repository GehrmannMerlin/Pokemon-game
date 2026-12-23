# -*- coding: utf-8 -*-
"""Eevee Expo 资源 1667 (v21.1 Animated Trainer Intros [DBK Add-On]) 训练家美术资源分类、解包与清单生成。"""
import os
import zipfile, struct, json, csv, shutil, io, sys

_HERE = os.path.dirname(os.path.abspath(__file__))
OUT_ROOT = os.path.dirname(_HERE)
ZIP_PATH = os.path.join(OUT_ROOT, "原始压缩包", "Animated_Trainer_Intros.zip")
PAGE_URL = "https://eeveeexpo.com/resources/1667/"
TUTORIAL_URL = "https://lucidious89-tutorials.gitbook.io/deluxe-battle-kit-tutorial/deluxe-battle-kit-for-v21.1/add-on-tutorials/animated-trainer-intros"
MEDIAFIRE_URL = "https://www.mediafire.com/file/hfqiviurodsuigl/Animated_Trainer_Intros.zip/file"

GEN_FOLDER = {
    "RSE": ("第3世代_GBA", "红宝石·蓝宝石·绿宝石(RSE)"),
    "FRLG": ("第3世代_GBA", "火红·叶绿(FRLG)"),
    "DP": ("第4世代_NDS", "钻石·珍珠(DP)"),
    "Platinum": ("第4世代_NDS", "白金(Platinum)"),
    "HGSS": ("第4世代_NDS", "心金·魂银(HGSS)"),
    "BW": ("第5世代_NDS", "黑·白(BW)"),
    "BW2": ("第5世代_NDS", "黑2·白2(BW2)"),
    "GEN": ("跨世代_通用职业(Essentials)", "未标注单一版本(第3-5世代通用)"),
    "COMMON": ("通用_转场组件", "共用_非角色"),
}
GEN_LABEL = {
    "RSE": "第3世代", "FRLG": "第3世代", "DP": "第4世代", "Platinum": "第4世代", "HGSS": "第4世代",
    "BW": "第5世代", "BW2": "第5世代", "GEN": "跨世代", "COMMON": "通用（非角色）",
}
GAME_LABEL = {
    "RSE": "红宝石·蓝宝石·绿宝石(RSE)", "FRLG": "火红·叶绿(FRLG)", "DP": "钻石·珍珠(DP)",
    "Platinum": "白金(Platinum)", "HGSS": "心金·魂银(HGSS)", "BW": "黑·白(BW)", "BW2": "黑2·白2(BW2)",
    "GEN": "未标注单一版本(第3-5世代通用)", "COMMON": "共用_非角色",
}
TYPE_FRONT_ANIM = "正面立绘_动画序列帧"
TYPE_FRONT_STATIC = "正面立绘_单帧"
TYPE_BACK_ADAPT = "背面立绘_插件适配版(5帧条带)"
TYPE_BACK_RAW4 = "背面立绘_原版未剪辑(第4世代)"
TYPE_BACK_RAW5 = "背面立绘_原版未剪辑(第5世代)"
TYPE_MUGSHOT = "对战登场杯标(hgss_vs)"
TYPE_MUGSHOT_ROCKET = "对战登场杯标(hgss_vs_火箭队)"
TYPE_VS_TRAINER = "登场VS横条(vsTrainer)"
TYPE_VS_E4 = "登场VS横条(vsE4)"
TYPE_CHAMPION = "冠军登场转场立绘(champion_vs)"
TYPE_COMMON = "转场共用组件(非角色)"
TYPE_PLACEHOLDER = "引擎占位图"

PENDING_NOTE = "资源包未在文件内标注源游戏：通用职业为 Essentials 默认职业的 Gen4/5 或 FRLG 缩放替换"

# ---------------------------------------------------------------------------
# (角色ID) -> (game, role, 中文名/说明, 备注)
# ---------------------------------------------------------------------------
CHARS = {}
AUTO = set()

def add(cid, game, role, zh, note=""):
    CHARS[cid] = (game, role, zh, note)

# ---- Gen3 RSE ----
add("POKEMONTRAINER_Brendan", "RSE", "主角", "主角 Brendan（佑树）", "静态 64×64，Essentials 默认 FRLG/RSE 素材缩放保留")
add("POKEMONTRAINER_May", "RSE", "主角", "主角 May（小遥）", "静态 64×64，Essentials 默认素材缩放保留")
add("POKEMONTRAINER_Wally", "RSE", "劲敌", "劲敌 Wally（满充）", "正面为静态 64×64 默认素材；背面为插件新增适配版")
add("CHAMPION_Steven", "RSE", "冠军", "冠军 Steven（大吾）", "正面为动画序列帧；背面为插件新增适配版")

# ---- Gen3 RSE 馆主/冠军 ----
for _cid, _zh in [("LEADER_Roxanne","道馆馆主 Roxanne（杜娟）"),("LEADER_Brawly","道馆馆主 Brawly（藤树）"),
                  ("LEADER_Wattson","道馆馆主 Wattson（铁旋）"),("LEADER_Flannery","道馆馆主 Flannery（亚莎）"),
                  ("LEADER_Norman","道馆馆主 Norman（千里）"),("LEADER_Winona","道馆馆主 Winona（娜琪）"),
                  ("LEADER_Tate","道馆馆主 Tate（枫）"),("LEADER_Liza","道馆馆主 Liza（南）"),
                  ("LEADER_Wallace","道馆馆主 Wallace（米可利）"),("LEADER_Juan","道馆馆主 Juan（亚当）")]:
    add(_cid, "RSE", "道馆馆主" if "LEADER_" in _cid else "冠军", _zh, "丰缘地区，RSE 造型")

# ---- Gen3 FRLG ----
add("POKEMONTRAINER_Leaf", "FRLG", "主角", "主角 Leaf（叶子）", "静态 64×64，Essentials 默认素材缩放保留")
add("ELITEFOUR_Agatha", "FRLG", "四天王", "四天王 Agatha（菊子）", "静态 64×64，默认素材缩放保留（HGSS 未登场）")
add("ELITEFOUR_Lorelei", "FRLG", "四天王", "四天王 Lorelei（科拿）", "静态 64×64，默认素材缩放保留")
add("PROFESSOR", "FRLG", "博士/通用职业", "博士（大木博士，默认职业）", "静态 64×64，默认素材缩放保留")
add("PAINTER", "FRLG", "通用职业", "画家 Painter（默认职业）", "静态 64×64，默认素材缩放保留")
add("TUBER_F", "FRLG", "通用职业", "泳圈少女 Tuber♀（默认职业）", "静态 64×64，默认素材缩放保留")
add("TUBER_M", "FRLG", "通用职业", "泳圈少年 Tuber♂（默认职业）", "静态 64×64，默认素材缩放保留")
add("OLDMAN", "FRLG", "通用职业", "老爷爷 Old Man（默认背面）", "插件新增背面（FRLG 来源）")
add("POKEDUDE", "FRLG", "其他训练家", "宝可梦迷叔叔 Poké Dude（默认背面）", "插件新增背面（FRLG 来源）")

# ---- Gen4 DP ----
add("POKEMONTRAINER_Lucas", "DP", "主角", "主角 Lucas（明辉，DP 造型）")
add("POKEMONTRAINER_Dawn", "DP", "主角", "主角 Dawn（光辉，DP 造型）")
add("POKEMONTRAINER_Barry", "DP", "劲敌", "劲敌 Barry（阿驯，DP 造型）")
# ---- Gen4 Platinum ----
add("POKEMONTRAINER_Lucas_1", "Platinum", "主角", "主角 Lucas（白金造型）", "文件名后缀 _1 对应白金换装")
add("POKEMONTRAINER_Dawn_1", "Platinum", "主角", "主角 Dawn（白金造型）", "文件名后缀 _1 对应白金换装")
add("POKEMONTRAINER_Barry2", "Platinum", "劲敌", "劲敌 Barry（白金造型）", "Barry2 对应白金换装")
add("LEADER_Roark", "Platinum", "道馆馆主", "道馆馆主 Roark（瓢太）")
add("LEADER_Gardenia", "Platinum", "道馆馆主", "道馆馆主 Gardenia（菜种）")
add("LEADER_Maylene", "Platinum", "道馆馆主", "道馆馆主 Maylene（阿李）")
add("LEADER_Wake", "Platinum", "道馆馆主", "道馆馆主 Crasher Wake（吉宪）")
add("LEADER_Fantina", "Platinum", "道馆馆主", "道馆馆主 Fantina（梅丽莎）", "按白金造型归档")
add("LEADER_Byron", "Platinum", "道馆馆主", "道馆馆主 Byron（东瓜）")
add("LEADER_Candice", "Platinum", "道馆馆主", "道馆馆主 Candice（小菘）")
add("LEADER_Volkner", "Platinum", "道馆馆主", "道馆馆主 Volkner（电次）")
add("ELITEFOUR_Aaron", "Platinum", "四天王", "四天王 Aaron（阿柳）")
add("ELITEFOUR_Bertha", "Platinum", "四天王", "四天王 Bertha（菊野）")
add("ELITEFOUR_Flint", "Platinum", "四天王", "四天王 Flint（大叶）")
add("ELITEFOUR_Lucian", "Platinum", "四天王", "四天王 Lucian（悟松）")
add("CHAMPION_Cynthia", "Platinum", "冠军", "冠军 Cynthia（竹兰）")
add("GALACTICBOSS", "Platinum", "反派", "银河队首领 Cyrus（赤日）")
add("TEAMGALACTIC_M", "Platinum", "反派", "银河队手下（男）")
add("TEAMGALACTIC_F", "Platinum", "反派", "银河队手下（女）")
add("FRONTIERBRAIN_Palmer", "Platinum", "对战设施", "对战塔大君 Palmer（桄榔）")
add("FRONTIERBRAIN_Thorton", "Platinum", "对战设施", "对战工厂厂长 Thorton（捱）")
add("FRONTIERBRAIN_Dahlia", "Platinum", "对战设施", "对战轮盘女皇 Dahlia")
add("FRONTIERBRAIN_Darach", "Platinum", "对战设施", "对战城堡城主 Darach")
add("FRONTIERBRAIN_Argenta", "Platinum", "对战设施", "对战舞台女皇 Argenta")
add("POKEMONTRAINER_Cheryl", "Platinum", "同行伙伴", "同行伙伴 Cheryl（DPPt）")
add("POKEMONTRAINER_Mira", "Platinum", "同行伙伴", "同行伙伴 Mira（DPPt）")
add("POKEMONTRAINER_Marley", "Platinum", "同行伙伴", "同行伙伴 Marley（DPPt）")
add("POKEMONTRAINER_Buck", "Platinum", "同行伙伴", "同行伙伴 Buck（DPPt）")
add("POKEMONTRAINER_Riley", "Platinum", "同行伙伴", "同行伙伴 Riley（DPPt）")
# ---- Gen4 HGSS ----
add("POKEMONTRAINER_Ethan", "HGSS", "主角", "主角 Ethan（金）", "文件名无后缀版本与 _1 版本并存，包内未标注二者差异")
add("POKEMONTRAINER_Ethan_1", "HGSS", "主角", "主角 Ethan（变体 _1）", "_1 变体含义包内未标注")
add("POKEMONTRAINER_Lyra", "HGSS", "主角", "主角 Lyra（琴音）", "文件名无后缀版本与 _1 版本并存，包内未标注二者差异")
add("POKEMONTRAINER_Lyra_1", "HGSS", "主角", "主角 Lyra（变体 _1）", "_1 变体含义包内未标注")
add("POKEMONTRAINER_Silver", "HGSS", "劲敌", "劲敌 Silver（银）")
add("POKEMONTRAINER_Red", "HGSS", "冠军", "冠军 Red（赤红，白银山）", "亦登场于 BW2 世界锦标赛；正面/背面按 HGSS 精灵归档")
add("LEADER_Falkner", "HGSS", "道馆馆主", "道馆馆主 Falkner（阿速）")
add("LEADER_Bugsy", "HGSS", "道馆馆主", "道馆馆主 Bugsy（阿笔）")
add("LEADER_Whitney", "HGSS", "道馆馆主", "道馆馆主 Whitney（小茜）")
add("LEADER_Morty", "HGSS", "道馆馆主", "道馆馆主 Morty（松叶）")
add("LEADER_Chuck", "HGSS", "道馆馆主", "道馆馆主 Chuck（阿四）")
add("LEADER_Jasmine", "HGSS", "道馆馆主", "道馆馆主 Jasmine（阿蜜）")
add("LEADER_Pryce", "HGSS", "道馆馆主", "道馆馆主 Pryce（柳伯）")
add("LEADER_Clair", "HGSS", "道馆馆主", "道馆馆主 Clair（小椿）")
add("LEADER_Janine", "HGSS", "道馆馆主", "道馆馆主 Janine（阿杏）")
add("LEADER_Brock", "HGSS", "道馆馆主", "道馆馆主 Brock（小刚）", "HGSS 关都馆主造型；包内未标注源版本")
add("LEADER_Misty", "HGSS", "道馆馆主", "道馆馆主 Misty（小霞）", "HGSS 关都馆主造型；包内未标注源版本")
add("LEADER_Surge", "HGSS", "道馆馆主", "道馆馆主 Lt. Surge（马志士）", "HGSS 关都馆主造型；包内未标注源版本")
add("LEADER_Erika", "HGSS", "道馆馆主", "道馆馆主 Erika（莉佳）", "HGSS 关都馆主造型；包内未标注源版本")
add("LEADER_Koga", "HGSS", "道馆馆主", "道馆馆主 Koga（阿桔）", "HGSS 关都馆主造型；包内未标注源版本")
add("LEADER_Sabrina", "HGSS", "道馆馆主", "道馆馆主 Sabrina（娜姿）", "HGSS 关都馆主造型；包内未标注源版本")
add("LEADER_Blaine", "HGSS", "道馆馆主", "道馆馆主 Blaine（夏伯）", "HGSS 关都馆主造型；包内未标注源版本")
add("LEADER_Giovanni", "HGSS", "道馆馆主", "道馆馆主 Giovanni（坂木）", "HGSS 关都馆主造型；包内未标注源版本")
add("ELITEFOUR_Will", "HGSS", "四天王", "四天王 Will（一树）")
add("ELITEFOUR_Karen", "HGSS", "四天王", "四天王 Karen（梨花）")
add("ELITEFOUR_Bruno", "HGSS", "四天王", "四天王 Bruno（希巴）")
add("ELITEFOUR_Lance", "HGSS", "四天王", "四天王 Lance（渡）", "HGSS 四天王；插件另新增其背面适配版")
add("ROCKETADMIN_Archer", "HGSS", "反派", "火箭队干部 Archer")
add("ROCKETADMIN_Ariana", "HGSS", "反派", "火箭队干部 Ariana")
add("ROCKETADMIN_Proton", "HGSS", "反派", "火箭队干部 Proton", "教程文字写作 Photon，压缩包文件名为 Proton")
add("ROCKETADMIN_Petrel", "HGSS", "反派", "火箭队干部 Petrel")
add("ROCKETBOSS", "HGSS", "反派", "火箭队老大 Giovanni（坂木）")
add("RIVAL1", "HGSS", "通用劲敌", "通用劲敌 RIVAL1", "Essentials 默认劲敌职业，包内未标注对应具体角色；此处为 HGSS 登场杯标素材")

# ---- Gen5 BW ----
add("POKEMONTRAINER_Hilbert", "BW", "主角", "主角 Hilbert（斗也）")
add("POKEMONTRAINER_Hilbert_1", "BW", "主角", "主角 Hilbert（Wonder Launcher 造型）", "_1 对应教程所列 Wonder Launcher 版本")
add("POKEMONTRAINER_Hilda", "BW", "主角", "主角 Hilda（斗子）")
add("POKEMONTRAINER_Hilda_1", "BW", "主角", "主角 Hilda（Wonder Launcher 造型）", "_1 对应教程所列 Wonder Launcher 版本")
add("POKEMONTRAINER_Cheren", "BW", "劲敌", "劲敌 Cheren（黑连，BW）")
add("POKEMONTRAINER_Bianca", "BW", "劲敌", "劲敌 Bianca（白露，BW）")
add("POKEMONTRAINER_N", "BW", "反派", "N（等离子队之王）")
add("PROFESSOR_Juniper", "BW", "博士", "博士 Juniper（红豆杉博士）", "仅提供背面适配版")
add("LEADER_Cilan", "BW", "道馆馆主", "道馆馆主 Cilan（天桐）")
add("LEADER_Chili", "BW", "道馆馆主", "道馆馆主 Chili（伯特）")
add("LEADER_Cress", "BW", "道馆馆主", "道馆馆主 Cress（寇恩）")
add("LEADER_Lenora", "BW", "道馆馆主", "道馆馆主 Lenora（芦荟）")
add("LEADER_Burgh", "BW", "道馆馆主", "道馆馆主 Burgh（亚堤）")
add("LEADER_Elesa", "BW", "道馆馆主", "道馆馆主 Elesa（小菊儿，BW 造型）")
add("LEADER_Clay", "BW", "道馆馆主", "道馆馆主 Clay（菊老大）")
add("LEADER_Skyla", "BW", "道馆馆主", "道馆馆主 Skyla（风露）")
add("LEADER_Brycen", "BW", "道馆馆主", "道馆馆主 Brycen（哈奇库）")
add("LEADER_Drayden", "BW", "道馆馆主", "道馆馆主 Drayden（夏卡）")
add("LEADER_Iris", "BW", "道馆馆主", "道馆馆主 Iris（艾莉丝，BW）")
add("ELITEFOUR_Shauntal", "BW", "四天王", "四天王 Shauntal（婉龙）")
add("ELITEFOUR_Marshal", "BW", "四天王", "四天王 Marshal（连武）")
add("ELITEFOUR_Grimsley", "BW", "四天王", "四天王 Grimsley（越橘）")
add("ELITEFOUR_Caitlin", "BW", "四天王", "四天王 Caitlin（嘉德丽雅）")
add("CHAMPION_Alder", "BW", "冠军", "冠军 Alder（阿戴克）")
add("PLASMABOSS", "BW", "反派", "等离子队首领 Ghetsis（魁奇思，BW）")
add("TEAMPLASMA_M", "BW", "反派", "等离子队手下（男，BW 造型）")
add("TEAMPLASMA_F", "BW", "反派", "等离子队手下（女，BW 造型）")
add("SUBWAYBOSS_Ingo", "BW", "对战设施", "对战地铁总控 Ingo（北尚）", "BW/BW2 均登场，按 BW 归档")
add("SUBWAYBOSS_Emmet", "BW", "对战设施", "对战地铁总控 Emmet（南厦）", "BW/BW2 均登场，按 BW 归档")
# ---- Gen5 BW2 ----
add("POKEMONTRAINER_Nate", "BW2", "主角", "主角 Nate（共平）")
add("POKEMONTRAINER_Nate_1", "BW2", "主角", "主角 Nate（Wonder Launcher 造型）", "_1 对应教程所列 Wonder Launcher 版本")
add("POKEMONTRAINER_Rosa", "BW2", "主角", "主角 Rosa（鸣依）")
add("POKEMONTRAINER_Rosa_1", "BW2", "主角", "主角 Rosa（Wonder Launcher 造型）", "_1 对应教程所列 Wonder Launcher 版本")
add("POKEMONTRAINER_Hugh", "BW2", "劲敌", "劲敌 Hugh（修）")
add("POKEMONTRAINER_Bianca2", "BW2", "劲敌/助手", "Bianca（BW2 造型）")
add("POKEMONTRAINER_Colress", "BW2", "反派", "阿克罗玛 Colress（等离子队）", "BW2 主要登场，按 BW2 归档")
add("LEADER_Cheren", "BW2", "道馆馆主", "道馆馆主 Cheren（黑连，BW2）")
add("LEADER_Roxie", "BW2", "道馆馆主", "道馆馆主 Roxie（霍米加）")
add("LEADER_Marlon", "BW2", "道馆馆主", "道馆馆主 Marlon（西子伊）")
add("LEADER_Elesa2", "BW2", "道馆馆主", "道馆馆主 Elesa（小菊儿，BW2 造型）", "文件名 Elesa2 对应 BW2 换装")
add("CHAMPION_Iris", "BW2", "冠军", "冠军 Iris（艾莉丝，BW2）")
add("PLASMABOSS2", "BW2", "反派", "等离子队首领 Ghetsis（魁奇思，BW2）", "文件 46 帧，另含 2 套造型序列")
add("TEAMPLASMA2_M", "BW2", "反派", "新等离子队手下（男，BW2 造型）")
add("TEAMPLASMA2_F", "BW2", "反派", "新等离子队手下（女，BW2 造型）")
add("TEAMPLASMA_Rood", "BW2", "反派", "新等离子队 Rood")
add("TEAMPLASMA_Zinzolin", "BW2", "反派", "新等离子队 Zinzolin（维奥）")
add("SHADOWTRIAD", "BW2", "反派", "暗影三人组 Shadow Triad", "BW/BW2 均登场，按 BW2 归档")
add("BOSSTRAINER_Benga", "BW2", "其他训练家", "Boss 训练家 Benga", "BW2 对战树/黑塔白树相关角色")
add("RIVAL2", "GEN", "通用劲敌", "通用劲敌 RIVAL2", "Essentials 默认劲敌职业，包内未标注对应具体角色")

# 通用职业（跨世代，未标注单一版本）
GENERIC = """AROMALADY ARTIST BACKERS_F BACKERS_M BACKPACKER_F BACKPACKER_M BAKER BEAUTY BIKER BIRDKEEPER
BLACKBELT BUGCATCHER BURGLAR CAMPER CHANNELER CLERK2_M CLERK_F CLERK_M COOLCOUPLE COOLTRAINER_F COOLTRAINER_M
CRUSHGIRL CRUSHKIN CUEBALL CYCLIST_F CYCLIST_M DANCER DEPOTAGENT DOCTOR ENGINEER FISHERMAN GAMBLER GENTLEMAN
GUITARIST HARLEQUIN HIKER HOOLIGANS HOOPSTER INFIELDER JANITOR JUGGLER LADY LASS LEADERS LINEBACKER MAID
MUSICIAN NURSE NURSERYAIDE PARASOLLADY PICNICKER PILOT POKEFAN_F POKEFAN_M POKEMANIAC POKEMONBREEDER
POKEMONBREEDER2 POKEMONRANGER_F POKEMONRANGER_M POLICEMAN PRESCHOOLER_F PRESCHOOLER_M PSYCHIC_F PSYCHIC_M
RICHBOY ROCKER RUINMANIAC SAILOR SCHOOLKID_F SCHOOLKID_M SCIENTIST SCIENTIST2 SISANDBRO SMASHER SOCIALITE
STRIKER SUPERENERD SWIMMER2_F SWIMMER2_M SWIMMER_F SWIMMER_M TAMER TEAMROCKET_F TEAMROCKET_M TUBER2_F TUBER2_M
TWINS VETERAN_F VETERAN_M WAITER WAITRESS WORKER WORKER_Snow YOUNGCOUPLE YOUNGSTER CHAMPION""".split()
for g in GENERIC:
    if g not in CHARS:
        add(g, "GEN", "通用职业", f"通用职业 {g}", PENDING_NOTE)

# 过渡动画杯标归属：文件名去掉前缀后的角色ID -> 实际游戏（部分与正面立绘不同）
def trans_target(base):
    """返回 (character_id, game, role, zh, note, type_folder)"""
    if base in ("champion_vsBar", "champion_vsBeam", "champion_vsBG", "champion_vsBG_player",
                "champion_vsBG_trainer", "champion_vsShine1", "champion_vsShine2", "hgss_vsBar",
                "vs2", "vsBar", "vsE4Bar"):
        return ("_共用转场组件", "COMMON", "转场组件", "共用转场组件（非角色）",
                "训练家登场转场的横条/背景/光效组件，不含角色形象", TYPE_COMMON)
    if base.startswith("champion_vs_"):
        cid = base[len("champion_vs_"):]
        game = "BW2"
        note = "BW2 冠军登场转场立绘 champion_vs_*（角色本身出身见其正面立绘归档）"
        return (cid, game, None, None, note, TYPE_CHAMPION)
    if base.startswith("vsE4_"):
        cid = base[len("vsE4_"):]
        game = "Platinum"
        note = "白金四天王/冠军登场横条 vsE4_*；此文件在插件中同时用作玩家为冠军时的登场图"
        return (cid, game, None, None, note, TYPE_VS_E4)
    if base.startswith("vsTrainer_"):
        cid = base[len("vsTrainer_"):]
        game = None  # 由 CHARS 决定
        note = "第五世代动画登场横条 vsTrainer_*"
        return (cid, game, None, None, note, TYPE_VS_TRAINER)
    if base.startswith("hgss_vs_"):
        cid = base[len("hgss_vs_"):]
        game = None
        if cid in ("POKEMONTRAINER_Dawn", "POKEMONTRAINER_Lucas"):
            game = "Platinum"  # 教程杯标清单标注为 Platinum 版本
        note = "第四世代登场杯标 hgss_vs_*"
        return (cid, game, None, None, note, TYPE_MUGSHOT)
    if base.startswith("rocket_"):
        cid = base[len("rocket_"):]
        return (cid, "HGSS", None, None, "HGSS 火箭队干部登场杯标 rocket_*", TYPE_MUGSHOT_ROCKET)
    return (None, None, None, None, "未识别", None)

def png_dim(data):
    if data[:8] != b"\x89PNG\r\n\x1a\n":
        return None
    return struct.unpack(">II", data[16:24])

def main():
    z = zipfile.ZipFile(ZIP_PATH)
    # 1) 保存原始压缩包
    raw_dir = os.path.join(OUT_ROOT, "原始压缩包")
    os.makedirs(raw_dir, exist_ok=True)
    _raw_target = os.path.join(raw_dir, "Animated_Trainer_Intros.zip")
    if os.path.abspath(ZIP_PATH) != os.path.abspath(_raw_target):
        shutil.copy2(ZIP_PATH, _raw_target)

    rows = []
    excluded = []
    used_paths = set()
    dup_counter = {}
    idx = 0

    def dest_path(gen_folder, game_folder, char_folder, type_folder, filename, src_tag):
        nonlocal used_paths, dup_counter
        rel_dir = os.path.join("资源文件", gen_folder, game_folder, char_folder, type_folder)
        rel = os.path.join(rel_dir, filename)
        if rel in used_paths:
            stem, ext = os.path.splitext(filename)
            dup_counter[rel] = dup_counter.get(rel, 1) + 1
            rel = os.path.join(rel_dir, f"{stem}__{src_tag}{dup_counter[rel]}{ext}")
        used_paths.add(rel)
        return rel

    for n in sorted(z.namelist()):
        if n.endswith("/"):
            continue
        base = os.path.basename(n)
        info = z.getinfo(n)
        if not (n.startswith("Graphics/Trainers/") or n.startswith("Graphics/Transitions/")):
            if n.startswith("PBS/"):
                _reason = "非训练家美术资源（PBS 训练家类型数据文本，非图像）"
            elif n.startswith("Plugins/"):
                _reason = "非训练家美术资源（RGSS 插件脚本代码）"
            else:
                _reason = "非训练家美术资源（代码/数据/系统文件）"
            excluded.append((n, info.file_size, _reason, "非美术"))
            continue
        if not base.lower().endswith(".png"):
            excluded.append((n, info.file_size, "非图像文件", "非训练家美术资源（系统文件，如 desktop.ini）"))
            continue
        data = z.read(n)
        w, h = png_dim(data)
        frames = None
        char_id = None
        game = None
        role = ""
        zh = ""
        note = ""
        if n == "Graphics/Trainers/000.png":
            char_id, game, role, zh = "_引擎占位", "COMMON", "占位图", "引擎占位图 000.png"
            type_folder = TYPE_PLACEHOLDER
            note = "插件在缺少训练家精灵时回退使用的占位图，非训练家角色美术"
        elif n.startswith("Graphics/Trainers/Gen 4 Back sprites/"):
            key = base[:-4]
            body = key[:-5] if key.endswith("_back") else key
            char_id = body
            if char_id not in CHARS:
                raise SystemExit("未映射角色(Gen4 back): " + base)
            game, role, zh, note = CHARS[char_id]
            type_folder = TYPE_BACK_RAW4
            note = ("原版未剪辑背面图集；" + note).strip("；")
            if w % h == 0:
                frames = w // h
        elif n.startswith("Graphics/Trainers/Gen 5 Back sprites/"):
            key = base[:-4]
            body = key[:-5] if key.endswith("_back") else key
            char_id = body
            if char_id not in CHARS:
                raise SystemExit("未映射角色(Gen5 back): " + base)
            game, role, zh, note = CHARS[char_id]
            type_folder = TYPE_BACK_RAW5
            note = ("原版未剪辑背面图集；" + note).strip("；")
        elif n.startswith("Graphics/Transitions/"):
            key = base[:-4]
            char_id, game, role, zh, note, type_folder = trans_target(key)
            if char_id is None:
                raise SystemExit("未识别转场: " + base)
            if char_id in CHARS:
                cgame, crole, czh, cnote = CHARS[char_id]
                if game is None:
                    game = cgame
                role = role or crole
                zh = zh or f"{crole} {char_id}"
                note = (note + "；" + cnote).strip("；") if cnote else note
            else:
                role = role or "其他"
                zh = zh or char_id
        else:
            # Graphics/Trainers/ 根目录
            key = base[:-4]
            if key.startswith("POKESTAR"):
                char_id = "POKESTAR"
                game, role = "BW2", "宝可梦好莱坞角色"
                zh = "宝可梦好莱坞 Pokéstar Studios 角色/道具立绘"
                frames = 1 if w == h else round(w / h)
                type_folder = TYPE_FRONT_STATIC if w == h else TYPE_FRONT_ANIM
                note = "BW2 宝可梦好莱坞拍摄用训练家/角色/道具立绘；压缩包未逐一标注 POKESTAR 编号与角色名的对应"
            elif key.endswith("_back"):
                char_id = key[:-5]
                if char_id not in CHARS:
                    AUTO.add(base); CHARS[char_id] = ("GEN", "通用职业", f"通用职业 {char_id}", PENDING_NOTE)
                game, role, zh, note = CHARS[char_id]
                type_folder = TYPE_BACK_ADAPT
                note = ("插件适配版背面（5 帧横向条带，重切以贴合投球动画）；" + note).strip("；")
                frames = 5 if (w, h) in ((800, 160), (900, 160)) else (round(w / h) if w > h else 1)
            else:
                char_id = key
                if char_id not in CHARS:
                    AUTO.add(base); CHARS[char_id] = ("GEN", "通用职业", f"通用职业 {char_id}", PENDING_NOTE)
                game, role, zh, note = CHARS[char_id]
                if w == h:
                    type_folder = TYPE_FRONT_STATIC
                    note = ("静态单帧正面立绘；" + note).strip("；")
                    frames = 1
                else:
                    type_folder = TYPE_FRONT_ANIM
                    frames = round(w / h)
                    note = (note + "；" if note else "")
                    note = note + f"动画序列帧横向条带（{frames} 帧）"
        # POKESTAR 系列特殊处理
        if base.startswith("POKESTAR"):
            char_id, game, role, zh = "POKESTAR", "BW2", "宝可梦好莱坞角色", "宝可梦好莱坞 Pokéstar Studios 角色/道具立绘"
            if w == h:
                type_folder = TYPE_FRONT_STATIC
            else:
                type_folder = TYPE_FRONT_ANIM
                frames = round(w / h)
            note = "BW2 宝可梦好莱坞拍摄用训练家/角色/道具立绘；压缩包未逐一标注 POKESTAR 编号与角色名的对应"
        if not role:
            role = "其他训练家"
        if not zh:
            zh = char_id
        if game is None:
            game = "GEN"

        gen_folder, game_folder = GEN_FOLDER[game]
        src_tag = "Gen4原版" if type_folder == TYPE_BACK_RAW4 else ("Gen5原版" if type_folder == TYPE_BACK_RAW5 else ("原版未剪辑" if "原版" in type_folder else "插件包"))
        rel = dest_path(gen_folder, game_folder, char_id, type_folder, base, src_tag)
        abs_path = os.path.join(OUT_ROOT, rel)
        os.makedirs(os.path.dirname(abs_path), exist_ok=True)
        with open(abs_path, "wb") as f:
            f.write(data)
        idx += 1
        rows.append({
            "序号": idx,
            "世代": GEN_LABEL[game],
            "具体游戏": GAME_LABEL[game],
            "训练家角色ID": char_id,
            "角色中文名": zh,
            "角色定位": role,
            "资源类型": type_folder,
            "原始文件名": base,
            "原始包内路径": n,
            "本地相对路径": rel.replace("\\", "/"),
            "宽度px": w,
            "高度px": h,
            "序列帧数": frames if frames else "图集/未标注",
            "文件大小字节": len(data),
            "来源页面": PAGE_URL,
            "资源下载页": MEDIAFIRE_URL,
            "下载状态": "已获取",
            "备注": note,
        })

    # manifest csv
    man_dir = os.path.join(OUT_ROOT, "清单")
    os.makedirs(man_dir, exist_ok=True)
    csv_path = os.path.join(man_dir, "资源清单_manifest.csv")
    fields = list(rows[0].keys())
    with open(csv_path, "w", encoding="utf-8-sig", newline="") as f:
        wtr = csv.DictWriter(f, fieldnames=fields)
        wtr.writeheader()
        wtr.writerows(rows)
    json_path = os.path.join(man_dir, "资源清单_manifest.json")
    with open(json_path, "w", encoding="utf-8") as f:
        json.dump({
            "source": {
                "page": PAGE_URL,
                "title": "v21.1 - Animated Trainer Intros [DBK Add-On] [v21.1] v1.0.1",
                "author": "Lucidious89",
                "published": "2025-04-17",
                "tutorial_page": TUTORIAL_URL,
                "download_page": MEDIAFIRE_URL,
                "archive": "Animated_Trainer_Intros.zip",
                "archive_bytes": os.path.getsize(ZIP_PATH),
                "archive_sha256": __import__("hashlib").sha256(open(ZIP_PATH, "rb").read()).hexdigest(),
            },
            "counts": {"downloaded_png": len(rows), "excluded_files": len(excluded)},
            "items": rows,
            "excluded": [{"path": p, "bytes": s, "reason": r} for p, s, r, _ in excluded],
        }, f, ensure_ascii=False, indent=1)
    with open(os.path.join(man_dir, "未纳入清单_excluded.csv"), "w", encoding="utf-8-sig", newline="") as f:
        wtr = csv.writer(f)
        wtr.writerow(["原始包内路径", "文件大小字节", "未纳入原因"])
        for p, s, r, _ in excluded:
            wtr.writerow([p, s, r])
    print("downloaded", len(rows), "excluded", len(excluded))
    print("AUTO_GENERIC:", sorted(AUTO))
    # 统计
    from collections import Counter
    print(Counter(r["资源类型"] for r in rows))
    print(Counter((r["世代"], r["具体游戏"]) for r in rows))

if __name__ == "__main__":
    main()
