# 六招独立视效：即时战斗试玩版

招式参数取项目既有招式表，玩法和视觉参考主系列招式描述。可核对的来源是《白金》提取的 [神通力](https://raw.githubusercontent.com/pret/pokeplatinum/main/res/moves/extrasensory/data.json)、[勇鸟猛攻](https://raw.githubusercontent.com/pret/pokeplatinum/main/res/moves/brave_bird/data.json)、[爆裂拳](https://raw.githubusercontent.com/pret/pokeplatinum/main/res/moves/dynamic_punch/data.json)、[垃圾射击](https://raw.githubusercontent.com/pret/pokeplatinum/main/res/moves/gunk_shot/data.json)、[熔岩风暴](https://raw.githubusercontent.com/pret/pokeplatinum/main/res/moves/magma_storm/data.json)，以及《剑／盾》[招式机描述](https://gist.github.com/SciresM/b4b2ffa89724ae7895d1009af3854529) 中的 TM86 潜灵奇袭。原作回合数没有硬套为视觉时长；特别是熔岩风暴不改写本项目既有束缚规则。

| 招式 | 试玩规则 | 美术结算 |
|---|---|---|
| 神通力 | 全场软锁特殊弹道，一次命中；仍走已有畏缩判定 | 连续粉色光束。实际命中后光球保持连线并抬升目标显示像；横向撕扯由仅采样角色当前帧的像素着色器完成。球散后显示像加速落回原高度；不额外硬控、扣血或改变高度碰撞。 |
| 潜灵奇袭 | 首按入影，无攻击；使用正常冷却，次按才从原目标侧前方出影并索敌。一次 PP，目标换人时不打替补。可破守住，不破光墙，不跳过 Shift。 | 墨紫裂缝、吸入、隐去、出影裂口、斜向破出与真命中暗刃。 |
| 勇鸟猛攻 | 叶刃式锁定突击，实际伤害触发反伤（约三分之一，沿用相关特性豁免）。 | 起手明显腾空，在最高点化为银白色线型飞鸟，沿真实索敌路径俯冲；命中展开破空光环、银羽与亮星，实际反伤才在自身反馈。腾空与变形不改变碰撞高度。 |
| 爆裂拳 | 叶刃式锁定突击，保留原命中率和命中后的混乱判定。 | 真路径短尘尾；真命中时白热核心、不同节奏的多瓣火团和三层外扩冲击壳相继炸开。落空没有爆心，视觉范围不等于伤害范围。 |
| 垃圾射击 | 改为全场软锁投射，保留毒属性物理攻击、一次结算和中毒率。 | 粗大的连续毒光波从施法者口部连到弹道前沿，夹杂旋卷的易拉罐、包装碎片与垃圾袋；真命中后再连约 0.7 秒，没有追加伤害。守住、替身或失准只收束光波，独立中毒反馈仍须真实中毒。 |
| 熔岩风暴 | 全场软锁特殊弹道，共用既有束缚、缓速、持续掉血和离场规则。 | 飞行热流由明暗两股火舌绕行，命中爆出熔壳与暖色火光。实际束缚才生成随目标移动的大体积火龙卷：内圈白黄，外圈橙红，可辨认分叉火舌，开场高而明亮，维持段收小但保留火焰体积；真实掉血才加亮脉冲。 |

`SixMoveArt` 从战斗状态及场上实际运动采样取画面，不改变命中判定。透明纹理由 `scripts/tools/build_six_move_vfx.py` 生成；音源、触发和批量验证见 [音效记录](six_move_audio.md)。
