# 初代进化链后续形态补齐设计

## 目标

沿全国图鉴编号补齐初代 #0001–0151 进化链在后续世代新增的25种宝可梦，使其可在当前试玩版的常规选角与对战中使用。刺龙王 #0230 与巨钳螳螂 #0212 是本次首先核对的缺项。

## 范围

新增下列普通形态；名称与编号逐条链接到宝可梦官方图鉴。

| 全国图鉴 | 名称 | 全国图鉴 | 名称 | 全国图鉴 | 名称 |
| --- | --- | --- | --- | --- | --- |
| [0169](https://www.pokemon.com/us/pokedex/0169) | 叉字蝠 | [0182](https://www.pokemon.com/us/pokedex/0182) | 美丽花 | [0186](https://www.pokemon.com/us/pokedex/0186) | 蚊香蛙皇 |
| [0196](https://www.pokemon.com/us/pokedex/0196) | 太阳伊布 | [0197](https://www.pokemon.com/us/pokedex/0197) | 月亮伊布 | [0199](https://www.pokemon.com/us/pokedex/0199) | 呆呆王 |
| [0208](https://www.pokemon.com/us/pokedex/0208) | 大钢蛇 | [0212](https://www.pokemon.com/us/pokedex/0212) | 巨钳螳螂 | [0230](https://www.pokemon.com/us/pokedex/0230) | 刺龙王 |
| [0233](https://www.pokemon.com/us/pokedex/0233) | 多边兽Ⅱ | [0242](https://www.pokemon.com/us/pokedex/0242) | 幸福蛋 | [0462](https://www.pokemon.com/us/pokedex/0462) | 自爆磁怪 |
| [0463](https://www.pokemon.com/us/pokedex/0463) | 大舌舔 | [0464](https://www.pokemon.com/us/pokedex/0464) | 超甲狂犀 | [0465](https://www.pokemon.com/us/pokedex/0465) | 巨蔓藤 |
| [0466](https://www.pokemon.com/us/pokedex/0466) | 电击魔兽 | [0467](https://www.pokemon.com/us/pokedex/0467) | 鸭嘴炎兽 | [0470](https://www.pokemon.com/us/pokedex/0470) | 叶伊布 |
| [0471](https://www.pokemon.com/us/pokedex/0471) | 冰伊布 | [0474](https://www.pokemon.com/us/pokedex/0474) | 多边兽Ｚ | [0700](https://www.pokemon.com/us/pokedex/0700) | 仙子伊布 |
| [0863](https://www.pokemon.com/us/pokedex/0863) | 喵头目 | [0865](https://www.pokemon.com/us/pokedex/0865) | 葱游兵 | [0900](https://www.pokemon.com/us/pokedex/0900) | 劈斧螳螂 |
| [0979](https://www.pokemon.com/us/pokedex/0979) | 弃世猴 | | | | |

保留现有按图鉴号排序的共用选角和战斗入口。#0863 喵头目与 #0865 葱游兵的正式进化条件要求伽勒尔形态前身；本次不另增加与已有全国图鉴号重复的地区形态，但资料会注明这个前置形态要求。#0900 劈斧螳螂按洗翠进化条件记录。

## 实施方案

考虑过三种范围：只加入刺龙王和巨钳螳螂会遗漏相同类别的后续进化；扩充完整全国图鉴差集会超出本次围绕初代进化链的请求；采用确认的25种清单，沿用现有按图鉴号排序的单一阵容和战斗系统。动画素材独立按全国图鉴号归档，复用既有 SpriteCollab 转换器。此方案由用户确认。

## 数据与表现

- 数值默认采用《宝可梦 朱／紫》及 DLC；条目不在该版本时，采用确实收录它的最近主系列版本，并在条目与配置注明版本、形态和可追溯来源。地区专属进化记录其必需的前身形态。
- 每只精灵记录属性、六项种族值、特性、成长组、基础经验、进化条件和合法招式习得来源。招式配置优先从该形态指定版本的官方可学招式中选择，并尽量减少同一进化链成员之间的重复；项目不支持的空槽继续留空。
- 从用户指定的 PMD Sprite Repository 获取可用动作和逐只作者署名，按项目 128×128 画布、共用脚底锚点转换；原始素材和署名归档到美术资源目录，运行时图集按图鉴编号入 `assets/pokemon`。
- 从 Pokémon Showdown 公开叫声目录获取叫声，按四位图鉴编号放入 `assets/audio/cries`，复用现有精灵球登场播放逻辑。
- 25只作为正式可选阵容条目加入现有数据汇总；体力、移速、冷却与伤害继续由共用面板和战斗公式推导，不复制单只公式。

## 不在本次范围

不扩充完整全国图鉴，不增加重复图鉴编号的阿罗拉、伽勒尔或洗翠地区形态，不实现养成界面里的进化操作，也不调整现有全局战斗规则。

## 验收

- 25个编号均能从现有选角进入战斗，头像、动作、属性、招式、叫声与图鉴号一致。
- 对照逐条数据来源核对版本、形态、六维、经验曲线、基础经验、进化关系及招式习得条件；按同一性格、等级和个体培养值复算面板。
- 同一进化链的可用配招尽量无重复；所有出招调用现有真实招式配置与效果。
- 验收新增动画图集尺寸、八向待机、共享锚点、叫声资源和远程攻击最远端索敌/命中。运行 Godot 冒烟验证后，用 `Windows Playtest` 预设覆盖 `build/HoennArenaPlaytest-HitGuard.exe`。
