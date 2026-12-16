# 日光束、极光束、喷水、浊流、月亮之力：实时战斗音效

这组是用开放素材重新混制的招式音效，不是官方游戏原声。21 个单声道 PCM16、44.1 kHz WAV 位于 `assets/audio/sfx/move_cc0/`，峰值为 0.82。每招分为起手（招式键）、真正发射（`_release`）、实际扣血（`_impact`）与对波持续音（`_clash`）。日光束另有第一次聚能专用的 `solar_beam_charge.wav`。

| 招式键 | 起手与释放 | 命中 |
|---|---|---|
| #76 日光束 `solar_beam` | 非晴天第一按是 466 ms 的六级上行音，间距逐渐缩短；进入正常冷却后保持静音。第二按或晴天第一按只做 193 ms 的短聚焦，出束时才有低频脉冲和持续灼鸣。 | 低频重击、爆裂亮边与一声短泛音。 |
| #62 极光束 `aurora_beam` | 玻璃轻响后，四个错相声部连续滑动。 | 四个快速下行的晶体余音，不代表四段伤害。 |
| #323 喷水 `water_spout` | 回吸、增压，出手后叠加真实浪声、低频水压及高频泡沫。发射音量使用发射瞬间的 HP 比例，从濒危时约 −14 dB 到满血 −8 dB；飞行期间回复或受伤不会重新采样。 | 短促水柱炸开、气泡余响。 |
| #330 浊流 `muddy_water` | 沿用冲浪的起浪及推进节奏，不复用旧游戏录音。真浪声降速、衰减高频，叠加低沉的翻滚和泥泡。横穿场地的最长声段 1.20 秒。 | 湿重扑落与短促的低频翻涌。 |
| #585 月亮之力 `moonblast` | 满月升起时先有双音，月光喷涌后以略有音差的和声叠加气流，整段连续，不重复打出起音。 | 一次轻撞，双层月环缓缓消散，较通常的命中声再低 3 dB。 |

`MoveSfx.begin_cast()` 按实际前摇调整起手音速，`release_five()` 在战斗正式生成弹体或水浪时接管同一声部。只有当前施法拥有发射权；首次聚能、取消、重复回调都不产生发射音。出手音只播一遍，碰撞、失效或取消后收音。替身、闪避、免疫、不命中没有本体命中音；命中音在实际掉 HP 时替代通用打击音，沿用战斗限流与克制音量。对波只循环裁除起音、首尾交叉淡化的 `_clash` 持续段，同招对撞只保留一条。退出对波时淡出，胜负／平局结算由既有战斗系统负责。

## 开放素材与来源

- 两种水流共用 [transitking · Water Waves](https://opengameart.org/content/water-waves)（qubodup 整理发布，[CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/)）。[原始 FLAC 第一段](https://opengameart.org/sites/default/files/wave_01_cc0-11505__transitking__wavesound.flac)，SHA-256：`0bd84b2061a82c234470bd4e16efc6ab24851928d3f93e1757bfea048b2d7a33`。以 FFmpeg 解码为 44.1 kHz 单声道 PCM16，再由 Python `wave` 写入标准 WAV，保留原始 1.75 秒时轴。离线重建输入 `scripts/tools/cc0_sources/transitking_wave01_mono.wav` 不参与 Godot 资源导入。
- 其余采样使用[项目已收录的 CC0 混剪](move_sfx_mapping.md)：`confusion_clash` 提供 [Kenney · Sci-Fi Sounds](https://opengameart.org/content/sci-fi-sounds) 的力场；`body_slam` 与 `body_slam_land` 提供 [pyranostudios · Air whoosh](https://opengameart.org/content/air-whoosh)、[qubodup · Impact](https://opengameart.org/content/impact) 与 Kenney 的低频声层；`body_slam_impact` 提供 qubodup 的接触瞬态。沿用上一组的 SHA-256 校验函数。
- 其他声部由脚本以固定种子合成。混制不读取历代游戏音效归档、Gen7 或绿宝石录音。上述许可仅针对列明的开放来源，不代表其他游戏资源适用同一许可。

## 离线重建与验证

在项目目录执行，使用 Python 3、NumPy、SciPy 和 Godot 4。重建不需要联网或 FFmpeg。

```sh
python scripts/tools/build_celestial_water_sfx.py
godot --headless --path . --import
godot --headless --path . --script res://tests/celestial_water_audio_test.gd -- --mix
```

生成器接受 `--out <目录>` 在项目外试建。保留五个 `_clash.wav.import` 中的 `edit/loop_mode=2`（正向循环），其他 16 条禁用循环。测试检查 31 个真实战斗场景的播放器、发射帧、伤害帧及对波结束；可选的 `--mix` 通过 Godot Master 总线采集全部 21 个阶段，检测静音、削波、循环中断和未回收声部。已有战斗音效回归见 `move_sfx_test.gd`、`move_voice_test.gd`、`four_move_audio_test.gd` 与 `fang_hammer_discharge_audio_test.gd`。
