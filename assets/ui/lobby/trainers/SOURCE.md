# 大厅训练家立绘来源

本目录的 3 张 PNG 是玩家大厅「选择形象」使用的运行时副本，均为 80 × 80 像素透明画布原图，未改动像素。

| 文件 | 形象 | 来源文件（只读参考快照） |
| --- | --- | --- |
| `brendan.png` | 经典 | `docs/reference/trainer_pbs_sources/资源文件/pokemonshowdown_trainers/brendan.png` |
| `brendan-e.png` | 绿宝石（默认） | `docs/reference/trainer_pbs_sources/资源文件/pokemonshowdown_trainers/brendan-e.png` |
| `brendan-rs.png` | 红蓝宝石 | `docs/reference/trainer_pbs_sources/资源文件/pokemonshowdown_trainers/brendan-rs.png` |

来源：Pokémon Showdown 官方精灵目录 `sprites/trainers/`（角色 `Brendan`，丰缘主角佑树的第三世代造型）。
来源说明与授权核对记录见 `docs/reference/trainer_pbs_sources/README.md`：Showdown 页面声明非游戏来源须署名对应作者，并标注「DO NOT EDIT without permission」。本目录仅作未修改副本供游戏内展示，不重绘、不换色、不拼接。

游戏内加载路径固定为 `res://assets/ui/lobby/trainers/`，不从 `docs/` 读取。若运行时副本缺失，大厅回退到 `res://assets/trainers/entrance/brendan.png`（姿势不同），并输出缺失路径。

## 后续新增的历代主角头像（2026-12-22）

以下 22 张同为 80 × 80 透明画布原图，未改像素，来源均为 `docs/reference/trainer_pbs_sources/资源文件/pokemonshowdown_trainers/`；游戏内统一以 `res://assets/ui/lobby/trainers/` 加载，头像与大厅立绘共用同一张副本。角色 ID 与来源文件：

| 角色 ID | 文件 | 中文名 | 地区 |
| --- | --- | --- | --- |
| `red` | `red.png` | 赤红 | 关都 |
| `leaf` | `leaf-gen3.png`（运行时副本名 `leaf.png`） | 叶子 | 关都 |
| `ethan` | `ethan.png` | 阿金 | 城都 |
| `kris` | `kris.png` | 克丽丝 | 城都 |
| `lyra` | `lyra.png` | 琴音 | 城都 |
| `may` | `may.png` | 小遥 | 丰缘 |
| `dawn` | `dawn.png` | 小光 | 神奥 |
| `lucas` | `lucas.png` | 明辉 | 神奥 |
| `hilbert` | `hilbert.png` | 斗也 | 合众 |
| `hilda` | `hilda.png` | 斗子 | 合众 |
| `nate` | `nate.png` | 共平 | 合众 |
| `rosa` | `rosa.png` | 鸣依 | 合众 |
| `calem` | `calem.png` | 卡鲁穆 | 卡洛斯 |
| `serena` | `serena.png` | 莎莉娜 | 卡洛斯 |
| `elio` | `elio.png` | 朗日 | 阿罗拉 |
| `selene` | `selene.png` | 美月 | 阿罗拉 |
| `victor` | `victor.png` | 小胜 | 伽勒尔 |
| `gloria` | `gloria.png` | 小优 | 伽勒尔 |
| `rei` | `rei.png` | 明耀 | 洗翠 |
| `akari` | `akari.png` | 小照 | 洗翠 |
| `florian` | `florian-s.png`（运行时副本名 `florian-s.png`） | 弗洛里安 | 帕底亚 |
| `juliana` | `juliana-s.png`（运行时副本名 `juliana-s.png`） | 朱莉安娜 | 帕底亚 |

以上仅作未修改副本供游戏内选择形象展示；未引入馆主、对手训练家或普通 NPC。运行时副本缺失时仍回退到 `res://assets/trainers/entrance/brendan.png` 并输出缺失路径。当前 23 位角色、25 套造型资源齐全，缺图名单为空（仅第三世代主角具备替换造型，其中佑树保留经典、绿宝石、红蓝宝石三套）。
