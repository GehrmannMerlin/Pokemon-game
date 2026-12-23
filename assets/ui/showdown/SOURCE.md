# 选人页素材来源（Showdown 图鉴）

本目录的美术资源**全部从 Pokémon Showdown 图鉴站点获取**，没有自行绘制或生成任何精灵、图标素材。
获取日期：2026-12-10。

## 站点与地址

| 用途 | 地址 |
| --- | --- |
| 图鉴页面（入口） | `https://dex.pokemonshowdown.com/pokemon/` |
| 动态正面立绘（Gen 6–9 动图） | `https://play.pokemonshowdown.com/sprites/ani/<spriteid>.gif` |
| 异色动态正面立绘 | `https://play.pokemonshowdown.com/sprites/ani-shiny/<spriteid>.gif` |
| Gen 5 风格动态正面立绘 | `https://play.pokemonshowdown.com/sprites/gen5ani/<spriteid>.gif` |
| Gen 5 风格异色动态正面立绘 | `https://play.pokemonshowdown.com/sprites/gen5ani-shiny/<spriteid>.gif` |
| 列表小图标雪碧图 | `https://play.pokemonshowdown.com/sprites/pokemonicons-sheet.png` |

`spriteid` 取自 `roster_plan.json`，对应站点 `https://play.pokemonshowdown.com/data/pokedex.js` 的形态条目 `spriteid` 字段；
Gen 5 风格素材按 `dir` 字段选择普通或异色目录。小图标位置按站点脚本 `js/battle-dex.js` 的规则计算：
基础形态用图鉴编号，特殊形态查 `js/battle-dex-data.js` 的 `BattlePokemonIconIndexes`
（例如小智版甲贺忍蛙为 `1032+137`）；雪碧图每格 40×30，每行 12 格。

## 目录内容

| 文件 | 说明 |
| --- | --- |
| `ani/<playtest_id>.png` | 选人页中央动态正面立绘帧图集。最终阵容 326 个条目中，314 个使用 Gen 5 风格动态素材（原有 234 个加本轮新增 80 个）（普通色来自 `gen5ani`，异色君主蛇来自 `gen5ani-shiny`）；没有对应动态素材的 12 个条目（`657`, `65802`, `650`, `655`, `723`, `724`, `726`, `812`, `815`, `865`, `900`, `979`）保留原 Gen 6–9 动图。GIF 逐帧解码后去重并按网格拼成 PNG，保留帧顺序和时长；只裁去动画外侧的透明边，不缩放或重绘可见像素。 |
| `icon/<playtest_id>.png` | 列表用小图标，从 `pokemonicons-sheet.png` 按上面的规则裁出的 40×30 单格。 |
| `dex_sprites.gd` | 帧数据：`w` / `h` 单帧尺寸、`cols` 图集列数、`unique` 去重后的帧数、`seq` 动画帧到图集格的序号、`ms` 帧时长（毫秒）。Gen 5 风格替换项由 `scripts/tools/import_showdown_selection_sprites.py` 导入。 |

## 说明

- 这些资源只在**选人页**使用，不参与局内战斗；局内精灵素材仍按 `AGENTS.md` 的 128×128 规范。
- 后世代 Gen 5 风格精灵图由 Showdown 社区作者制作。项目方确认已获得当前阵容所需素材的使用授权；Showdown 源码仓库的 MIT 许可不涵盖这些社区精灵图。
- 界面里的网格纸背景、圆角面板、描边与配色属于界面样式，由引擎图元绘制，不属于美术素材。
- **精灵球不在本目录**：站点上的精灵球只有 18×18 的道具图标和 40×30 的状态图标，都是像素风，放大到三百像素后是明显的像素块。选人页的旋转球、顶部图鉴图标与列表行标记改为按参照图的几何结构用引擎图元**矢量绘制**（`scenes/playtest/selection.gd` 的 `_draw_ball`），配色与比例实测自参照图，不落地任何图片文件。


## 第二世代本轮新增资源

本轮只为之前缺少的 80 个第二世代常规形态导入资源；已有 20 个第二世代条目沿用原资源。Gen 5 正面动画以普通色文件为主，逐帧解码为本地帧图集；列表图标从 Showdown 图标雪碧图按图鉴 ID 的基础形态格裁切。以下 spriteid 对应固定时访问到的 Pokémon Showdown 资源名；#250 凤王在图鉴名称为 ho-oh，Showdown 资源 slug 为 hooh。

| 图鉴／本地编号 | 宝可梦 | Showdown spriteid | 正面动画来源 | 列表图标来源 |
| --- | --- | --- | --- | --- |
| 0161 | 尾立 | sentret | [gen5ani/sentret.gif](https://play.pokemonshowdown.com/sprites/gen5ani/sentret.gif) | [图标雪碧图基础形态格](https://play.pokemonshowdown.com/sprites/pokemonicons-sheet.png)（图鉴格 161） |
| 0162 | 大尾立 | furret | [gen5ani/furret.gif](https://play.pokemonshowdown.com/sprites/gen5ani/furret.gif) | [图标雪碧图基础形态格](https://play.pokemonshowdown.com/sprites/pokemonicons-sheet.png)（图鉴格 162） |
| 0163 | 咕咕 | hoothoot | [gen5ani/hoothoot.gif](https://play.pokemonshowdown.com/sprites/gen5ani/hoothoot.gif) | [图标雪碧图基础形态格](https://play.pokemonshowdown.com/sprites/pokemonicons-sheet.png)（图鉴格 163） |
| 0164 | 猫头夜鹰 | noctowl | [gen5ani/noctowl.gif](https://play.pokemonshowdown.com/sprites/gen5ani/noctowl.gif) | [图标雪碧图基础形态格](https://play.pokemonshowdown.com/sprites/pokemonicons-sheet.png)（图鉴格 164） |
| 0165 | 芭瓢虫 | ledyba | [gen5ani/ledyba.gif](https://play.pokemonshowdown.com/sprites/gen5ani/ledyba.gif) | [图标雪碧图基础形态格](https://play.pokemonshowdown.com/sprites/pokemonicons-sheet.png)（图鉴格 165） |
| 0166 | 安瓢虫 | ledian | [gen5ani/ledian.gif](https://play.pokemonshowdown.com/sprites/gen5ani/ledian.gif) | [图标雪碧图基础形态格](https://play.pokemonshowdown.com/sprites/pokemonicons-sheet.png)（图鉴格 166） |
| 0167 | 圆丝蛛 | spinarak | [gen5ani/spinarak.gif](https://play.pokemonshowdown.com/sprites/gen5ani/spinarak.gif) | [图标雪碧图基础形态格](https://play.pokemonshowdown.com/sprites/pokemonicons-sheet.png)（图鉴格 167） |
| 0168 | 阿利多斯 | ariados | [gen5ani/ariados.gif](https://play.pokemonshowdown.com/sprites/gen5ani/ariados.gif) | [图标雪碧图基础形态格](https://play.pokemonshowdown.com/sprites/pokemonicons-sheet.png)（图鉴格 168） |
| 0170 | 灯笼鱼 | chinchou | [gen5ani/chinchou.gif](https://play.pokemonshowdown.com/sprites/gen5ani/chinchou.gif) | [图标雪碧图基础形态格](https://play.pokemonshowdown.com/sprites/pokemonicons-sheet.png)（图鉴格 170） |
| 0171 | 电灯怪 | lanturn | [gen5ani/lanturn.gif](https://play.pokemonshowdown.com/sprites/gen5ani/lanturn.gif) | [图标雪碧图基础形态格](https://play.pokemonshowdown.com/sprites/pokemonicons-sheet.png)（图鉴格 171） |
| 0172 | 皮丘 | pichu | [gen5ani/pichu.gif](https://play.pokemonshowdown.com/sprites/gen5ani/pichu.gif) | [图标雪碧图基础形态格](https://play.pokemonshowdown.com/sprites/pokemonicons-sheet.png)（图鉴格 172） |
| 0173 | 皮宝宝 | cleffa | [gen5ani/cleffa.gif](https://play.pokemonshowdown.com/sprites/gen5ani/cleffa.gif) | [图标雪碧图基础形态格](https://play.pokemonshowdown.com/sprites/pokemonicons-sheet.png)（图鉴格 173） |
| 0174 | 宝宝丁 | igglybuff | [gen5ani/igglybuff.gif](https://play.pokemonshowdown.com/sprites/gen5ani/igglybuff.gif) | [图标雪碧图基础形态格](https://play.pokemonshowdown.com/sprites/pokemonicons-sheet.png)（图鉴格 174） |
| 0175 | 波克比 | togepi | [gen5ani/togepi.gif](https://play.pokemonshowdown.com/sprites/gen5ani/togepi.gif) | [图标雪碧图基础形态格](https://play.pokemonshowdown.com/sprites/pokemonicons-sheet.png)（图鉴格 175） |
| 0176 | 波克基古 | togetic | [gen5ani/togetic.gif](https://play.pokemonshowdown.com/sprites/gen5ani/togetic.gif) | [图标雪碧图基础形态格](https://play.pokemonshowdown.com/sprites/pokemonicons-sheet.png)（图鉴格 176） |
| 0177 | 天然雀 | natu | [gen5ani/natu.gif](https://play.pokemonshowdown.com/sprites/gen5ani/natu.gif) | [图标雪碧图基础形态格](https://play.pokemonshowdown.com/sprites/pokemonicons-sheet.png)（图鉴格 177） |
| 0178 | 天然鸟 | xatu | [gen5ani/xatu.gif](https://play.pokemonshowdown.com/sprites/gen5ani/xatu.gif) | [图标雪碧图基础形态格](https://play.pokemonshowdown.com/sprites/pokemonicons-sheet.png)（图鉴格 178） |
| 0179 | 咩利羊 | mareep | [gen5ani/mareep.gif](https://play.pokemonshowdown.com/sprites/gen5ani/mareep.gif) | [图标雪碧图基础形态格](https://play.pokemonshowdown.com/sprites/pokemonicons-sheet.png)（图鉴格 179） |
| 0180 | 茸茸羊 | flaaffy | [gen5ani/flaaffy.gif](https://play.pokemonshowdown.com/sprites/gen5ani/flaaffy.gif) | [图标雪碧图基础形态格](https://play.pokemonshowdown.com/sprites/pokemonicons-sheet.png)（图鉴格 180） |
| 0181 | 电龙 | ampharos | [gen5ani/ampharos.gif](https://play.pokemonshowdown.com/sprites/gen5ani/ampharos.gif) | [图标雪碧图基础形态格](https://play.pokemonshowdown.com/sprites/pokemonicons-sheet.png)（图鉴格 181） |
| 0183 | 玛力露 | marill | [gen5ani/marill.gif](https://play.pokemonshowdown.com/sprites/gen5ani/marill.gif) | [图标雪碧图基础形态格](https://play.pokemonshowdown.com/sprites/pokemonicons-sheet.png)（图鉴格 183） |
| 0184 | 玛力露丽 | azumarill | [gen5ani/azumarill.gif](https://play.pokemonshowdown.com/sprites/gen5ani/azumarill.gif) | [图标雪碧图基础形态格](https://play.pokemonshowdown.com/sprites/pokemonicons-sheet.png)（图鉴格 184） |
| 0185 | 树才怪 | sudowoodo | [gen5ani/sudowoodo.gif](https://play.pokemonshowdown.com/sprites/gen5ani/sudowoodo.gif) | [图标雪碧图基础形态格](https://play.pokemonshowdown.com/sprites/pokemonicons-sheet.png)（图鉴格 185） |
| 0187 | 毽子草 | hoppip | [gen5ani/hoppip.gif](https://play.pokemonshowdown.com/sprites/gen5ani/hoppip.gif) | [图标雪碧图基础形态格](https://play.pokemonshowdown.com/sprites/pokemonicons-sheet.png)（图鉴格 187） |
| 0188 | 毽子花 | skiploom | [gen5ani/skiploom.gif](https://play.pokemonshowdown.com/sprites/gen5ani/skiploom.gif) | [图标雪碧图基础形态格](https://play.pokemonshowdown.com/sprites/pokemonicons-sheet.png)（图鉴格 188） |
| 0189 | 毽子棉 | jumpluff | [gen5ani/jumpluff.gif](https://play.pokemonshowdown.com/sprites/gen5ani/jumpluff.gif) | [图标雪碧图基础形态格](https://play.pokemonshowdown.com/sprites/pokemonicons-sheet.png)（图鉴格 189） |
| 0190 | 长尾怪手 | aipom | [gen5ani/aipom.gif](https://play.pokemonshowdown.com/sprites/gen5ani/aipom.gif) | [图标雪碧图基础形态格](https://play.pokemonshowdown.com/sprites/pokemonicons-sheet.png)（图鉴格 190） |
| 0191 | 向日种子 | sunkern | [gen5ani/sunkern.gif](https://play.pokemonshowdown.com/sprites/gen5ani/sunkern.gif) | [图标雪碧图基础形态格](https://play.pokemonshowdown.com/sprites/pokemonicons-sheet.png)（图鉴格 191） |
| 0192 | 向日花怪 | sunflora | [gen5ani/sunflora.gif](https://play.pokemonshowdown.com/sprites/gen5ani/sunflora.gif) | [图标雪碧图基础形态格](https://play.pokemonshowdown.com/sprites/pokemonicons-sheet.png)（图鉴格 192） |
| 0193 | 蜻蜻蜓 | yanma | [gen5ani/yanma.gif](https://play.pokemonshowdown.com/sprites/gen5ani/yanma.gif) | [图标雪碧图基础形态格](https://play.pokemonshowdown.com/sprites/pokemonicons-sheet.png)（图鉴格 193） |
| 0194 | 乌波 | wooper | [gen5ani/wooper.gif](https://play.pokemonshowdown.com/sprites/gen5ani/wooper.gif) | [图标雪碧图基础形态格](https://play.pokemonshowdown.com/sprites/pokemonicons-sheet.png)（图鉴格 194） |
| 0195 | 沼王 | quagsire | [gen5ani/quagsire.gif](https://play.pokemonshowdown.com/sprites/gen5ani/quagsire.gif) | [图标雪碧图基础形态格](https://play.pokemonshowdown.com/sprites/pokemonicons-sheet.png)（图鉴格 195） |
| 0198 | 黑暗鸦 | murkrow | [gen5ani/murkrow.gif](https://play.pokemonshowdown.com/sprites/gen5ani/murkrow.gif) | [图标雪碧图基础形态格](https://play.pokemonshowdown.com/sprites/pokemonicons-sheet.png)（图鉴格 198） |
| 0200 | 梦妖 | misdreavus | [gen5ani/misdreavus.gif](https://play.pokemonshowdown.com/sprites/gen5ani/misdreavus.gif) | [图标雪碧图基础形态格](https://play.pokemonshowdown.com/sprites/pokemonicons-sheet.png)（图鉴格 200） |
| 0201 | 未知图腾 | unown | [gen5ani/unown.gif](https://play.pokemonshowdown.com/sprites/gen5ani/unown.gif) | [图标雪碧图基础形态格](https://play.pokemonshowdown.com/sprites/pokemonicons-sheet.png)（图鉴格 201） |
| 0202 | 果然翁 | wobbuffet | [gen5ani/wobbuffet.gif](https://play.pokemonshowdown.com/sprites/gen5ani/wobbuffet.gif) | [图标雪碧图基础形态格](https://play.pokemonshowdown.com/sprites/pokemonicons-sheet.png)（图鉴格 202） |
| 0203 | 麒麟奇 | girafarig | [gen5ani/girafarig.gif](https://play.pokemonshowdown.com/sprites/gen5ani/girafarig.gif) | [图标雪碧图基础形态格](https://play.pokemonshowdown.com/sprites/pokemonicons-sheet.png)（图鉴格 203） |
| 0204 | 榛果球 | pineco | [gen5ani/pineco.gif](https://play.pokemonshowdown.com/sprites/gen5ani/pineco.gif) | [图标雪碧图基础形态格](https://play.pokemonshowdown.com/sprites/pokemonicons-sheet.png)（图鉴格 204） |
| 0205 | 佛烈托斯 | forretress | [gen5ani/forretress.gif](https://play.pokemonshowdown.com/sprites/gen5ani/forretress.gif) | [图标雪碧图基础形态格](https://play.pokemonshowdown.com/sprites/pokemonicons-sheet.png)（图鉴格 205） |
| 0206 | 土龙弟弟 | dunsparce | [gen5ani/dunsparce.gif](https://play.pokemonshowdown.com/sprites/gen5ani/dunsparce.gif) | [图标雪碧图基础形态格](https://play.pokemonshowdown.com/sprites/pokemonicons-sheet.png)（图鉴格 206） |
| 0207 | 天蝎 | gligar | [gen5ani/gligar.gif](https://play.pokemonshowdown.com/sprites/gen5ani/gligar.gif) | [图标雪碧图基础形态格](https://play.pokemonshowdown.com/sprites/pokemonicons-sheet.png)（图鉴格 207） |
| 0209 | 布鲁 | snubbull | [gen5ani/snubbull.gif](https://play.pokemonshowdown.com/sprites/gen5ani/snubbull.gif) | [图标雪碧图基础形态格](https://play.pokemonshowdown.com/sprites/pokemonicons-sheet.png)（图鉴格 209） |
| 0210 | 布鲁皇 | granbull | [gen5ani/granbull.gif](https://play.pokemonshowdown.com/sprites/gen5ani/granbull.gif) | [图标雪碧图基础形态格](https://play.pokemonshowdown.com/sprites/pokemonicons-sheet.png)（图鉴格 210） |
| 0211 | 千针鱼 | qwilfish | [gen5ani/qwilfish.gif](https://play.pokemonshowdown.com/sprites/gen5ani/qwilfish.gif) | [图标雪碧图基础形态格](https://play.pokemonshowdown.com/sprites/pokemonicons-sheet.png)（图鉴格 211） |
| 0213 | 壶壶 | shuckle | [gen5ani/shuckle.gif](https://play.pokemonshowdown.com/sprites/gen5ani/shuckle.gif) | [图标雪碧图基础形态格](https://play.pokemonshowdown.com/sprites/pokemonicons-sheet.png)（图鉴格 213） |
| 0214 | 赫拉克罗斯 | heracross | [gen5ani/heracross.gif](https://play.pokemonshowdown.com/sprites/gen5ani/heracross.gif) | [图标雪碧图基础形态格](https://play.pokemonshowdown.com/sprites/pokemonicons-sheet.png)（图鉴格 214） |
| 0215 | 狃拉 | sneasel | [gen5ani/sneasel.gif](https://play.pokemonshowdown.com/sprites/gen5ani/sneasel.gif) | [图标雪碧图基础形态格](https://play.pokemonshowdown.com/sprites/pokemonicons-sheet.png)（图鉴格 215） |
| 0216 | 熊宝宝 | teddiursa | [gen5ani/teddiursa.gif](https://play.pokemonshowdown.com/sprites/gen5ani/teddiursa.gif) | [图标雪碧图基础形态格](https://play.pokemonshowdown.com/sprites/pokemonicons-sheet.png)（图鉴格 216） |
| 0217 | 圈圈熊 | ursaring | [gen5ani/ursaring.gif](https://play.pokemonshowdown.com/sprites/gen5ani/ursaring.gif) | [图标雪碧图基础形态格](https://play.pokemonshowdown.com/sprites/pokemonicons-sheet.png)（图鉴格 217） |
| 0218 | 熔岩虫 | slugma | [gen5ani/slugma.gif](https://play.pokemonshowdown.com/sprites/gen5ani/slugma.gif) | [图标雪碧图基础形态格](https://play.pokemonshowdown.com/sprites/pokemonicons-sheet.png)（图鉴格 218） |
| 0219 | 熔岩蜗牛 | magcargo | [gen5ani/magcargo.gif](https://play.pokemonshowdown.com/sprites/gen5ani/magcargo.gif) | [图标雪碧图基础形态格](https://play.pokemonshowdown.com/sprites/pokemonicons-sheet.png)（图鉴格 219） |
| 0220 | 小山猪 | swinub | [gen5ani/swinub.gif](https://play.pokemonshowdown.com/sprites/gen5ani/swinub.gif) | [图标雪碧图基础形态格](https://play.pokemonshowdown.com/sprites/pokemonicons-sheet.png)（图鉴格 220） |
| 0221 | 长毛猪 | piloswine | [gen5ani/piloswine.gif](https://play.pokemonshowdown.com/sprites/gen5ani/piloswine.gif) | [图标雪碧图基础形态格](https://play.pokemonshowdown.com/sprites/pokemonicons-sheet.png)（图鉴格 221） |
| 0222 | 太阳珊瑚 | corsola | [gen5ani/corsola.gif](https://play.pokemonshowdown.com/sprites/gen5ani/corsola.gif) | [图标雪碧图基础形态格](https://play.pokemonshowdown.com/sprites/pokemonicons-sheet.png)（图鉴格 222） |
| 0223 | 铁炮鱼 | remoraid | [gen5ani/remoraid.gif](https://play.pokemonshowdown.com/sprites/gen5ani/remoraid.gif) | [图标雪碧图基础形态格](https://play.pokemonshowdown.com/sprites/pokemonicons-sheet.png)（图鉴格 223） |
| 0224 | 章鱼桶 | octillery | [gen5ani/octillery.gif](https://play.pokemonshowdown.com/sprites/gen5ani/octillery.gif) | [图标雪碧图基础形态格](https://play.pokemonshowdown.com/sprites/pokemonicons-sheet.png)（图鉴格 224） |
| 0225 | 信使鸟 | delibird | [gen5ani/delibird.gif](https://play.pokemonshowdown.com/sprites/gen5ani/delibird.gif) | [图标雪碧图基础形态格](https://play.pokemonshowdown.com/sprites/pokemonicons-sheet.png)（图鉴格 225） |
| 0226 | 巨翅飞鱼 | mantine | [gen5ani/mantine.gif](https://play.pokemonshowdown.com/sprites/gen5ani/mantine.gif) | [图标雪碧图基础形态格](https://play.pokemonshowdown.com/sprites/pokemonicons-sheet.png)（图鉴格 226） |
| 0227 | 盔甲鸟 | skarmory | [gen5ani/skarmory.gif](https://play.pokemonshowdown.com/sprites/gen5ani/skarmory.gif) | [图标雪碧图基础形态格](https://play.pokemonshowdown.com/sprites/pokemonicons-sheet.png)（图鉴格 227） |
| 0228 | 戴鲁比 | houndour | [gen5ani/houndour.gif](https://play.pokemonshowdown.com/sprites/gen5ani/houndour.gif) | [图标雪碧图基础形态格](https://play.pokemonshowdown.com/sprites/pokemonicons-sheet.png)（图鉴格 228） |
| 0229 | 黑鲁加 | houndoom | [gen5ani/houndoom.gif](https://play.pokemonshowdown.com/sprites/gen5ani/houndoom.gif) | [图标雪碧图基础形态格](https://play.pokemonshowdown.com/sprites/pokemonicons-sheet.png)（图鉴格 229） |
| 0231 | 小小象 | phanpy | [gen5ani/phanpy.gif](https://play.pokemonshowdown.com/sprites/gen5ani/phanpy.gif) | [图标雪碧图基础形态格](https://play.pokemonshowdown.com/sprites/pokemonicons-sheet.png)（图鉴格 231） |
| 0232 | 顿甲 | donphan | [gen5ani/donphan.gif](https://play.pokemonshowdown.com/sprites/gen5ani/donphan.gif) | [图标雪碧图基础形态格](https://play.pokemonshowdown.com/sprites/pokemonicons-sheet.png)（图鉴格 232） |
| 0234 | 惊角鹿 | stantler | [gen5ani/stantler.gif](https://play.pokemonshowdown.com/sprites/gen5ani/stantler.gif) | [图标雪碧图基础形态格](https://play.pokemonshowdown.com/sprites/pokemonicons-sheet.png)（图鉴格 234） |
| 0235 | 图图犬 | smeargle | [gen5ani/smeargle.gif](https://play.pokemonshowdown.com/sprites/gen5ani/smeargle.gif) | [图标雪碧图基础形态格](https://play.pokemonshowdown.com/sprites/pokemonicons-sheet.png)（图鉴格 235） |
| 0236 | 无畏小子 | tyrogue | [gen5ani/tyrogue.gif](https://play.pokemonshowdown.com/sprites/gen5ani/tyrogue.gif) | [图标雪碧图基础形态格](https://play.pokemonshowdown.com/sprites/pokemonicons-sheet.png)（图鉴格 236） |
| 0237 | 战舞郎 | hitmontop | [gen5ani/hitmontop.gif](https://play.pokemonshowdown.com/sprites/gen5ani/hitmontop.gif) | [图标雪碧图基础形态格](https://play.pokemonshowdown.com/sprites/pokemonicons-sheet.png)（图鉴格 237） |
| 0238 | 迷唇娃 | smoochum | [gen5ani/smoochum.gif](https://play.pokemonshowdown.com/sprites/gen5ani/smoochum.gif) | [图标雪碧图基础形态格](https://play.pokemonshowdown.com/sprites/pokemonicons-sheet.png)（图鉴格 238） |
| 0239 | 电击怪 | elekid | [gen5ani/elekid.gif](https://play.pokemonshowdown.com/sprites/gen5ani/elekid.gif) | [图标雪碧图基础形态格](https://play.pokemonshowdown.com/sprites/pokemonicons-sheet.png)（图鉴格 239） |
| 0240 | 鸭嘴宝宝 | magby | [gen5ani/magby.gif](https://play.pokemonshowdown.com/sprites/gen5ani/magby.gif) | [图标雪碧图基础形态格](https://play.pokemonshowdown.com/sprites/pokemonicons-sheet.png)（图鉴格 240） |
| 0241 | 大奶罐 | miltank | [gen5ani/miltank.gif](https://play.pokemonshowdown.com/sprites/gen5ani/miltank.gif) | [图标雪碧图基础形态格](https://play.pokemonshowdown.com/sprites/pokemonicons-sheet.png)（图鉴格 241） |
| 0243 | 雷公 | raikou | [gen5ani/raikou.gif](https://play.pokemonshowdown.com/sprites/gen5ani/raikou.gif) | [图标雪碧图基础形态格](https://play.pokemonshowdown.com/sprites/pokemonicons-sheet.png)（图鉴格 243） |
| 0244 | 炎帝 | entei | [gen5ani/entei.gif](https://play.pokemonshowdown.com/sprites/gen5ani/entei.gif) | [图标雪碧图基础形态格](https://play.pokemonshowdown.com/sprites/pokemonicons-sheet.png)（图鉴格 244） |
| 0245 | 水君 | suicune | [gen5ani/suicune.gif](https://play.pokemonshowdown.com/sprites/gen5ani/suicune.gif) | [图标雪碧图基础形态格](https://play.pokemonshowdown.com/sprites/pokemonicons-sheet.png)（图鉴格 245） |
| 0246 | 幼基拉斯 | larvitar | [gen5ani/larvitar.gif](https://play.pokemonshowdown.com/sprites/gen5ani/larvitar.gif) | [图标雪碧图基础形态格](https://play.pokemonshowdown.com/sprites/pokemonicons-sheet.png)（图鉴格 246） |
| 0247 | 沙基拉斯 | pupitar | [gen5ani/pupitar.gif](https://play.pokemonshowdown.com/sprites/gen5ani/pupitar.gif) | [图标雪碧图基础形态格](https://play.pokemonshowdown.com/sprites/pokemonicons-sheet.png)（图鉴格 247） |
| 0248 | 班基拉斯 | tyranitar | [gen5ani/tyranitar.gif](https://play.pokemonshowdown.com/sprites/gen5ani/tyranitar.gif) | [图标雪碧图基础形态格](https://play.pokemonshowdown.com/sprites/pokemonicons-sheet.png)（图鉴格 248） |
| 0249 | 洛奇亚 | lugia | [gen5ani/lugia.gif](https://play.pokemonshowdown.com/sprites/gen5ani/lugia.gif) | [图标雪碧图基础形态格](https://play.pokemonshowdown.com/sprites/pokemonicons-sheet.png)（图鉴格 249） |
| 0250 | 凤王 | hooh | [gen5ani/hooh.gif](https://play.pokemonshowdown.com/sprites/gen5ani/hooh.gif) | [图标雪碧图基础形态格](https://play.pokemonshowdown.com/sprites/pokemonicons-sheet.png)（图鉴格 250） |
| 0251 | 时拉比 | celebi | [gen5ani/celebi.gif](https://play.pokemonshowdown.com/sprites/gen5ani/celebi.gif) | [图标雪碧图基础形态格](https://play.pokemonshowdown.com/sprites/pokemonicons-sheet.png)（图鉴格 251） |


帧图集保存到 assets/ui/showdown/ani/<playtest_id>.png，列表图标保存到 assets/ui/showdown/icon/<playtest_id>.png，逐帧播放元数据追加到 dex_sprites.gd。导入器 scripts/tools/import_showdown_selection_sprites.py 与 scripts/tools/import_showdown_selection_icons.py 只生成本轮缺失的 80 个编号。

## 剧情地图菜单

menu/ 的七张原始 PNG 来自 https://play.pokemonshowdown.com/sprites/itemicons/ ，文件名与来源一致。按图鉴、地图、背包、卡片、设置、存档、退出依次使用 poke-radar、town-map、explorer-kit、pass、vs-recorder、journal、eject-button。

## 自由对战携带道具图标（一期 45 件）

`items/<id>.png` 的 45 张图标原样取自 `docs/reference/pokemonshowdown_items/` 的道具图标归档（该目录带 `.gdignore`，运行时禁止引用）。按 `清单/道具资源清单.csv` 的 `道具ID` 匹配同行的“本地路径”，逐字节复制为 `assets/ui/showdown/items/<id>.png`，未缩放、未重绘、未改透明通道；全部为 24×24 RGBA PNG。Godot 以无损纹理导入（`compress/mode=0`、`mipmaps/generate=false`），界面绘制使用 `TEXTURE_FILTER_NEAREST`，按 24×24、48×48（列表放大，若采用）、72×72 整数倍显示。

- 数据源：`https://play.pokemonshowdown.com/sprites/itemicons-sheet.png?v1`（Showdown 道具图标雪碧图），逐件核对入口见归档说明 `docs/reference/pokemonshowdown_items/README.md`。
- 用途与引用：仅用于自由对战组队界面的携带道具选择面板和队伍槽回显；注册表 `scripts/playtest/held_items.gd` 通过 `icon` 字段提供路径，逐件校验见 `tests/held_item_catalog_test.gd`。
- 映射：`<id>` 为 Showdown 道具 ID，对应关系与中文名、分类、效果见 `scripts/playtest/held_items.gd` 与 `docs/自由对战携带物接入建议.md`。
- 覆盖：18 件属性增强道具、17 块属性石板、4 块天气岩石、力量头带、博识眼镜、达人带、广角镜、光之黏土、文柚果，共 45 件。

## 自由对战携带道具图标（二期新增 55 件）

二期在一期 45 件基础上新增以下 55 张图标。每张原图均按 `docs/reference/pokemonshowdown_items/清单/道具资源清单.csv` 的 `道具ID` 找到同行“本地路径”，逐字节复制到 `items/<id>.png`；没有改色、缩放、裁切或重绘。归档保留原始 24×24 RGBA PNG，运行时只引用本地 `assets/ui/showdown/items/`，不依赖带 `.gdignore` 的参考目录。每张图均有 Godot texture `.import` 元数据，采用无损压缩并关闭 mipmap。

| 组别 | 新增 ID |
| --- | --- |
| 树果：解除异常与回复 | `cheriberry`, `chestoberry`, `pechaberry`, `rawstberry`, `aspearberry`, `persimberry`, `lumberry`, `oranberry` |
| 树果：低血强化与受击强化 | `liechiberry`, `ganlonberry`, `salacberry`, `petayaberry`, `apicotberry`, `keeberry`, `marangaberry` |
| 树果：抗性 | `occaberry`, `passhoberry`, `wacanberry`, `rindoberry`, `yacheberry`, `chopleberry`, `kebiaberry`, `shucaberry`, `cobaberry`, `payapaberry`, `tangaberry`, `chartiberry`, `kasibberry`, `habanberry`, `colburberry`, `babiriberry`, `roseliberry`, `chilanberry` |
| 辅助 | `weaknesspolicy`, `absorbbulb`, `cellbattery`, `luminousmoss`, `snowball`, `whiteherb`, `clearamulet`, `adrenalineorb`, `throatspray`, `blunderpolicy`, `brightpowder`, `bigroot`, `floatstone`, `safetygoggles`, `focusband`, `focussash` |
| 专属 | `eviolite`, `lightball`, `souldew`, `adamantorb`, `lustrousorb`, `griseousorb` |

图标雪碧图地址、Showdown 道具页和每个条目的本地归档路径仍以 CSV 行记录为准；原始图像与运行时副本由扩展后的 `tests/held_item_catalog_test.gd` 校验尺寸、可加载性和字节一致性。注册表最终覆盖 100 件：属性 18、石板 17、增伤 3、辅助 18、天气 4、树果 34、专属 6。

## 自由对战携带物三期

沿用前两期的 Showdown 本地归档。新增 50 张 24×24 透明 PNG，文件名为稳定 ID，原图路径、来源页面、雪碧图位置及运行时文件 SHA-256 见[150 件图标核对表](../../../docs/自由对战携带物三期验收/图标核对.csv)。每张图片与清单指定原图逐字节相同。未重新绘制或二次编码。三期完成后共 150 件，属性 18、石板 17、增伤 10、辅助 48、天气 5、树果 46、专属 6。
