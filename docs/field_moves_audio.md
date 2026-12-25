# 藤鞭、终极吸取、寄生种子、木槌、火焰旋涡、潮旋：实战音效

这 22 条音效只对各自的起手、真实命中、真实状态和对波事件发声，不依赖动画帧猜测结算。44.1 kHz 单声道 PCM16；出手与接触片段不会循环。四个弹体的对波有独立持续音床，不重放攻击声；两个近战突进没有对波声。

| 招式 | 起手与接触 | 附加反馈 |
|---|---|---|
| 藤鞭 | 藤条绷紧、扫风，接触一声利落的鞭梢甩响 | 没打中没有鞭击收尾 |
| 终极吸取 | 低音向内收束，命中时连续音阶向下收拢 | 回复 HP 才播上扬的回流音；污泥浆实际反噬用失谐下行音替代 |
| 寄生种子 | 种荚轻弹、种粒破风 | 真正附着才播着床与萌芽。每次真实回复使用与终极吸取同一回流音。仅扣不回和污泥浆损失分别用低沉吸取、反噬短音，无假回血 |
| 木槌 | 低木共鸣、挥动重风，命中有树干闷击及木质裂响 | 确认损失反伤 HP 才追加低沉回弹 |
| 火焰旋涡 | 低频环形火流由窄变宽，击中有火舌短爆 | 实际周期掉血才有收紧的火焰噼啪，不在每帧持续播爆音 |
| 潮旋 | 低音水流与成簇水泡绕转，命中为卷入水冠 | 实际周期掉血才有另制的较轻水涡和水泡音 |

## 来源、重建、测试

持续音效与主要音色由程序原创合成；其余 Foley 来自项目已有的四份经 SHA-256 验证的 CC0 母带（body_slam、body_slam_land、body_slam_impact、confusion_clash）。上游为 [pyranostudios / Air whoosh](https://opengameart.org/content/air-whoosh)、[qubodup / Impact](https://opengameart.org/content/impact)、[Kenney / Sci-Fi Sounds](https://kenney.nl/assets/sci-fi-sounds)。原资产明确标注 CC0，这批原创合成层与输出音效亦按 [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/) 提供。不采样官方宝可梦游戏录音或人物叫声，此声明不涵盖项目其他资产。采样源指纹在 `build_starter_signature_sfx.py`；新声音构成与采样切片见 `build_field_moves_sfx.py`。

```sh
python3 scripts/tools/build_field_moves_sfx.py --out /tmp/field-moves-rebuilt
diff -qr -x '*.import' assets/audio/sfx/move_cc0/field_moves /tmp/field-moves-rebuilt
godot --headless --script res://tests/field_moves_audio_test.gd -- --mix
```

运行时从既有 MoveSfx 路由调用，命中与详情分开；附属 tick/回流走普通 SFX 总线，不重压背景音乐。测试验证总线、音量、循环／回收、按名／按 ID 路由、共享回流音、不发出虚假状态音，不代替全场景的伤害规则测试。
