# 历代训练家资源归档

打开 [角色图册](角色图册.html) 按世代浏览，点击角色名查看目录。原始图集可能有纯色底或索引色，显示时请按来源处理调色板。长条图点击可查看原始尺寸。角色表见 [角色配对](角色配对.csv)，文件路径、原包帧数、来源和 SHA-256 见 [来源与尺寸](来源与尺寸.csv)。

按主系列角色首次登场世代归类。叶子归第三世代，琴音和嘉德丽雅归第四世代，赤红归第一世代。造型、重制版和不同来源放在同一角色目录，英文 ID 用于识别，中文名仅供检索。暗之三位一体按一个原包条目统计。通用职业、未指名劲敌、阵营手下、电影道具和共享组件另存于“其他原包素材”，不计入人物数。原归档全部 401 张 PNG 均有副本，原包编号是 CSV 的从零开始的行索引。

|首登世代|条目|正面立绘|正面及地图（含三视图）|原包正面动画角色|
|---|---:|---:|---:|---:|
|1|16|15|15|11|
|2|15|15|15|12|
|3|30|29|29|11|
|4|34|34|34|26|
|5|34|34|34|33|
|6|19|19|19|0|
|7|20|20|20|0|
|8|22|22|22|0|
|9|17|17|17|0|
|合计|207|205|205|93|

原包 108 个具名或特定组合的正面立绘条目中，108 个已有相应地图图集或三视图。新归档 1137 张 PNG，含原包 401 张及外部补充 732 张、项目重绘 4 张，按文件计，保留不同版本，不代表独立图像数量。角色级配对仅说明同一人物有正面图和地图图集，未保证服装、调色、比例或动作逐一吻合。按常见 16×32、32×32 及小尺寸网格抽查不同画格，每个配对至少有一份能分出三个不同画格的地图图集。未逐帧验证方向、动作时序或在 Godot 中试播。第六至九世代新增正面图按静态素材使用。

## 补充与预览

- 205 个配对中，191 个优先展示动作图集，14 个优先展示 48×32 三视图。三视图只确认有正、背、侧三个朝向，不作完整走路循环统计。原始参考图继续保留。
- [Pokeweb](https://github.com/hzla/Pokeweb/tree/8b6619808386d0f53a6d95fd22da2258c25a57b8/public/images/overworlds) 合众地图编号为蕃石郎 282、北尚 185、南厦 113、红豆杉博士 111、罗德 172、暗之三位一体 164、维奥 173 和 280。32×32 纵排，含不同造型与动作，不能统一套用同一帧序。另从 pret/pokefirered 补入常青市老人的 old_man_1，依据 ViridianCity 的 LOCALID_VIRIDIAN_OLD_MAN。
- 克丽丝补入 [Heart & Soul](https://github.com/PokemonHnS-Development/pokemonHnS/releases) 的九份彩色素材，源文件沿用 may 目录。全册原先默认展示 Wilds 的 17 人中，17 人均已改为彩色版本，原文件保留。每位角色的首选图见 [图册预览选图](图册预览选图.csv)。
- 图册仅在浏览器预览中按角点颜色处理纯色底，点击查看未处理原图。带背面标识的角色没有正面图。图册在本地浏览器中打开，支持中英文检索。

## 尚未配齐


- 关都老人及宝可梦大叔有背面图和地图图，缺正面。老人另有站立图集。
- 这是本次收集范围，不是全系列 NPC 全集。图册中的地图图仅为示例，具体动作请打开人物目录。赤红的 HGSS 原图与 FRLG、Rogue 的骑车等动作分开保存，未取得用户示例的同一张作者拼版。

## 来源

- [Eevee Expo 1667](https://eeveeexpo.com/resources/1667/) 原包归档和作者信息见项目 docs/reference/eeveeexpo_1667_animated_trainer_intros。
- [Pokabbie 的 Emerald Rogue](https://github.com/Pokabbie/pokeemerald-rogue) 提供多世代 GBA 风格素材。RogueNPC 和 Rogue 保留不同上游目录。
- pret 的 [心金](https://github.com/pret/pokeheartgold)、[白金](https://github.com/pret/pokeplatinum)、[火红](https://github.com/pret/pokefirered)、[水晶](https://github.com/pret/pokecrystal) 提供地图图。
- [Wilds 作者名单](https://github.com/monhacks/wilds#readme) 包含 Internet_Goblin 等作者的主角图集。另有 [Pokémon Showdown](https://play.pokemonshowdown.com/sprites/trainers/) 及 [Bulbagarden Archives](https://archives.bulbagarden.net/) 的立绘与参考图。各文件的具体来源见 CSV。
- 保留原始 PNG，公开下载不等于取得再发行许可。对外发布前逐项核对上游授权和署名要求。此目录已用 .gdignore 隔离，未接入游戏或打包。

## 小驱和小步的彩色行走图

第七世代两位主角的地图目录下，Project_chase_walking.png 与 Project_elaine_walking.png 为项目重绘，参考各自正面立绘、Wilds 行走素材及第六世代两位主角的地图比例。保留帽子和服装，未绘制头顶搭档。原版行走、跑步、钓鱼素材均保留。

每张 144×32，透明索引色。每格 16×32，脚底基线为第 31 行（从 1 起算）。按 0 起算，向下播放 0、3、0、4，向上播放 1、5、1、6，向左播放 2、7、2、8，向右镜像左向。停步回各自首帧。

## 明耀和小照的彩色行走图

第八世代主角目录中的 Project_rei_walking.png 和 Project_akari_walking.png 根据各自立绘重新绘制。明耀保留红帽，小照保留白头巾和深蓝长发，两人均着调查队制服。色板各 16 项，含透明底。尺寸、方向顺序与脚底基线沿用上节九帧规范，参考卡鲁穆和莎莉娜的地图比例。仅用于归档和图册预览。

## 小遥选图

默认使用原包_220_POKEMONTRAINER_May.png 和红宝石／蓝宝石版 Rogue_RS_may_walking.png。Rogue_front_pics_may_front_pic.png 依赖外部调色板，只保留作来源档案。重新生成图册时优先使用上述配对。
