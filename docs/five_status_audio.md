# 治愈波动、水流环、羽栖、光墙、守住：开源音效

当前项目未找到这五招具备明确开放许可的对应成品。此次复用项目内已审核的 CC0 音源，按对应招式重新剪辑、编配与合成，不使用任一代宝可梦游戏录音，也不把旧录音误称为开源。

| 招式 | 释放音（羽栖在落地时） | 战斗逻辑确认后的反馈 |
|---|---|---|
| #505 治愈波动 | `heal_pulse`：暖色上行四音加流动感，随彩色波纹散开。 | `heal_pulse_heal`：仅实际恢复 HP 后的双音；画面三道波纹不代表三次治疗。 |
| #392 水流环 | `aqua_ring`：短水流环绕和递升气泡。 | `aqua_ring_heal`：真实回血的一小组水珠，音量较低且不重新压背景乐。 |
| #355 羽栖 | `roost`：软羽掠风和短下沉气声。 | `roost_heal`：休息完成且恢复 HP 时的暖色三音；中断不响。 |
| #113 光墙 | `light_screen`：平面展开的三道晶片锁定音。 | `light_screen_mitigate`：实际特殊减伤时的薄折射声；`light_screen_break` 只在实际拆墙时使用。 |
| #182 守住 | `protect`：较低、短促的闭壳力场。 | `protect_block`：有效格挡时的单次硬响，不模拟破盾。 |

运行时由实际释放事件调用 `MoveSfx.play`；羽栖在真实落地、开始休息时播放。五条释放音沿用原出手的播放器和总线限流。真实结算调用 `MoveSfx.play_status(host, move_name, event)`（`heal`、`mitigate`、`break`、`block`），未知招式/事件或空宿主保持静音。五条释放与六条结算共 11 个 44.1 kHz 单声道 PCM16 WAV，放在 `assets/audio/sfx/move_cc0/`，使用项目 SFX 总线和回收逻辑。

## 来源

- **Kenney · Sci-Fi Sounds**： [作者资产页](https://kenney.nl/assets/sci-fi-sounds)、[OpenGameArt 源包](https://opengameart.org/content/sci-fi-sounds)。沿用现有 `confusion_clash.wav` 中的 `forceField_002.ogg`，为治愈波、光墙和守住提供低电平力场底。
- **pyranostudios · Air whoosh**： [发布页](https://opengameart.org/content/air-whoosh)，沿用现有 `body_slam.wav` 涵盖的 `whoosh2_0.wav` 气流底，用于羽栖。该底另含下列石质素材。
- **qubodup · Impact**： [发布页](https://opengameart.org/content/impact)，沿用现有 `body_slam_impact.wav` 的 `qubodupImpactStone.flac` 和 `qubodupImpactMeat02.flac`，取瞬态支撑硬壳格挡和拆墙。
- **transitking · Water Waves**（由 qubodup 整理）： [发布页](https://opengameart.org/content/water-waves)，沿用 `scripts/tools/cc0_sources/transitking_wave01_mono.wav`，用于水流环。来源及原始校验值见 [水流音效文档](celestial_water_audio.md)。

以上第三方素材均由发布者标明 [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/)，本组其余声部由确定种子数学振荡与滤波程序生成，不读取原作音频；仅上述开放音源适用这些许可，不涵盖项目内其他资源。现有底层素材的哈希在重建时强校验；[项目既有声音出处清单](move_sfx_mapping.md)列明具体文件。

## 重建与验证

```sh
python scripts/tools/build_five_status_sfx.py
godot --headless --path . --import
godot --headless --path . --script res://tests/five_status_audio_test.gd -- --mix
```

在项目根目录运行，需 Python 3／NumPy／SciPy；无联网步骤。可用 `--out /tmp/five-status-rebuild` 在项目外复现比对。录音测试采样真实 Godot Master 总线，应可听到所有 11 个事件、无削波，短声部自动回收。
