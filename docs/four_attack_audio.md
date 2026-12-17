# 巨声、贝壳刃、神鸟猛击、疯狂伏特：实战音效

这组共 11 条单声道 44.1 kHz PCM16 WAV。采用项目内已经核对的 CC0 底层音源与可重建的合成声部，未使用原版游戏录音。

| 招式 | 释放及命中设计 | 事件边界 |
| --- | --- | --- |
| 巨声 #304 | 不稳定的低频声带脉冲，经喉腔共振后产生粗糙吼声；三道短回声相继衰减。命中是独立的低频气压冲击，不复用虫鸣。 | 只有实际放声和成功扣血时各响一次；回声不代表额外伤害。 |
| 贝壳刃 #534 | 短水掠声中混有快速上扬的水滴；接触才有亮而短的贝壳刃共鸣。 | 掠声随出招，未命中不播击中脆响。 |
| 神鸟猛击 #143 | 羽翼小群距、上升亮音、独立的俯冲压风；白亮冲击最后落到真实命中。 | 聚气与俯冲分离，可选音只在实际施加畏缩时播放。 |
| 疯狂伏特 #528 | 加速嗡鸣下不等间隔的近距离静电裂响；接触后低频和电弧齐收。 | 仅实际损失反伤 HP 才有反冲提示，未命中与反伤免疫都不播。 |

`FourAttackSfx.play(host, move_id, phase)` 播放实际确认的 `release`、`charge`、`flinch` 与 `recoil`。`MoveSfx.rush_impact` 在既有的真实伤害和单帧限流分支选择 `hit`，不叠播通用伤害声。四招不重复播放旧的默认起手音。畏缩和反冲的短提示不压背景乐。

## 来源与重建

- Kenney [Sci-Fi Sounds](https://kenney.nl/assets/sci-fi-sounds) 的力场及低频爆炸层，包含在已审核的 `confusion_clash`、`body_slam_land` 中。
- pyranostudios [Air whoosh](https://opengameart.org/content/air-whoosh) 的空气波，包含在 `body_slam` 中。
- qubodup [Impact](https://opengameart.org/content/impact) 的石质和触击层，包含于 `body_slam*`。

以上源层为发布者标明的 [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/) 素材。离线脚本按项目已审计记录校验底层文件 SHA256，余下声部使用确定种子的滤波和振荡合成；不需要下载其他素材。

```sh
python scripts/tools/build_four_attack_sfx.py --out /tmp/four-attack-audio-rebuilt
godot --headless --path . --import
godot --headless --path . --script res://tests/four_attack_audio_test.gd -- --mix
```
