# 冰冻牙、意念头锤、双刃头锤与放电：战斗音效

这 10 个 WAV 位于 `assets/audio/sfx/move_cc0/`。开源录音与本次新合成的声部独立于游戏录音归档：不使用第四世代 MP3，也不把命中、反伤等结果提前混进起手音。

| 招式 | 起手／移动（−8 dB） | 释放、命中、反伤 |
|---|---|---|
| #423 冰冻牙 | `ice_fang` 740 ms。低频吐息与掠风，叠加细碎冷哨。 | `ice_fang_impact` 227 ms。一次咬合脆响，余下冰粒音递减。 |
| #428 意念头锤 | `zen_headbutt` 750 ms。两个频率从高低两端向 333 Hz 收拢，叠加轻微力场音。 | `zen_headbutt_impact` 218 ms。短促的低频闷击，尾部保留少量共振。 |
| #457 双刃头锤 | `head_smash` 783 ms。低沉碾压声中穿插岩屑摩擦颗粒。 | `head_smash_impact` 245 ms。石质重击及下行低频。反伤真实扣血时另播 `head_smash_recoil`（215 ms，−17 dB），音高反向回弹。 |
| #435 放电 | `discharge` 246 ms。随使用者实际前摇微调播放速度的升调电流。 | 释放时一次 `discharge_pulse`（386 ms，−10 dB），命中另有 `discharge_impact`（148 ms）。后者表示实际电击，不表示麻痹。 |

- `MoveSfx` 通过编号查表，中文名兜底。突进声跟随首个移动帧，接触或取消时淡出。放电蓄力从前摇开始，取消没有脉冲；正常放出但敌方在范围外、闪避或免疫时有脉冲，无命中声。
- 四招的 `_impact` 都取代通用打击声，在敌方实际损失 HP 且战斗音效限流允许时播放，沿用克制倍数对应的 −11／−13／−15 dB。替身吸收伤害不播本体命中声。双刃头锤未命中、坚硬脑袋或魔法防守免除反伤时，不播回弹。
- 所有 WAV 为单声道 44.1 kHz、PCM16、峰值 0.82。Godot 导入禁用循环、二次归一及裁边。全部使用项目 SFX 总线及原有音乐闪避。

## 来源与离线重建

读取 [泰山压顶／念力的开放音源混剪](move_sfx_mapping.md) 中四个现有 WAV；脚本逐个核对 SHA-256。它们使用的第三方原始音源均标注 [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/)：

| 本地输入 | 上游来源 |
|---|---|
| `body_slam.wav` | [pyranostudios · Air whoosh](https://opengameart.org/content/air-whoosh) 的 `whoosh2_0.wav`；[qubodup · Impact](https://opengameart.org/content/impact) 的 `qubodupImpactStone.flac`。 |
| `body_slam_land.wav` | 上述风声、石质冲击，加 [Kenney · Sci-Fi Sounds](https://opengameart.org/content/sci-fi-sounds) 的 `lowFrequency_explosion_001.ogg`。 |
| `body_slam_impact.wav` | qubodup 的 `qubodupImpactMeat02.flac`、`qubodupImpactStone.flac`。 |
| `confusion_clash.wav` | Kenney 的 `forceField_002.ogg`。 |

本次新增的振荡器、滤波噪声与颗粒脉冲全部由脚本根据固定种子合成。第三方音源许可不涵盖项目里的其他录音和美术。现有四条输入齐全时，重建无需联网或安装 FFmpeg。已验证 Python 3.12、NumPy 2.3.5、SciPy 1.17.0。

在项目根目录执行：

```sh
python scripts/tools/build_fang_hammer_discharge_sfx.py
godot --headless --path . --import
godot --headless --path . --script res://tests/fang_hammer_discharge_audio_test.gd -- --mix
```

生成器追加 `--out <目录>` 可在项目外试建。测试用真实战斗的 22 种场景逐帧比对播放器、扣血及反伤；额外参数 `-- --mix` 在默认 Master 总线末尾临时采样，按效果拔群音量验证四招叠加声部非静音、无削波、能按时释放。仅做事件测试时可省略此参数。
