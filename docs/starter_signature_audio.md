# 御三家六种专属招式的音效

对应缝影、DD金勾臂、泡影的咏叹调、鼓击、火焰球、狙击。资源在 `assets/audio/sfx/move_cc0/starter_signature/`。没有采样宝可梦原作录音、角色叫声、现成歌曲或人声表演。歌声由振荡器模拟元音和颤音，不含歌词。

| 招式 | 起手 | 确认造成伤害 | 弹体实际对波 |
|---|---|---|---|
| 缝影 | 拨弦、短风、幽灵降调 | 钝击与三道收紧的弦响 | 弦音与低声气流 |
| DD金勾臂 | 四道逐渐加密的旋风 | 贴身摔击的鼓膜低频与断音 | 无（近战突进） |
| 泡影的咏叹调 | 无词元音上滑、五度泛音、气泡 | 大水泡破裂后小泡散开、双层余音 | 持续水声和元音泛音 |
| 鼓击 | 三声鼓膜与木槌、向前的泥土摩擦 | 根茎破土的低音、木头碎响 | 地表震动与低频摩擦 |
| 火焰球 | 鞋底踢石、短促点燃、飞行火舌 | 低频火球爆裂和四散火星 | 持续气燃翻滚 |
| 狙击 | 极短蓄压与锐利的水束脉冲 | 水束破开、水滴回落 | 高压水雾 |

`MoveSfx.begin_cast()` 对应起手，`rush_impact()` 对应实战 HP 损失；为对波单独创作五个可循环声床，绝不循环“开枪”或“击中”声。不会用解除灼伤、降速或禁换人的提示伪造必然成功。近战身位、投射物数量、伤害回执、成功概率由战斗逻辑权威处理。本组音效走现有 SFX 总线及音乐短暂压低，不新建常驻播放器。

## 来源和使用许可

12 个出手／接触 WAV 均使用原创程序合成，叠加经 SHA-256 校验的现有项目 CC0 母带切片（`body_slam`、`body_slam_land`、`body_slam_impact`、`confusion_clash`）；5 个对波声床使用独立的确定性合成。母带的精确输入、二进制哈希和重建流程见 [原始项目映射](move_sfx_mapping.md) 及 `scripts/tools/build_cc0_move_sfx.py`。原始样本：pyranostudios 的 [Air whoosh](https://opengameart.org/content/air-whoosh)、Iwan “qubodup” Gabovitch 的 [Impact](https://opengameart.org/content/impact)、Kenney 的 [Sci-Fi Sounds](https://kenney.nl/assets/sci-fi-sounds)，三位作者的发布页均标注 CC0。此目录附加的原创合成层及这 17 个混合音效 WAV 也按 [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/) 提供。此声明不覆盖游戏其他内容或品牌。

## 复现与核对

在仓库根目录执行（生成器仅需 Python 3 标准库；没有下载或模型依赖）：

```sh
python3 scripts/tools/build_starter_signature_sfx.py --out /tmp/starter-signature-rebuild
diff -qr -x '*.import' assets/audio/sfx/move_cc0/starter_signature /tmp/starter-signature-rebuild
godot --headless --path . --script res://tests/starter_signature_audio_test.gd -- --mix
```

WAV 为单声道 44.1 kHz / PCM16，源峰值目标 −5.5 dBFS；对波文件包含标准 RIFF `smpl` 的整段前向循环。测试走共用出手、命中、对波音频入口验证音轨、原速、声部回收、同招对波去重并采集 Master 峰值。这不是伤害和异常状态的战斗回归测试。
