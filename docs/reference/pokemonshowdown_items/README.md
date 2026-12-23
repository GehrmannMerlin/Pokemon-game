# Pokémon Showdown 道具图鉴图标归档

## 1. 入口核对与数据来源

- 给定的 `https://dex.pokemonshowdown.com/pokemon/` 是**宝可梦图鉴**，不是道具页。
- 站内道具详情页入口为 `https://dex.pokemonshowdown.com/items/<道具ID>`（例：`/items/leftovers`）。该站**没有** `/items/` 道具索引页，也没有公开的道具分类页；`/items/` 只返回无内容的框架页。
- 因此道具全集取自 dex 页面实际加载的官方数据 `https://play.pokemonshowdown.com/data/items.js`（共 587 条 `BattleItems`，已保存为 `原始数据/BattleItems.js` 并导出 `原始数据/items.json`）。
- 道具图标取自道具详情页 `Dex.getItemIcon()` 使用的雪碧图 `https://play.pokemonshowdown.com/sprites/itemicons-sheet.png?v1`（384 × 1152，单格 24 × 24，16 列 × 48 行，共 768 格）。抽取规则为 `col = spritenum % 16`、`row = spritenum // 16`。
- 抽样在真实图鉴页核对过 `Leftovers`（`-48px -360px` = 第 242 格）、`Ability Shield`（第 746 格）、`Charizardite X`（第 755 格）等，与切出的格子一致。

## 2. 数量与完整性

| 项目 | 数量 | 说明 |
| --- | --- | --- |
| 道具图鉴条目 | **587** | `BattleItems` 全部唯一 ID，不重复、不遗漏 |
| 已切出图标 | **583** | 每条道具一个按 ID 命名的 PNG，共 583 个文件 |
| 站点无图标 | **4** | 站点对它们只显示 `?` 占位图，见下 |
| 唯一 `spritenum` | **487** | 有 96 条道具与同组道具共用官方同一格图标（如 TR00–TR99 共用 18 个通用 TR 图标、旧世代树果沿用新树果图标） |

**站点无图标的 4 条**（同样收录在总清单中，状态为“站点无图标”，并单列 `清单/站点无图标道具.csv`）：

| 道具ID | 名称 | 分类 | 原因 |
| --- | --- | --- | --- |
| `blackaugurite` | Black Augurite | 11_进化与形态道具 | `items.js` 无 `spritenum`，图鉴页显示 0 号格 `?` |
| `blankplate` | Blank Plate | 05_属性石板 | 同上 |
| `legendplate` | Legend Plate | 05_属性石板 | 同上 |
| `peatblock` | Peat Block | 11_进化与形态道具 | 同上 |

雪碧图末尾 762–767 格为空，站点上不存在这 4 个道具的独立图标，未从其他网站补图或伪造。站点占位图另存于 `资源文件/_站点占位图/placeholder_question.png`，不计入清单。

按状态分布：标准 249、Past 284、Future 45、Legends 4、Unobtainable 3、CAP 2。按世代：1 代 10、2 代 53、3 代 66、4 代 97、5 代 37、6 代 64、7 代 63、8 代 135、9 代 62。

## 3. 分类结构（16 类，每件只归一类）

Showdown 站点没有现成的分类树，因此分类**依据 Showdown 自身的道具数据字段**归并（`isBerry`、`megaStone`、`isPrimalOrb`、`zMove`、`onPlate`、`onDrive`、`onMemory`、`isGem`、`isPokeball`、`isChoice`，以及道具功能/官方类别）。`isNonstandard`（标准/Past/Future/Legends/Unobtainable/CAP）单独保留在清单列中，不影响目录。

| 目录 | 条目数 | 归类依据 |
| --- | --- | --- |
| `01_树果` | 77 | `isBerry` |
| `02_超级石` | 93 | `megaStone` |
| `03_原始回归宝珠` | 2 | `isPrimalOrb`（Red Orb、Blue Orb） |
| `04_Z纯晶` | 35 | `zMove`（17 种属性纯晶 + 18 种专属纯晶） |
| `05_属性石板` | 19 | `onPlate`（不含 Z 纯晶）以及 Blank Plate、Legend Plate |
| `06_存储碟` | 4 | `onDrive`（盖诺赛克特卡带） |
| `07_记忆碟` | 17 | `onMemory`（银伴战兽记忆碟） |
| `08_属性宝石` | 18 | `isGem` |
| `09_精灵球` | 28 | `isPokeball` |
| `10_招式记录TR` | 100 | `tr00`–`tr99`（第 8 世代招式记录） |
| `11_进化与形态道具` | 59 | 进化石、通讯进化道具、进化道具、形态变化道具（含 2 条无图标） |
| `12_化石` | 15 | 各世代化石与化石鸟/龙/鱼/龙组合 |
| `13_属性增强道具` | 24 | 18 属性强化道具、熏香类属性强化、Pink Bow、Polkadot Bow |
| `14_讲究道具` | 3 | `isChoice`（Choice Band / Specs / Scarf） |
| `15_训练强化道具` | 7 | 力量负重等 6 件强化努力值道具 + Macho Brace |
| `16_其他携带道具` | 86 | 其余对战携带道具（剩饭、气球、气势披带等） |

## 4. 目录与命名

```
docs/reference/pokemonshowdown_items/
├─ .gdignore                      # 阻止 Godot 导入参考图
├─ README.md
├─ 资源文件/
│  ├─ 01_树果/<道具ID>.png
│  ├─ ...
│  ├─ 16_其他携带道具/<道具ID>.png
│  └─ _站点占位图/placeholder_question.png
├─ 清单/
│  ├─ 道具资源清单.csv            # Excel 友好（UTF-8 BOM）
│  ├─ 道具资源清单.json
│  └─ 站点无图标道具.csv
├─ 原始数据/
│  ├─ BattleItems.js              # items.js 原始快照
│  ├─ items.json                  # 解析后的 BattleItems 对象
│  └─ itemicons-sheet.png         # 官方图标雪碧图原始快照
└─ tools/build_items.py           # 一键重建脚本
```

- 文件名使用 Showdown 道具 ID（与 `/items/<id>` URL 一致，全小写 ASCII），稳定且可直接反查来源页。
- 每条道具一个文件；即使多条道具共用同一图标格，也各自按自己的 ID 单独保存（像素相同，清单 `spritenum` 与 `同图道具数` 列可看出共用关系；按内容去重即为 487 份）。

## 5. 清单字段

`清单/道具资源清单.csv` / `.json` 每行一条道具（共 587 行）：

| 字段 | 说明 |
| --- | --- |
| 序号 | 分类顺序下的行号 |
| 道具ID | Showdown 道具 ID（如 `leftovers`） |
| 道具名称 | 官方英文名（如 `Leftovers`） |
| 分类 | 上表 16 类目录名 |
| 世代 | 引入世代（`gen` 字段） |
| 图鉴编号 | Showdown 内部道具编号（`num`，可为负值/0） |
| 是否标准 | `标准` 或 `Past` / `Future` / `Legends` / `Unobtainable` / `CAP` |
| spritenum | 雪碧图格子索引（0–761；无图标为空） |
| 同图道具数 | 与多少条道具共用该格子 |
| 图标尺寸 | `24x24` |
| 本地路径 | 相对本目录的图标路径（无图标为空） |
| 来源页面 | `https://dex.pokemonshowdown.com/items/<id>` |
| 图标来源 | 雪碧图 URL + `#cell=<spritenum>` |
| 获取状态 | `已下载` / `站点无图标` |
| 备注 | 共用图标说明、复合功能说明、无图标原因 |

## 6. 格式与清晰度

- 全部图标为 **24 × 24 RGBA PNG**，从官方原图逐像素切出，未缩放、未重采样、未改色，保留原透明通道与像素边缘。
- 这是 Showdown 站点提供的最高原生分辨率（详情页与雪碧图均为 24px 像素图标）。后续在 Godot 中引用时建议使用最近邻过滤（`Nearest`）并按整数倍放大（2×/4×），可保持像素锐利。
- 校验：583 个图标全部通过 PNG 头与 24×24 RGBA 检查，清单路径全部存在，无多余图标文件。

## 7. 复现

```bash
cd docs/reference/pokemonshowdown_items
python tools/build_items.py
```

依赖 Pillow（`pip install pillow`）。脚本会读取 `原始数据/` 下的快照重建 `资源文件/` 与 `清单/`；不联网。

## 8. 范围说明

- 收录的是 **Pokémon Showdown 道具图鉴（BattleItems）全部 587 条**；药品、招式学习器、钥匙道具等未进入 Showdown 对战道具数据的条目不在该图鉴中，因此不在本次范围。
- 发现的问题：`items.js` 中 4 个传说阿尔宙斯道具缺少 `spritenum`，站点图鉴页也显示 `?` 占位图；已如实记录，未用站外素材补齐。其中 `Blank Plate` 为分类需要暂归 `05_属性石板`，`Legend Plate` 同。
