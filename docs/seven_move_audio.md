# 七招实时战斗专属音效

这组共 20 条 WAV。优先复用项目内已审核的 CC0 音源进行重新剪辑，缺少成品的部分用固定种子程序合成。没有加入或把任何原版游戏录音标为开源。音频为 44.1 kHz 单声道 PCM16，按独立事件播放，混音时使用原有 SFX 总线和自动回收。

| 招式 | 释放与命中 | 真实结算后才有的额外声音 |
| --- | --- | --- |
| 龙息 #225 | 低频喉鸣持续喷流，命中是短气浪和钝碰。 | 不额外播放通用命中音。 |
| 喷火 #284 | 分层低鸣与一连串熔气裂响，命中是单次岩壳冲击。 | 无独立周期伤害音。 |
| 真气拳 #264 | 聚气的双频渐升、出拳的短风压、到达敌方后的实心重响分离。 | 前摇被实际打断时为独立的泄气音，不播出拳与命中。 |
| 龙尾 #525 | 快速弧形掠风与尾端触地般的钝亮拍击。 | 成功换下目标才有抽离声，不是每次命中都播放。 |
| 吸取之吻 #577 | 暖色上行共鸣；命中时轻折返。 | 实际回复 HP 才响较安静的回流音。 |
| 彗星拳 #309 | 短风声中三颗递进的金属亮点，命中是金属碰撞加低频。 | 实际提升攻击后才播上行提示。 |
| 魔法火焰 #595 | 螺旋调制的火风、较亮的三次泛音与一次真实火焰接触。 | 实际降低特攻才播放下行提示。 |

`SevenMoveSfx.play(host, id, phase)` 区分 `release`、`charge`、`interrupt`、`switch`、`heal`、`attack_up`、`sp_attack_down`；伤害路径经 `MoveSfx.rush_impact` 选择专属 `hit`，保留原有克制音量层级和同帧限制。喷火释放音用发射时的 HP 比例减弱，近空血比满血低约 8 dB。默认起手选声对本组关闭，防止与真实阶段叠音。独立的换人、回血、升降能力提示不压背景音乐。

## 来源和重建

- **Kenney · Sci-Fi Sounds**（[作者页](https://kenney.nl/assets/sci-fi-sounds)、[OpenGameArt](https://opengameart.org/content/sci-fi-sounds)）：项目内 `confusion_clash` 的 `forceField_002.ogg` 以及 `body_slam_land` 的 `lowFrequency_explosion_001.ogg`。
- **pyranostudios · Air whoosh**（[发布页](https://opengameart.org/content/air-whoosh)）：项目内 `body_slam` 的 `whoosh2_0.wav` 气流层。
- **qubodup · Impact**（[发布页](https://opengameart.org/content/impact)）：项目 `body_slam*` 内的 `qubodupImpactStone.flac`、`qubodupImpactMeat02.flac`。底层校验详见 [对应工具](../scripts/tools/build_fang_hammer_discharge_sfx.py)。

上述素材由发布者以 [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/) 发布，其他声部由离线脚本合成。重建会强制核对四条项目底层的 SHA256，不需要再下载上游包：

```sh
python scripts/tools/build_seven_move_sfx.py --out /tmp/seven-move-rebuild
godot --headless --path . --import
godot --headless --path . --script res://tests/seven_move_audio_test.gd -- --mix
```
