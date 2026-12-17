# 神通力等六招：实战事件音效

旧项目即使存在同名的宝可梦游戏录音，也不把录音视为开放许可。这六招未找到现有明确开放授权的同名成品，采用项目内已经核对的 CC0 素材做底，再按招式新增程序合成声部。17 个 44.1 kHz 单声道 PCM16 WAV 均可离线重建。

| 招式 | 核心声音 | 触发边界 |
| --- | --- | --- |
| 神通力（326） | 连续变频光线、命中闭合音与抬升中的交错频率、解除后的短促下坠触地音。 | 实际释放光线；成功扣血才有闭合音；成功形成的光球结束落下时才有落地音。 |
| 潜灵奇袭（566） | 低频吸落和裂缝收口；二段独立的上挑撕裂和清晰出影风声。 | 入影、出影分开触发，隐藏等待无循环音；攻击命中才有斩击接触。 |
| 勇鸟猛攻（413） | 双层掠风和不等长翼尖气流；命中时有三簇递弱羽振。 | 实际突击开始播掠风，成功扣血播接触；施法者实际损失 HP 才有反冲。 |
| 爆裂拳（223） | 起步短砾和加速空气，不提前爆炸；接触后才有低频冲击和炸裂。 | 闪避、未命中或免疫不会播爆心。 |
| 垃圾射击（441） | 浑浊脉动、可辨的薄金属杂物响；命中带黏稠碎溅。 | 释放只出一束；命中音不代表必定中毒。 |
| 熔岩风暴（463） | 带转速变化的双层灼风；熔壳破裂、束缚起焰、真实周期灼烧分别有声音。 | 只有实际束缚才起焰，只有实际扣血的束缚周期才播脉冲，无常驻循环。 |

`SixMoveSfx.play(host, move_id, phase)` 由释放、入影、出影、落地、反冲、束缚及周期扣血事件调用。命中通过 `MoveSfx.rush_impact` 替代通用伤害音并沿用原有克制音量。六招跳过 `begin_cast` 的旧起手音，避免双重播放。反馈声使用 SFX 总线和播放器自动回收；安静的落地、反冲、起焰和束缚周期不再压背景乐。

## 音源和许可

- **Kenney · Sci-Fi Sounds**（[作者页](https://kenney.nl/assets/sci-fi-sounds)、[OpenGameArt](https://opengameart.org/content/sci-fi-sounds)）：复用现有 `confusion_clash.wav` 的 `forceField_002.ogg`；复用 `body_slam_land.wav` 中的 `lowFrequency_explosion_001.ogg`。
- **pyranostudios · Air whoosh**（[发布页](https://opengameart.org/content/air-whoosh)）：`whoosh2_0.wav` 已包含在 `body_slam.wav` 与 `body_slam_land.wav` 的气流层。
- **qubodup · Impact**（[发布页](https://opengameart.org/content/impact)）：`qubodupImpactStone.flac` 与 `qubodupImpactMeat02.flac` 已在 `body_slam*` 底层，提供着地、砾石及近身碰撞的触感。

这些第三方源素材由作者以 [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/) 发布；未引用任何原版宝可梦录音或音轨作为本组声部。其余声音由固定随机种子的振荡与滤波生成。重建会校验项目内四条已审计底层素材的哈希。

```sh
python scripts/tools/build_six_move_sfx.py
godot --headless --path . --import
godot --headless --path . --script res://tests/six_move_audio_test.gd -- --mix
```

可以用 `--out /tmp/six-move-sfx-rebuild` 导出重建结果、逐 WAV 校验。音频测试核对专属选路、未知事件静音、前摇不叠播、Master 总线无削波和播放器回收。
