# 尖石攻击等五招：新制招式音效

全部 13 条为无取样的原创程序合成。声音作者贡献按 **CC0 1.0** 公开，见 [CC0 授权](https://creativecommons.org/publicdomain/zero/1.0/)。无商用音色包或原作录音作为声音输入。

| 招式 | 原创音色 | 触发条件 |
|---|---|---|
| 尖石攻击 | 低频碎石滚响、岩刃出现后的低沉爆裂 | 裂纹起势／确认造成伤害 |
| 三重攻击 | 热噪、晶音、短电载波同起，三音色共同收束 | 实际发射／确认造成伤害 |
| 电磁炮 | 电核爬升、单发放电、命中电冠、短余电 | 起势／真实炮弹发射／确认造成伤害／实际麻痹 |
| 逆鳞 | 带低音吼声的鳞片冲刺与重击、结束时扭晃音 | 每轮突击／确认造成伤害／实际混乱 |
| 岩石爆击 | 每发一声短促石块抛射与一声硬石撞击 | 每颗真发射／每颗真伤害 |

合成源：`scripts/tools/build_five_onslaught_sfx.py`，用 NumPy、SciPy 和标准库生成单声道 44.1 kHz PCM16 WAV。每招独立固定种子；运行 `python scripts/tools/build_five_onslaught_sfx.py --out /tmp/onslaught-rebuild` 可逐文件比对。岩石爆击不逐发压背景音乐，短音尾允许保持各发可数。空挥、守住、免疫、替身或无异常时不播放对应真命中或状态音。

路由：`scripts/audio/five_onslaught_sfx.gd`。验证：`godot --headless --path . -s tests/five_onslaught_audio_test.gd -- --mix`。
