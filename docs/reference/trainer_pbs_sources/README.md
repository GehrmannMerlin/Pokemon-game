# 宝可梦训练家美术资源检索归档（基于 Comprehensive Trainer PBS 原帖来源线索）

## 0. 合规原则与结论先说

- **没有寻找、下载或使用任何 Comprehensive Trainer PBS（CT PBS）整合包及其转载压缩包。** 原帖里的 MEGA / MediaFire 整合包链接一律未访问、未下载。
- 只从**作者本人发布页或明确声明“可用但须署名”的公开来源**下载：本次为 kyledove 在 Eevee Expo 四个资源帖所指向的作者公开 Google Drive 文件夹（136 张），以及 Pokémon Showdown 官方精灵目录（1,500 张，页面逐条标注署名与“禁止未经许可修改”）。
- 授权/署名不明、无法访问或需登录才能枚举的（PokeCommunity 原帖、Pokengine 搜索、DeviantArt 各页）**只登记不下载**。
- **原帖本身未能打开**：`pokecommunity.com` 对游客返回 Cloudflare 人机验证（Just a moment / Sorry, you have been blocked），浏览器与直连均失败；仅能用搜索引擎摘要确认该帖确实列出 Eevee Expo、Pokengine、Pokémon Showdown、PokeCommunity、DeviantArt 画师等来源。因此“原帖原始资源清单”未能逐条核对，本清单以用户指定的优先 URL 与可访问的作者原页为准，并在缺失清单中明确标记该缺口。

## 1. 下载结果总览

| 项目 | 数量 |
| --- | --- |
| 总清单记录 | 1,645 条 |
| 已下载 PNG | **1,636 张**（Showdown 1,500 + Eevee Expo/kyledove 136） |
| 仅记录未下载（不可访问／授权不明／检索受限） | 9 条 |
| 去重后唯一角色基础名（含通用职业） | 702 个 |

已下载来源拆分：

| 来源 | 作者与授权依据 | 文件 | 数量 |
| --- | --- | --- | --- |
| Pokémon Showdown `sprites/trainers/` | 页面声明“非游戏来源必须署名对应作者；DO NOT EDIT without permission”。逐文件记录 by 署名：kyledove 619、Brumirage 75、Beliot419 57、ZacWeavile 47、Gnomowladny 27、Horo 9、Grapo 7、hyo-oppa 4、Selena/wisteriapurple/Flamibane/RADU/Fifty Shades of Rez 各 1、官方未署名 650 | `资源文件/pokemonshowdown_trainers/<原文件名>.png` | 1,500 |
| Eevee Expo 851/853/949/942（kyledove） | 作者页面：必须正确署名；请勿修改/换色/拼接，除非逐案获许可。853 注明 Male Ace Trainer 归 Hyo | `资源文件/eeveeexpo_kyledove/<资源ID>_<包名>/<原文件名>.png` | 136（4×34） |

> 下载方式备注：Eevee Expo 附件预览对游客提示 “This attachment cannot be shown at this time”，但资源页“Go to download”按钮 301 到作者公开的 Google Drive 文件夹（XY / ORAS / SM·USUM / SWSH Trainer Classes），已从该官方分享目录逐文件取回 136 张原始 PNG（160×160 立绘）；Showdown 为公开目录索引直接抓取（80×80 单张）。

## 2. 目录结构

```
docs/reference/trainer_pbs_sources/
├── README.md
├── .gdignore                          # 阻止 Godot 导入参考素材
├── 资源文件/
│   ├── pokemonshowdown_trainers/       # 1,500 张，保留 Showdown 原始文件名
│   └── eeveeexpo_kyledove/
│       ├── 851_XY_Trainer_Classes/
│       ├── 853_ORAS_Trainer_Classes/
│       ├── 949_SM_USUM_Trainer_Classes/
│       └── 942_SWSH_Trainer_Classes/
└── 清单/
    ├── 训练家美术资源总清单.csv
    ├── 缺失_无法访问_授权不明.csv
    ├── 来源可用性与授权结论.csv
    └── 跨源疑似重复候选_kyledove包_vs_Showdown.csv
```

## 3. 总清单字段（`清单/训练家美术资源总清单.csv`）

`编号 / 来源标识 / 世代 / 角色类别 / 角色名称 / 资源类型 / 资源文件名 / 资源链接 / 作者 / 来源页面 / 授权与署名要求 / 本地相对路径 / 获取状态 / 备注`

- 角色名称使用来源原始命名（Showdown 的 `<角色>-<版本后缀>` 与 kyledove 包的 `ACETRAINER_F` 等），备注列保留完整原始 stem 及后缀含义。
- 世代与角色类别按名称字典＋后缀解析归类；Showdown 同一角色的 gen1/gen2/Masters 等换装是不同条目，不算重复。

## 4. 已下载资源的世代与角色类别分布

按世代/版本（已下载 1,636 张，含换装与通用职业）：

| 世代/版本 | 数量 | 说明 |
| --- | --- | --- |
| 第1世代 | 159 | 139 + Let's Go 20 |
| 第2世代 | 111 | |
| 第3世代 | 232 | 含 RSE/FRLG 通用职业各世代版本 |
| 第4世代 | 117 | |
| 第5世代 | 97 | 91 + 宝可梦好莱坞 6 |
| 第6世代 | 222 | 221 + 动画造型 1 |
| 第7世代 | 142 | |
| 第8世代 | 163 | |
| 第9世代 | 110 | 88 + 传说 Z-A 15 + 蓝莓学园 5 + 动画 2 |
| 未标注世代 | 234 | 通用职业默认/跨世代 168 + 未标注 66（多为待确认配角名） |
| 衍生/动画/联动 | 49 | 信长之野望 12、Pokémon GO 11、初音未来 9、动画 8、UNITE 4、其他衍生 3、Shuffle 1、Masters EX 1 |

按角色类别（已下载 1,636 条；括号为去重后基础名个数）：

普通训练家职业 733（242）、道馆馆主 211（86）、关键剧情NPC 142（94）、反派组织 114（81）、主角 110（25）、四天王 63（31）、其他/待确认 59（58）、劲敌 59（22）、冠军 55（8）、博士 29（16）、衍生作品角色 17（14）、Z-A相关角色待核对 13（12）、动画角色 11（4）、未定/占位角色 10（8）、联动角色 9（1）、宝可梦好莱坞角色 1。

- “道馆馆主”类包含第7世代岛屿之王/队长与第9世代蓝莓学园四天王之外的设施角色；“其他/待确认”59 条多为 Showdown 近年新增、包内未注明身份的配角名，未强行归类。
- 未标注世代的 168 条均为 Showdown 无 gen 后缀的默认/跨世代通用训练家职业。

## 5. 去重处理

1. **文件级**：两个来源分开目录保存，无同名覆盖；Showdown 原始文件名唯一（1,500 个）。
2. **跨源疑似重复候选**：kyledove 职业包与 Showdown 中 kyledove 署名、同职业名、同世代命名的条目高度对应，已计算 **74 对候选**（XY 18、ORAS 23、SM/USUM 15、SWSH 18），见 `跨源疑似重复候选_kyledove包_vs_Showdown.csv`。例如 `ACETRAINER_F.png` ↔ `acetrainerf-gen6/gen6xy/gen7`。未做逐像素比对，故标为“疑似重复候选”，未删除任何原文件。
3. Showdown 内部同一角色的不同后缀（`-gen1rb`、`-masters3`、`-anime` 等）是不同造型/世代版本，全部保留并在备注说明后缀，不视为重复。

## 6. 缺失、无法访问、授权不明清单（9 条，均未下载）

完整字段见 `清单/缺失_无法访问_授权不明.csv`，要点：

| 来源/对象 | 状态 | 原因 |
| --- | --- | --- |
| PokeCommunity《Comprehensive Trainer PBS》原帖 | 无法访问＋禁止使用整合包 | Cloudflare 拦截；原帖整合包已下架，按要求不找转载包；原帖逐条清单未能核对（仅搜索摘要可见来源集合） |
| Pokengine `/trainers`、`#public+use+with+credits` 搜索 | 部分可访问／检索受限 | 搜索页提示需登录（No Access）；无法枚举公开可用清单，仅抽检 Wattson 页（`Permission: Free outside PE w/ credit`，Designer Megumi Mizutani / Front Kyledove，标签 #public use with credits），未批量下载 |
| DeviantArt hyo-oppa 合集、solo993 ORAS 主角、pkmntrainerrick Red/Leaf DPP 背面（共 4 页） | 无法访问／授权不明 | CloudFront 403 或 oEmbed 连接超时；署名/授权条款不可读，按“授权不明只记录不下载”处理 |
| GitHub FL-/Essentials-CharacterSelection | 可访问但非美术 | MIT-0 许可的 Essentials 角色选择插件，不是训练家美术资源，未下载 |

另：PokeCommunity 原帖搜索摘要还提到画师 Jext、Rald、Fifty Shades of Rez、Grapo、Selena 等与 FL Character Selection，但原帖不可读、优先 URL 未给出其原始发布页，未逐页检索；这些作者在 Showdown 已署名条目（Grapo 7、Selena 1、Fifty Shades of Rez 1 等）已随 Showdown 下载并记录署名，其余需待原帖可访问后补全。

## 7. 使用须知（署名）

- Showdown 图片若用于其他地方，必须按清单 `作者` 列署名对应画师；不得在未获许可的情况下修改（含修图、换色）。
- kyledove 职业包：署名 kyledove；ORAS 包中 `ACETRAINER_M.png` 署名 Hyo；不得修改/换色/拼接，除非获得作者许可。
- 标注“官方游戏素材，版权归 Game Freak／任天堂”的 650 张来自官方游戏，页面未给出额外许可；本清单仅作本地资料归档，公开使用前请自行确认权利。
- 本目录加 `.gdignore`，不参与当前 Godot 工程运行时导入。
