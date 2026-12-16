# 招式专属音效（move_emerald）

## 实时战斗出手声与命中声

开放素材混制与验证：[制裁光砾等四招](legendary_audio.md) · [日光束等五招](celestial_water_audio.md) · [冰冻牙等四招](fang_hammer_discharge_audio.md)。

当前入口是 `MoveSfx`，优先按招式编号查询 CC0 专用声部、Gen7、绿宝石，中文名用于兜底。下文绿宝石表记录的是备用来源。原音在 `音效资源归档/第一至第七世代招式音效/`，Gen7 WAV 由 `scripts/tools/build_gen7_sfx.py` 生成。

- 泰山压顶（#34）：离地首帧起风；实际落地才播地鸣（−14 dB），即使闪避或免疫也能听出落点。实际扣 HP 时另有一次短促重击，替代通用命中声。落地前中断则没有地鸣，也没有重击。
- 念力（#93）：实际发出光波时开始扫频；扣 HP 才播一次扭曲短音，和“混乱”附加效果无关。对波改用不含发射瞬态的持续音；闪避、替身、免疫、丢失目标均不播扭曲音。两招的命中音均按克制等级使用 −11 / −13 / −15 dB。
- 嬉闹：突进首帧播放原释放音，在 0.39 秒前收音，避免追踪时提前听到连打。实际扣 HP 时用原录音中的 128 毫秒轻击替代一次通用命中音。
- 破坏光线用 `Hyper Beam part 1.mp3` 的 0.716–0.966 秒片段随实际前摇变速。真实发射时切到 `Hyper Beam.mp3` 的 3.178–3.978 秒段，接触或失去目标时收音。只有进入对波才正向循环 3.52–4.16 秒的持续段；需保留 `hyper_beam_clash.wav.import` 的循环配置。

验证：`godot --headless --path . --script res://tests/four_move_audio_test.gd`。测试根据实际战斗新增的播放器核对出手帧、命中帧、闪避、取消和对波。

### 泰山压顶、念力：开放音源与重建

下列作者发布页均标注 [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/)，Kenney 包内的 `License.txt` 也标明 CC0。六个混剪 WAV 存放于 `assets/audio/sfx/move_cc0/`，制作脚本未读入游戏录音。许可范围限于此处的开放素材与混剪，不涵盖游戏其他美术、录音或第三方作品。旧录音归档仍保留，#34 和 #93 不再从 Gen7 表加载。

| 作者／发布页 | 原始下载与包内文件 | 用途与处理 |
|---|---|---|
| [pyranostudios · Air whoosh](https://opengameart.org/content/air-whoosh) | [whoosh2_0.wav](https://opengameart.org/sites/default/files/whoosh2_0.wav) | 将同一阵风剪成两段，分别加速／减速，对应起跳和俯冲；低电平叠入落尘。 |
| [Iwan ‘qubodup’ Gabovitch · Impact](https://opengameart.org/content/impact) | [qubodupImpact.7z](https://opengameart.org/sites/default/files/qubodupImpact.7z) 内 `qubodupImpact/qubodupImpactStone.flac`、`qubodupImpact/qubodupImpactMeat02.flac` | 石质瞬态加速做蹬地、降调做落地；第二条削去尾音，混入短促的碰撞瞬态，只有实际命中才响。 |
| [Kenney · Sci-Fi Sounds 1.0](https://opengameart.org/content/sci-fi-sounds) | [sci-fi_sounds.zip](https://opengameart.org/sites/default/files/sci-fi_sounds.zip) 的 `Audio/` 下：`lowFrequency_explosion_001.ogg`、`forceField_002.ogg`、`laserLarge_001.ogg` | 第一条截取低频并变速形成地鸣；后两条经扫频、叠音和短促颤音形成光波与命中扭曲；持续音只用力场，首尾交叉淡化。 |

将以上六个源文件按原文件名平铺在同一个目录，在项目根目录执行：
```sh
python scripts/tools/build_cc0_move_sfx.py <源文件目录>
godot --headless --path . --import
godot --headless --path . --script res://tests/move_sfx_test.gd
godot --headless --path . --script res://tests/four_move_audio_test.gd
```
脚本依赖 Python 3、NumPy、SciPy 与 FFmpeg。先核验逐文件 SHA-256，再重采样、滤波、变速、混合、淡入淡出和峰值归一，输出 44.1 kHz、16 位单声道 PCM，峰值为 0.82。保留 `confusion_clash.wav.import` 的正向循环设置；其他五条禁止循环。普通短音的降速及补偿不适用于这些已调好节拍与电平的音效。对波结束的共用结算音不属于上述六条招式专用声部。

## 绿宝石备用表

数据来自本地音效包
`Game Boy Advance - Pokemon Emerald - Miscellaneous - Sound Effects`（262 个 `emerald_XXXX.wav`），
映射关系由 `scripts/tools/build_move_sfx_table.py` 从绿宝石源码推导，**不是手抄**。

## 1. 编号规则

音效包的文件名是 ROM 内部的 SE 编号，和源码一一对应：

```
文件 emerald_0092.wav  ← 十六进制 0x92 = 146 ← songs.h: #define SE_M_FLAMETHROWER 146
```

也就是说：**文件名的十六进制数字 == `third_party/pokeemerald_source/include/constants/songs.h`
里对应 `SE_*` 的十进制值**。这也是需求里给的例子能对上的原因：

| 招式 | 常量 | 十进制 | 文件 |
| --- | --- | --- | --- |
| 喷射火焰 | `SE_M_FLAMETHROWER` | 146 | `emerald_0092.wav` |
| 火花 | `SE_M_EMBER` | 151 | `emerald_0097.wav` |
| 水炮 | `SE_M_HYDRO_PUMP` | 164 | `emerald_00A4.wav` |
| 十万伏特 | `SE_M_THUNDERBOLT` / `SE_M_THUNDERBOLT2` | 118 / 119 | `emerald_0076.wav` / `emerald_0077.wav` |
| 暴风雪 | `SE_M_BLIZZARD` | 153 | `emerald_0099.wav` |
| 日光束 | `SE_M_SOLAR_BEAM` | 201 | `emerald_00C9.wav` |
| 龙之怒 | `SE_M_DRAGON_RAGE` | 171 | `emerald_00AB.wav` |
| 幻象光线 | `SE_M_PSYBEAM` | 189 | `emerald_00BD.wav` |
| 大爆炸 | `SE_M_EXPLOSION` | 178 | `emerald_00B2.wav` |
| 百万吨重踢 | `SE_M_MEGA_KICK` | 140 | `emerald_008C.wav` |
| 翅膀攻击 | `SE_M_WING_ATTACK` | 157 | `emerald_009D.wav` |

音效包本身是 44.1 kHz 立体声（不是 GBA 的 13.4 kHz 单声道），可以直接播。

## 2. 招式 → 音效的推导顺序

只处理**试玩版现有的招式**（丰缘 `hoenn_sv.gd` 58 招 + 关都 `kanto.gd` 97 招 +
城都 `johto.gd` 4 招，去重后 158 招），不新增任何招式。

| 优先级 | 规则 | 来源标记 | 招数 |
| --- | --- | --- | --- |
| 1 | `SE_M_<MOVE_NAME>` 在 `songs.h` 里存在 → 直接用 | `name` | 35 |
| 2 | 否则取 `data/battle_anim_scripts.s` 里 `Move_<MOVE_NAME>:` 的首个一次性音效 | `anim` | 65 |
| 3 | 绿宝石没有这一招（第四世代以后）→ 按动作语义借一条，写在脚本 `ALIASES` 里 | `alias` | 27 |
| 4 | 仍没有 → 按属性取代表音（`TYPE_FALLBACK`），保证「出招有声」 | `type-fallback` | 32 |

同名优先是有意为之：招式名本身就是音效名时对应关系最直白，也最符合上面的编号直觉。
有 8 招原作动画其实借了别的音效（火花用 `SE_M_FLAME_WHEEL`、火焰拳也用
`SE_M_FLAME_WHEEL`、泡沫光线用 `SE_M_BUBBLE`……），这里仍取同名音效，
差异写在映射 JSON 的 `note` 里。

第 2 步的实现细节：只看一次性音效（`panse / panse_adjustnone / playse /
playsewithpan / playsound / createsoundtask`），`loopsewithpan` 是动画期间的循环音，
一次性播放会截断，所以排在最后兜底；段落里没有音效时顺着 `call` 和
`choosetwoturnanim` 的两条分支再找一层（`Move_FURY_ATTACK` 这类）。

## 3. 编号到文件的落地

- 只把用到的音效拷进 `assets/audio/sfx/move_emerald/`：**76 个文件 / 13 MB**，
  仍沿用 `emerald_XXXX.wav` 原名，方便反查。原始音效包保持不动。
- 映射表：`scripts/audio/move_sfx_table.gd`（生成物，勿手改）
  - `BY_MOVE_ID`：图鉴招式编号（`official_move_id`）→ 音效，运行时优先查；
  - `BY_NAME`：中文招式名 → 音效，给没有图鉴编号的自定义招式（黄金水手里剑等）兜底。
- 对照清单：`assets/audio/sfx/move_emerald/move_sfx_map.json`，每招一行，
  记 `move_key / name / type / official_move_id / se / se_id / wav / source / note`。

## 4. 运行时接口

`scripts/audio/move_sfx.gd`（`class_name MoveSfx`）

| 成员 | 作用 |
| --- | --- |
| `MoveSfx.stream_for(move)` | 先查图鉴编号、再查中文名；查不到返回 `null` |
| `MoveSfx.play(host, move, db)` | 出手时播一次，默认 −8 dB，同一条 40 ms 内不重复；播放器走 SFX 总线并触发 BGM 闪避 |
| `RELEASE_VOLUME_DB` | 出手音音量（−8 dB）。原作 WAV 峰值只有 0.12–0.38，已在生成脚本里归一到 0.82，故这一档必须抬高才听得见 |

触发点在 `scenes/playtest/battle.gd`。按键本身无提示音；普通招式由前摇启声，突进、起跳和光波按实际动作切入，见上方时序说明。实际扣 HP 后只走一次命中声入口：专用接触音或通用克制音（`se_hit_super / normal / weak`），不叠加两者。

## 5. 缺失与未映射的处理

- **音效包缺文件**：269 个 SE 里有 8 个不在包里（`SE_A/I/U/E/O/N` 六个音游音、
  `SE_RG_POKE_JUMP_SUCCESS/FAILURE` 两个 FRLG 跳跃音），都不是招式音；
  万一某招映射到缺失文件，生成脚本会打印「缺少 WAV」并跳过，不进映射表。
- **招式查不到音效**：`MoveSfx.play()` 返回 `null`，战斗照常进行；
  只在调试构建里 `push_warning` 一次（按招式名去重），正式版静默。
- 当前覆盖率：158 招 / 0 未映射。

## 6. 复现与验证

```bash
# 重新推导映射（源码变了就重跑）
python scripts/tools/build_move_sfx_table.py

# 只核对，不写文件
python scripts/tools/build_move_sfx_table.py --check

# Godot 导入新拷进来的 wav
godot --headless --path . --import

# 自检：覆盖率、示例对照、名字兜底、未映射静默、实际播放
godot --headless --path . --script res://tests/move_sfx_test.gd
```

`tests/move_sfx_test.gd` 断言：

1. 三张招式表的每一招都能查到音效，且时长 > 0；
2. 喷射火焰 → `emerald_0092.wav`、水炮 → `emerald_00A4.wav`、
   大字爆炎 → `emerald_0090.wav`、冰冻光束 → `emerald_00B7.wav`；
3. 图鉴编号优先于中文名（把中文名改乱也命中同一条）；
4. 不存在的招式返回 `null` 不报错；
5. `MoveSfx.play()` 真的会在宿主节点下挂一个 `AudioStreamPlayer`。

## 7. 需要人工听的试玩场景

自动化只能证明「每条音都接上了」，听感要下面几场跑一遍（试玩版自由对战即可）：

| 场景 | 观察点 |
| --- | --- |
| 喷射火焰 / 水炮 / 十万伏特 单发 | 出手音是否与命中克制音分得开，不糊在一起 |
| 大字爆炎 / 喷火连喷 | 火焰类音效连续触发是否刺耳；偏吵就把 `RELEASE_VOLUME_DB` 降 1–2 dB，或把 `MAX_STACK_PER_STREAM` 收到 1 |
| 飞水手里剑（多段） | 同帧多段只应响一次（`MoveSfx.RETRIGGER_MS` 节流） |
| 水炮 / 冲浪 / 魔法闪耀 | 与项目原有特效音（`hydro-pump-fire`、`surf-crash`、`gleam`）会不会叠得太满 |
| 草属性（藤鞭 / 魔法叶 / 飞叶风暴） | 藤鞭借的是 `SE_M_JUMP_KICK`，确认听感能接受 |
| 变化招式（大晴天 / 求雨 / 雪景 / 铁壁 / 磨爪） | 状态类招式出手是否有音、不会误触发攻击音 |
| 敌方 AI 出招 | 对手招式同样走 `_release`，确认音量不比玩家突兀 |
| 蜻蜓回旋 / 空中形态招式 | 出手音在滞空时是否仍正常播放 |
