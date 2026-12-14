# pokeemerald 音效：资源获取、类别归档与试玩版接入

本文记录四件事：绿宝石音效从哪里来、每个文件归档到哪个类别、原作里的触发时机，以及它们在试玩版的接入状态。

## 1. 资源来源

### 1.1 原始需求与实际情况

需求给的下载页是 The Sounds Resource 的《Pokémon Emerald》Sound Effects 资产（asset 397734，262 个 `emerald_XXXX.wav`，5.84 MB）。该站全站套了 Cloudflare 的 JS 挑战：

| 尝试 | 结果 |
| --- | --- |
| `curl` 直接请求资产页 / `download/397734/` / 各镜像域名 | `403 Forbidden`（`Cf-Mitigated: challenge`） |
| `r.jina.ai`、`archive.org`、`statical.io`、`git clone` | 连不通或超时 |
| 页面正文抓取（能读到 262 个文件名清单） | 只拿得到清单，下载按钮是 JS 触发，拿不到二进制 |

因此没有走「下载那个 zip」的路径。替代来源是**同一套数据的上游**——`pret/pokeemerald`：

- 那个 zip 就是把 ROM 里 269 个 SE 逐个导出成 wav 的产物，文件名 `emerald_00A0` 这类是 ROM 内部的音效 id，没有语义；
- 上游仓库保留的是 `sound/songs/midi/se_*.mid`（音效的原始数据）+ voicegroup + 采样，文件名直接是 `se_ball_throw` 这种语义名；
- 本项目已有的 40 个音效就是按这条路渲染的，继续沿用同一链路，音质与命名都更可控（44.1 kHz / 16 bit / 立体声，不是 GBA 的 13.4 kHz 单声道回放）。

上游 `raw.githubusercontent.com` 与 `raw` 的 git 协议同样不可用，实际走的是 `gh-proxy.com` / `ghproxy.net` 两个 GitHub 反代，由 `scripts/tools/fetch_pokeemerald_sfx_sources.py` 负责补齐（含失败重试，可重复执行）。

### 1.2 上游文件结构

| 路径 | 内容 |
| --- | --- |
| `sound/songs/midi/se_*.mid` | 269 个音效的标准 MIDI，本项目取用 76 个 |
| `sound/songs/midi/midi.cfg` | 每个音效的编译参数：`-G` 音色组、`-V` 音量、`-R` 混响、`-P` 优先级 |
| `sound/voicegroups/{rs_sfx_1,rs_sfx_2,frlg_sfx}.inc` | 三个音效专用音色组（本项目 76 个音效只用到 `rs_sfx_1` / `rs_sfx_2`） |
| `sound/direct_sound_data.inc` | `DirectSoundWaveData_xxx` 标签 → 采样文件，标签行以 `::` 结尾 |
| `sound/direct_sound_samples/*.wav` | DirectSound 采样源（8 bit 单声道，带 `smpl` / `agbp` / `agbl` chunk） |
| `src/m4a.c`、`src/m4a_tables.c` | GBA m4a 引擎：节拍、PSG 包络状态机、重采样与混音 |
| `tools/mid2agb/tables.cpp` | 力度查找表 |

## 2. 目录结构与类别归档

`assets/audio/sfx/` 下按 7 个类别分目录，76 个文件。文件用 ASCII 名，语义见下表。

| 类别 | 目录 | 数量 | 说明 |
| --- | --- | --- | --- |
| 精灵球 | `ball/` | 11 | 扔球、开球、收回、摇晃/捕捉、弹跳 1–4、托盘 |
| 战斗 | `battle/` | 9 | 命中普通/拔群/不佳、倒下、低血量、经验、逃跑、撞击 |
| 技能 | `move/` | 23 | 火 6、水 5、电 4、冰 3、爆炸 2、斩击 3 |
| 地图 | `field/` | 9 | 开门、撞墙、跳跃、传送、机关、开锁、坠落 |
| 道具 | `item/` | 4 | 使用道具、恢复、治愈铃声、道具探测器 |
| 界面 | `ui/` | 13 | 选择、确认、取消、返回、点击、窗口、存档、成功/失败、图鉴 |
| 特殊 | `special/` | 7 | 闪光、孵化、宝珠、中毒/剧毒/混乱/睡眠 |

映射清单写在 `scripts/tools/archive_emerald_sfx.py` 的 `MANIFEST` 里，是重命名与归档的唯一来源；`scripts/audio/sfx.gd` 的 preload 路径必须与之一致。

### 2.1 精灵球（`ball/`）

| 归档文件 | 原作宏 | 原作场景与触发时机 | 试玩版 |
| --- | --- | --- | --- |
| `se_ball_throw` | `SE_BALL_THROW` | 训练家出手动画第 1 帧，球脱手 | 已接入 |
| `se_ball_open` | `SE_BALL_OPEN` | 球打开，放出粒子与精灵；收球也用它 | 已接入 |
| `se_ball_recall` | `SE_BALL_TRADE` | 交换 / 传送时球被吸入（日文原名 `SE_SUIKOMU`） | 备用 |
| `se_ball_shake` | `SE_BALL` | 球落地后摇晃、球关闭、交给护士 | 已接入 |
| `se_ball_bounce_1..4` | `SE_BALL_BOUNCE_1..4` | 球落地第 1~4 次弹跳 | 备用 |
| `se_ball_tray_enter` | `SE_BALL_TRAY_ENTER` | 战斗界面精灵球托盘滑入 | 备用 |
| `se_ball_tray_ball` | `SE_BALL_TRAY_BALL` | 托盘里的球落位 | 备用 |
| `se_ball_tray_exit` | `SE_BALL_TRAY_EXIT` | 托盘滑出 | 备用 |

原作**没有**独立的「捕捉成功」音效：捕捉过程是扔球 → 弹跳 → 摇晃锁定，成功提示走的是 BGM `MUS_CAUGHT`。所以「捕捉」这一类由 `se_ball_shake` 承担，代码里 `Sfx.BALL_CATCH` 与 `Sfx.BALL_SHAKE` 指向同一个文件。同理，原作也没有「换精灵」音效，战斗换人复用同一套球动画。

### 2.2 战斗（`battle/`）

| 归档文件 | 原作宏 | 原作场景与触发时机 | 试玩版 |
| --- | --- | --- | --- |
| `se_hit_normal` | `SE_EFFECTIVE` | 效果一般时的判定音（日文原名 `SE_KOUKA_M`） | 已接入 |
| `se_hit_super` | `SE_SUPER_EFFECTIVE` | 效果拔群（`SE_KOUKA_H`） | 已接入 |
| `se_hit_weak` | `SE_NOT_EFFECTIVE` | 效果不佳（`SE_KOUKA_L`） | 已接入 |
| `se_faint` | `SE_FAINT` | 精灵失去战斗能力，倒下动画启动前 | 已接入 |
| `se_low_health` | `SE_LOW_HEALTH` | 我方 HP 低于阈值的循环警报 | 备用 |
| `se_exp` | `SE_EXP` | 经验条增长 | 备用 |
| `se_exp_max` | `SE_EXP_MAX` | 经验条满 | 备用 |
| `se_flee` | `SE_FLEE` | 逃跑成功提示 | 备用 |
| `se_bang` | `SE_BANG` | 撞击 / 谜题机关 | 备用 |

### 2.3 技能（`move/`）

| 归档文件 | 原作宏 | 用途 | 试玩版 |
| --- | --- | --- | --- |
| `se_move_fire` | `SE_M_FLAMETHROWER` | 火焰主力音（喷射火焰） | 已归档，起手不接入 |
| `se_move_fire_light` | `SE_M_EMBER` | 小型火苗 | 备用 |
| `se_move_fire_punch` | `SE_M_FIRE_PUNCH` | 火焰拳 | 备用 |
| `se_move_fire_wheel` | `SE_M_FLAME_WHEEL` | 火焰轮 | 备用 |
| `se_move_fire_wave` | `SE_M_HEAT_WAVE` | 热风 | 备用 |
| `se_move_fire_sacred` | `SE_M_SACRED_FIRE` | 神圣之火 | 备用 |
| `se_move_water` | `SE_M_SURF` | 水流主力音（冲浪） | 已归档，起手不接入 |
| `se_move_water_cannon` | `SE_M_HYDRO_PUMP` | 水炮 | 备用（试玩版水炮有专属充能音） |
| `se_move_water_beam` | `SE_M_BUBBLE_BEAM` | 泡沫光线 | 备用 |
| `se_move_water_bubble` | `SE_M_BUBBLE` | 泡沫 | 备用 |
| `se_move_water_wave` | `SE_M_WATERFALL` | 攀瀑 | 备用 |
| `se_move_electric` | `SE_M_THUNDERBOLT` | 十万伏特 | 已归档，起手不接入 |
| `se_move_electric_wave` | `SE_M_THUNDER_WAVE` | 电磁波 | 备用 |
| `se_move_electric_storm` | `SE_THUNDER` | 天气雷声（地图雷雨） | 备用 |
| `se_move_electric_charge` | `SE_M_CHARGE` | 充电 | 备用 |
| `se_move_ice` | `SE_M_BLIZZARD` | 暴风雪 | 备用 |
| `se_move_ice_wind` | `SE_M_ICY_WIND` | 冰冻之风 | 已归档，起手不接入 |
| `se_move_ice_hail` | `SE_M_HAIL` | 冰雹 | 备用 |
| `se_move_explosion` | `SE_M_EXPLOSION` | 大爆炸 | 备用（试玩版无自爆类招式） |
| `se_move_self_destruct` | `SE_M_SELF_DESTRUCT` | 自爆 | 备用 |
| `se_move_slash` | `SE_M_CUT` | 居合斩 / 十字剪 | 已归档，起手不接入 |
| `se_move_scratch` | `SE_M_SCRATCH` | 抓 | 已归档，起手不接入 |
| `se_move_razor` | `SE_M_RAZOR_WIND` | 镰鼬 / 空气利刃 | 已归档，起手不接入 |

### 2.4 地图（`field/`）

| 归档文件 | 原作宏 | 原作场景与触发时机 | 试玩版 |
| --- | --- | --- | --- |
| `se_door` | `SE_DOOR` | 进门 / 出门 | 已接入 |
| `se_wall_hit` | `SE_WALL_HIT` | 撞墙、撞到不可通行的格子 | 已接入 |
| `se_jump` | `SE_LEDGE` | 跳下台阶（`SE_DANSA`） | 已接入 |
| `se_warp_in` | `SE_WARP_IN` | 传送落地 | 已接入 |
| `se_warp_out` | `SE_WARP_OUT` | 传送离开（与 `se_door` 区分时用） | 备用 |
| `se_teleport` | `SE_M_TELEPORT` | 瞬间移动 | 备用 |
| `se_switch` | `SE_SWITCH` | 道馆机关（日文原名 `SE_MU_PACHI`，**不是**战斗换精灵） | 备用 |
| `se_unlock` | `SE_UNLOCK` | 开锁 / 解谜 | 备用 |
| `se_fall` | `SE_FALL` | 坠落 | 备用 |

### 2.5 道具（`item/`）

| 归档文件 | 原作宏 | 原作场景与触发时机 | 试玩版 |
| --- | --- | --- | --- |
| `se_item_use` | `SE_USE_ITEM` | 使用道具（日文原名 `SE_KAIFUKU`） | 已接入（地上捡道具借用） |
| `se_item_heal` | `SE_M_MILK_DRINK` | 喝牛奶 / 恢复类招式 | 备用 |
| `se_item_heal_bell` | `SE_M_HEAL_BELL` | 治愈铃声 | 备用 |
| `se_itemfinder` | `SE_ITEMFINDER` | 道具探测器 | 备用 |

### 2.6 界面（`ui/`）

| 归档文件 | 原作宏 | 原作场景与触发时机 | 试玩版 |
| --- | --- | --- | --- |
| `se_select` | `SE_SELECT` | 菜单光标移动（全游戏 67 个文件在用） | 已接入 |
| `se_confirm` | `SE_PIN` | 通用「好 / 确定」（日文原名 `SE_PIN`） | 已接入 |
| `se_cancel` | `SE_BOO` | 通用「取消 / 无效」（日文原名 `SE_BOO`） | 已接入 |
| `se_exit` | `SE_EXIT` | 退出当前界面、上下楼梯（`SE_KAIDAN`） | 已接入 |
| `se_click` | `SE_CLICK` | 各种「咔哒」点击 | 备用 |
| `se_win_open` | `SE_WIN_OPEN` | 窗口 / 菜单框弹出 | 已接入 |
| `se_save` | `SE_SAVE` | 存档 | 已接入 |
| `se_success` | `SE_SUCCESS` | 判定成功 | 已接入（读档成功） |
| `se_failure` | `SE_FAILURE` | 判定失败 | 已接入（存档 / 读档失败） |
| `se_dex_scroll` | `SE_DEX_SCROLL` | 图鉴列表逐条滚动 | 已接入 |
| `se_dex_page` | `SE_DEX_PAGE` | 图鉴整页翻动 / 切栏目 | 已接入 |
| `se_dex_search` | `SE_DEX_SEARCH` | 图鉴搜索 / 筛选 | 备用 |
| `se_card` | `SE_CARD` | 训练家卡片 | 备用 |

### 2.7 特殊（`special/`）

| 归档文件 | 原作宏 | 原作场景与触发时机 | 试玩版 |
| --- | --- | --- | --- |
| `se_shiny` | `SE_SHINY` | 闪光精灵出现、进化完成（日文原名 `SE_REAPOKE`） | 已接入（羁绊变身 / 形态变化完成） |
| `se_egg_hatch` | `SE_EGG_HATCH` | 蛋孵化 | 备用 |
| `se_orb` | `SE_ORB` | 地图脚本里的宝珠 | 备用 |
| `se_status_poison` | `SE_FIELD_POISON` | 地图上中毒掉血 | 备用 |
| `se_status_toxic` | `SE_M_TOXIC` | 剧毒 | 备用 |
| `se_status_confuse` | `SE_M_CONFUSE_RAY` | 奇异之光 / 混乱 | 备用 |
| `se_status_sleep` | `SE_M_SING` | 唱歌 / 睡眠（4.5 s，最长的音效） | 备用 |

## 3. 渲染与归档链路

```
# 1) 补齐上游源文件（只补缺，可重复执行）
python scripts/tools/fetch_pokeemerald_sfx_sources.py \
    --source third_party/pokeemerald_sound se_m_flamethrower se_m_surf ...

# 2) 渲染成 44.1 kHz / 16 bit / 立体声 WAV（峰值归一 0.89，首尾 2 ms 淡入淡出）
python scripts/tools/render_pokeemerald_sfx.py \
    --source third_party/pokeemerald_sound --out .tmp_sfx se_m_flamethrower se_m_surf ...

# 3) 按类别归档到 assets/audio/sfx/<category>/
python scripts/tools/archive_emerald_sfx.py --render .tmp_sfx --out assets/audio/sfx

# 4) 重新导入资源
godot --headless --path . --import

# 5) 接入自检
godot --headless --path . --script res://tests/sfx_integration_test.gd
```

一步渲染全部 76 个音效：

```bash
python scripts/tools/render_pokeemerald_sfx.py --source third_party/pokeemerald_sound --out .tmp_sfx \
    $(python -c "import importlib.util as u;s=u.spec_from_file_location('a','scripts/tools/archive_emerald_sfx.py');m=u.module_from_spec(s);s.loader.exec_module(m);print(' '.join(dict.fromkeys(k for v in m.MANIFEST.values() for k in v)))") && \
python scripts/tools/archive_emerald_sfx.py --render .tmp_sfx --out assets/audio/sfx
```

渲染细节（m4a 节拍、PSG 包络状态机、`divFreq` 定点混音、mid2agb 控制器映射）见脚本头部注释，这里只列与原作的有意偏差：

| 项 | 说明 |
| --- | --- |
| 混响 | `midi.cfg` 的 `-R50` 未实现 |
| PSG 包络上限 | 居中声道在硬件上会溢出，这里按 15 截断 |
| DirectSound 声像 | 原作 `SOUNDCNT_H` 只开左声道，这里按 m4a 公式渲染立体声 |
| 直流与淡入淡出 | 硬件由输出耦合电容隔直，离线成 WAV 自己做掉 |
| 未实现特性 | 可编程波形声道、DPCM 压缩采样；本次 76 个音效都没有触发 |

## 4. 试玩版接入

### 4.1 播放入口

`scripts/audio/sfx.gd`（`class_name Sfx`）：83 个 `preload` 常量（`BALL_CATCH` 与 `BALL_SHAKE` 同源）+ 静态播放函数。

| 函数 | 用途 |
| --- | --- |
| `Sfx.play(host, stream, db)` | 界面 / 地图音效，默认 −12 dB，45 ms 内同一条不重复（按住方向键不叠音） |
| `Sfx.play_battle(host, stream, db)` | 战斗音效，默认 −8 dB，起播时把 Music 总线压 4.5 dB / 180 ms，并受声部上限约束 |
| `Sfx.play_type(host, move_type)` | 按属性取音（fire / water / electric / ice），默认 −8 dB。**目前战斗不调用**，映射留作备查 |
| `Sfx.for_type(move_type)` | 只取 `AudioStream`，没有对应属性返回 `null`。同上，仅供后续按需取用 |
| `Sfx.restore_music()` | 切场景时还原 Music 音量（闪避补间会随宿主一起被销毁，不还原会一直压着） |

不注册 autoload：测试脚本用 `extends SceneTree` 运行，autoload 会破坏它们。

### 4.2 事件映射

**战斗**（`scenes/playtest/battle.gd`）

| 事件 | 位置 | 音效 |
| --- | --- | --- |
| 开场抛球 / 换人扔球 | `_update_entrance_view()`、`_step_swaps()` | `se_ball_throw` |
| 开场开球 / 收球 / 换人开球 | 同上、`_begin_swap()` | `se_ball_open` |
| 换人：球关闭 | `_step_swaps()` age == `TrainerEntrance.RECALL` | `se_ball_shake` |
| 失去战斗能力 | 帧结算里 `fighter.hp <= 0` 首次成立 | `se_faint` |
| 招式命中：效果一般 / 拔群 / 不佳 | `_present_hit()` 里 `type_multiplier` 判定后 | `se_hit_normal` / `se_hit_super` / `se_hit_weak` |
| 羁绊变身 / 形态变化完成 | `_step_mega_evolution()` 的 `WaterColumn.SWITCH_FRAME` | `se_shiny` |

**命中声音只用克制音这一条**。全招式统一：判定 `type_multiplier` 后播 `se_hit_super`（−7 dB）/
`se_hit_normal`（−9 dB）/ `se_hit_weak`（−11 dB），同一帧多次命中也只响一次（`_hit_sound_frame`）。

原先各招式自带的专属命中音（`metal-claw-impact`、`horsepower-hit`、`blaze-kick-hit`、
`hydro-pump-impact`、`dazzling-gleam-impact`、`rock-slide-impact`）以及普通命中时用
`blaze-kick-hit` / `dazzling-gleam-impact` 顶替的 −20 dB 接触音，全部摘掉：
一是与克制音叠在一起听感嘈杂，二是这些短促方波音一局要响几十次，偏刺耳。
对应 wav 仍在 `assets/audio/`，如需恢复按本表位置加回即可。

**出手音走招式专属音效**（另一套系统）。`_release()` 里由 `MoveSfx` 按图鉴招式编号
播这一招的原作 SE（158 招全覆盖，见 [招式专属音效](./move_sfx_mapping.md)），
与本节的克制音互不重叠：出手一条、命中一条。

**按键起手不绑招式音**。属性施法音（fire / water / electric / ice）与斩击类音符
（`se_move_slash` / `se_move_razor` / `se_move_scratch`）已于本轮从 `_start_move()` 摘除，
`Sfx.play_type()` 与 `TYPE_CAST_SFX` 映射保留备查但不接入。
**动作与特效音全部改用原作 SE，水炮除外**。原先项目自制的特效音
（`dazzling-gleam-gather`、`rock-slide-lift`、`metal-claw-swing`、`surf-gather`、
`surf-crash`、`surf-recede`、`earthquake-impact`）已从战斗里摘掉，换成与招式映射
同源的绿宝石音效：

| 时机 | 常量 | 原作 SE |
| --- | --- | --- |
| 冲浪起手（蓄水） | `Sfx.BATTLE_BUBBLE` | `SE_M_BUBBLE` = 0x7D（0.32 s，短促水泡） |
| 冲浪出手（浪头） | `Sfx.BATTLE_SURF` | `SE_M_SURF` = 0xA3（1.65 s） |
| 金属爪挥击 | `Sfx.BATTLE_CLAW` | `SE_M_RAZOR_WIND` = 0x88（与金属爪动画一致） |
| 岩石封锁抬升 | `Sfx.BATTLE_ROCK` | `SE_M_STRENGTH` = 0xD6 |
| 全场震地 | `Sfx.BATTLE_QUAKE` | `SE_M_EARTHQUAKE` = 0xEA |
| 魔法闪耀聚光 | `Sfx.BATTLE_LIGHT` | `SE_M_MORNING_SUN` = 0xE4（招式表里就这么借的） |

**水炮是唯一保留自制音的招式**：`hydro-pump-charge` / `hydro-pump-fire` 不动，
既不归一电平也不做短音调速。

**地图**（`scripts/maps/map_manager.gd`）

| 事件 | 位置 | 音效 |
| --- | --- | --- |
| 走路撞到不可通行格 | `_on_player_blocked_cell_attempted()`（传送格优先，能传送就不播撞墙） | `se_wall_hit` |
| 跳下台阶 | `_on_player_move_started()` 的 `is_jump` | `se_jump` |
| 门口 / 传送点出发 | `_on_warp_requested()` | `se_door` |
| 传送落地 | `transition_to_warp()` 里 `_open_map_data` 返回成功后 | `se_warp_in` |
| 地上捡道具 | `_on_item_picked_up()` | `se_item_use` |
| 保存当前位置 成功 / 失败 | `_save_position()` | `se_save` / `se_failure` |
| 读取位置 成功 / 失败 | `_load_position()` | `se_success` / `se_failure` |

**地图 HUD 菜单**（`scenes/story/town_hud.gd`）

| 交互 | 音效 |
| --- | --- |
| 展开底部菜单 | `se_win_open` |
| 选中条目 | `se_confirm` |
| 关闭面板 / Esc 收起 | `se_cancel` |
| 换页时静默关旧面板（`close_page(true)`） | 不出声 |

**图鉴式选择页**（`scenes/playtest/selection.gd`）

| 交互 | 音效 |
| --- | --- |
| 列表滚动 / 点击行 / 旋转精灵球 | `se_dex_scroll` |
| 确认（进详情 / 加入队伍） | `se_confirm` |
| 队伍成员确认出战 | `se_confirm` |
| 移除队伍成员 | `se_cancel` |
| 返回启动器 | `se_exit` |

**精灵详情页**（`scenes/ui/creature_details.gd`）：Q / E 切栏目 → `se_dex_page`；↑ / ↓ 或点击招式 → `se_dex_scroll`；特性下拉、底部动作按钮 → `se_confirm`；返回 → `se_exit`。

**战斗 HUD**（`scenes/playtest/battle_hud.gd`）：技能按钮**按下不出声**（出招频率太高，提示音会变成噪音）；队伍槽换人 → `se_select`；再战 → `se_confirm`；返回主菜单 → `se_exit`。

**标题页**（`scenes/story/title_screen.gd`）：两按钮间移动焦点 → `se_select`（初始 `grab_focus()` 不发声）；开始游戏 / 自由对战 → `se_confirm`。

**地图对话**（`scenes/story/map_dialogue.gd`）：点一下 / 回车推进或收尾 → `se_confirm`。

### 4.3 混音：让每一声都听得见

试玩反馈「音效听不清、几乎听不到」，排查下来是**电平**问题，不是触发点问题：

| 环节 | 实测 | 结果 |
| --- | --- | --- |
| 原作 WAV 峰值 | 0.12–0.38（约 −18 ~ −8 dBFS） | 比库内已归一的 `se_*.wav`（0.89）低约 10 dB |
| 节点音量 | `MoveSfx` −14 dB、命中 −17 dB | 实际峰值约 −25 ~ −28 dBFS |
| 背景音乐 | `BattleMusic` −12 dB，长音、持续 | 直接把短音盖住 |
| 时长 | 76 条里没有短于 0.30 s 的，41 条不到 0.55 s | 不算「太短」，但足够被音乐余响吞掉 |

对应处理：

1. **电平归一**：`scripts/tools/build_move_sfx_table.py` 拷贝 WAV 时做整段线性增益，
   峰值统一拉到 `TARGET_PEAK = 0.82`（本次平均 ×3.52，约 +11 dB）。只做增益，不压缩、
   不限幅，原作包络与方波音色不变。重复运行是幂等的（低于 0.70 才抬）。
2. **总线分离**：新增 `default_bus_layout.tres`，`Master / Music / SFX` 三条总线。
   战斗 BGM 挂 `Music`，全部音效走 `SFX`（−2 dB 余量，三声叠在一起也不削波），
   闪避只压音乐、不动音效本身。
3. **音乐闪避**：任何战斗音效起播时把 `Music` 压 −4.5 dB，180 ms 后还原（期间再触发就续期）。
   闪避后的短音比音乐高约 8 dB；Godot 音频服务器会对总线音量做短斜坡，直接改值不会爆音。
4. **频段补偿**：战斗里低于 0.55 s 的一次性原作 SE 按 0.86 倍速播放（约拉长 16%）并补 1.5 dB。
   只改播放速率与电平，不动波形；`assets/audio/cries/` 与自制音（水炮）除外。
5. **叠层与声部**：同一条音效最多同时 2 层，单宿主上限 14 个声部（超了先停最早的一条）；
   同一条的重触发间隔界面 45 ms、战斗 55 ms（多段招式大约 3–4 帧一发，窗口再长会整段静音）。
6. **触发时机不变**：出手音在 `_release()`、命中音在 `_present_hit_contact()` 的同一帧，
   与特效同拍；本轮只调音量和播放参数，没有挪动触发点。

## 5. 已接入 / 待接入

### 5.1 已接入（29 个音效、约 40 个触发点）

| 类别 | 音效 |
| --- | --- |
| 精灵球 | `se_ball_throw`、`se_ball_open`、`se_ball_shake` |
| 战斗 | `se_hit_normal`、`se_hit_super`、`se_hit_weak`、`se_faint` |
| 技能 | 出手按招式播原作专属音（159 招，见 [招式专属音效](./move_sfx_mapping.md)）；按键起手静音 |
| 战斗动作 | `SE_M_BUBBLE` / `SE_M_SURF` / `SE_M_RAZOR_WIND` / `SE_M_STRENGTH` / `SE_M_EARTHQUAKE` / `SE_M_MORNING_SUN`（水炮仍用自制音） |
| 地图 | `se_door`、`se_wall_hit`、`se_jump`、`se_warp_in` |
| 道具 | `se_item_use` |
| 界面 | `se_select`、`se_confirm`、`se_cancel`、`se_exit`、`se_win_open`、`se_save`、`se_success`、`se_failure`、`se_dex_scroll`、`se_dex_page` |
| 特殊 | `se_shiny` |

### 5.2 待接入（53 个，已归档可随时挂）

按「缺什么才能接」分四组（另含本轮摘除的 7 条起手音）：

1. **缺玩法系统**
   - 经验 / 升级：`se_exp`、`se_exp_max`（试玩版是竞技场对战，没有经验结算）
   - 低血量循环警报：`se_low_health`（需要在帧结算里做阈值循环）
   - 捕捉流程：`se_ball_catch`（= `se_ball_shake`）、`se_ball_recall`、`se_ball_bounce_1..4`（需要球落地弹跳动画；目前开场抛球是直飞入手的简化处理）
   - 逃跑：`se_flee`
   - 异常状态：`se_status_poison`、`se_status_toxic`、`se_status_confuse`、`se_status_sleep`（试玩版没有异常状态结算）
   - 道具背包 / 治疗：`se_item_heal`、`se_item_heal_bell`、`se_itemfinder`（背包目前只有「收集到的道具名列表」，没有使用与治疗逻辑）
   - 孵化 / 宝珠：`se_egg_hatch`、`se_orb`
2. **缺对应招式或机关**
   - 自爆类：`se_move_explosion`、`se_move_self_destruct`（阵容里没有自爆 / 大爆炸）
   - 其余属性招式音：`se_move_fire_light`、`se_move_fire_punch`、`se_move_fire_wheel`、`se_move_fire_wave`、`se_move_fire_sacred`、`se_move_water_cannon`、`se_move_water_beam`、`se_move_water_bubble`、`se_move_water_wave`、`se_move_electric_wave`、`se_move_electric_storm`、`se_move_electric_charge`、`se_move_ice`、`se_move_ice_hail`
   - 道馆机关 / 开锁 / 坠落 / 瞬间移动：`se_switch`、`se_unlock`、`se_fall`、`se_teleport`
   - 起手音（本轮摘除）：`se_move_fire`、`se_move_water`、`se_move_ice_wind`、`se_move_electric`、
     `se_move_slash`、`se_move_razor`、`se_move_scratch`——文件在 `move/` 里，
     `Sfx.play_type()` 与 `TYPE_CAST_SFX` 映射也还在，只是战斗里不再调用。
     以后若要「按属性出招音」，在 `_start_move()` 里一行即可接回，但建议先做音量与节流（一局触发次数远高于回合制）
3. **缺 UI 场景**
   - `se_ball_tray_enter`、`se_ball_tray_ball`、`se_ball_tray_exit`（没有 6 球托盘 UI）
   - `se_dex_search`（图鉴没有搜索 / 筛选）
   - `se_card`（没有训练家卡片页）
   - `se_click`（按钮点击统一走了 `se_select` / `se_confirm`，暂不需要独立咔哒音）
4. **存档位区分**
   - `se_warp_out`（当前出门统一用 `se_door`；等做「无门传送点」时用它区分）

### 5.3 上游有、本项目没有

- `sound/songs/midi/` 里除 `se_*.mid` 还有 BGM 与叫声的 MIDI；试玩版用自己的 `assets/audio/bgm` 与 `assets/audio/cries/*.mp3`，本文不涉及。
- 上游共 269 个 SE，本项目按需求取用 76 个；其余是华丽大赛、对战开拓区、双打、通信等试玩版没有的场景（如 `se_arena_timeup1/2`、`se_pokenav_*`、`se_rg_*`）。

## 6. 验证

```bash
godot --headless --path . --script res://tests/sfx_integration_test.gd
```

`tests/sfx_integration_test.gd` 覆盖：

1. 77 个常量都能加载、时长 0 < t < 5 s（本次 77 个总时长 59.73 s，最长 `se_status_sleep` 4.50 s）；
2. 属性 → 施法音映射只有 fire / water / electric / ice 四条，草属性与空属性返回 `null`（战斗已不调用，只校验映射表本身）；
3. 选择页滚动 / 确认 / 返回分别播 `se_dex_scroll` / `se_confirm` / `se_exit`；
4. 详情页切栏目 / 滚招 / 返回分别播 `se_dex_page` / `se_dex_scroll` / `se_exit`；
5. 战斗 `se_faint` 只播一次；换人依次播 `se_ball_open` → `se_ball_shake` → `se_ball_throw`。

地图侧另跑 `tests/map_movement_test.gd`、`tests/map_events_test.gd`、`tests/map_transition_test.gd` 回归（音效挂在 `MapManager` 的信号上，不影响这些用例的判定）。
