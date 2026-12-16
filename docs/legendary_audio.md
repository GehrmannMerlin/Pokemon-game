# 制裁光砾、根源波动、时光咆哮、亚空裂斩：战斗音效

本组为项目已有 **CC0 素材再混制＋原创合成**，不是官方游戏录音。运行时使用
`assets/audio/sfx/move_cc0/` 下 15 个 WAV（单声道 PCM16、44.1 kHz、峰值 0.82）。
不读取 Gen7、绿宝石或其他游戏录音，不更改用户的主音量与音效总线设置。

| 招式键 | 起手与释放 | 实际命中 |
|---|---|---|
| #449 制裁光砾 `judgment` | 低钟音托起多层非整数倍泛音，星群逐级抬高。落点锁定时换成约 23 帧的密集下坠声。 | 单次低音冲击，碎晶由密到疏散开。无横向对波声部。 |
| #618 根源波动 `origin_pulse` | 海浪倒放、渐升声呐和气泡；释放最初 56 ms 错开五组声头，叠在同一股水压声上。 | 水冠上冲、泡沫落回，不为每束另算伤害或叠播放。 |
| #459 时光咆哮 `roar_of_time` | 金属刻度逐渐加快，用双共振峰和次谐波合成咆哮；出手后在约 224 ms 处刻意抽走一拍。 | 断拍后短回声。仅该命中音把背景乐短暂压低 12 dB，沿用原有 180 ms 的音乐恢复令牌；不暂停音效、计时或操作。 |
| #460 亚空裂斩 `spacial_rend` | 两条音轨相向滑频；发射时高速扫频带出短促、细碎的撕裂。 | 合拢声后留下两声很短的晶体余韵，不模拟第二刀。 |

## 调用与生命周期

`MoveSfx.begin_cast` 从图鉴编号或中文名查找起手音，按实际前摇变速；
`release_legendary` 在发射或正式锁定落点时切换至 `_release`，只接收原施法令牌一次。
取消、失去目标、命中或落空均按已有单声部规则收音；`_impact` 只在实际扣本体 HP 时替代通用打击，
按原克制等级调节。根源波动、时光咆哮、亚空裂斩各有无发射瞬态的 `_clash` 正向循环，
同招对撞只保留一个循环，结算后淡出。音乐压低量以静止音量为基准，不累加；
普通音效保留原本的 −4.5 dB，重叠触发以最后一次战斗音效为准。

## 素材与复现

- [pyranostudios · Air whoosh](https://opengameart.org/content/air-whoosh)、
  [qubodup · Impact](https://opengameart.org/content/impact)、
  [Kenney · Sci-Fi Sounds](https://opengameart.org/content/sci-fi-sounds)：使用仓库现有的
  `body_slam`、`body_slam_land`、`body_slam_impact` 与 `confusion_clash` 作气流、低频、碰撞及力场底层。
  [前一批授权及原始文件清单](move_sfx_mapping.md)与 `build_fang_hammer_discharge_sfx.master` 的 SHA-256 校验可追溯到这四个本地混剪。
- [transitking · Water Waves](https://opengameart.org/content/water-waves)（qubodup 整理）：根源波动读取
  `scripts/tools/cc0_sources/transitking_wave01_mono.wav`。来源及解码见
  [前一批水流资料](celestial_water_audio.md)，`build_celestial_water_sfx.ocean` 验证输入 SHA-256。
- 以上发布页均标注 [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/)，许可范围仅指列明的开放音源。
  其他声部以固定随机种子和数学振荡器生成，无需下载。

在项目根目录以 Python 3、NumPy、SciPy 和 Godot 4 运行：

```sh
python scripts/tools/build_legendary_sfx.py
godot --headless --path . --import
godot --headless --path . --script res://tests/legendary_audio_test.gd -- --mix
godot --headless --path . --script res://tests/celestial_water_audio_test.gd -- --mix
```

生成器可用 `--out <目录>` 在项目外对照。保留三个 `_clash.wav.import` 文件的
`edit/loop_mode=2`，其余禁止循环。测试按四个真实出战槽检查合法施法、起手取消、闪避、
免疫、替身与三种对波，并在 `--mix` 时通过 Master 采样所有声部、检测削波、音乐恢复和播放器回收。
