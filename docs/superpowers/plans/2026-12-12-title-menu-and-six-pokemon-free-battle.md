# 主菜单与六只队伍自由对战实施计划

> **For agentic workers:** REQUIRED SUB-SKILL: Use `superpowers:executing-plans` or `superpowers:subagent-driven-development` to implement this plan task by task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 将宣传图改为双入口主菜单，并接通剧情直达与双方各六只精灵的自由对战。

**Architecture:** `TitleScreen` 提供剧情和自由对战两个信号，`startup.gd` 直接连接剧情地图与试玩场景。选队页提交六个有序图鉴 ID；试玩控制器生成随机对手队伍，战斗场景保持两个当前上场角色参与旧战斗循环，并在独立队伍状态中保存替补精灵。

**Tech Stack:** Godot 4、GDScript、现有 `UI Kit`、Fusion Pixel 中文像素字体、现有 `Roster` 与 `Fighter`。

**Spec:** `docs/superpowers/specs/2026-12-12-title-menu-and-six-pokemon-free-battle-design.md`

## Global Constraints

- 「开始游戏」直接打开 `starter_town` 的 `town_arrival` 入口。
- 主菜单只提供「开始游戏」和「自由对战」两个入口。
- 按钮使用现有 Fusion Pixel 中文像素字体；采用方角矩形、明暗像素边框和加厚底边来做方块立体感。
- 一个队伍内图鉴 ID 不重复；双方首发均为队伍第一槽。
- 对手从当前可用图鉴 ID 中随机抽取六只不同精灵，并排除玩家已选的六只。
- 换人不恢复 HP、体力、招式 PP 或状态。
- 任一方六只全部倒下后才结算胜负。

## Review Focus

- 队伍未满六只、存在重复 ID 或在移除后提交时，开始对战按钮状态与队伍内容应一致。
- 玩家六只 ID 均应从对手随机池排除，对手队伍不得重复。
- 当前槽位、倒下槽位、无效槽位的切换输入应被忽略；有效切换要保留每只精灵的战斗状态。
- 玩家或对手倒下时只要还有存活队员就应自动换人；最后一只倒下前不得结算。
- 双方最后一只队员在同一帧倒下时应沿用现有平局结果。
- 现有 `Battle.setup(player_id, enemy_id, ...)` 调用方仍应保持单只对单只的行为。

---

### Task 1: 宣传图主菜单与直接路由

**Files:**
- Modify: `scenes/story/title_screen.gd`
- Modify: `scenes/story/startup.gd`

**Interfaces:**
- `TitleScreen` 发出 `story_requested` 与 `free_battle_requested` 两个信号；不再发出单一 `start_requested`。
- `startup.gd` 将剧情信号接到 `_show_town(_hero_id, _trainer_name)`，自由对战信号接到 `_show_battle_playtest()`。

- [x] **Step 1: 重构 `title_screen.gd` 的输入与按钮**

  删除 `PRESS_START` 常量、闪烁计时器与任意按键输入处理；保留封面图和标题音乐。添加两个方角立体按钮，使用 Fusion Pixel 字体，默认聚焦「开始游戏」，支持鼠标点击和上下键加 Enter。

- [x] **Step 2: 更新 `startup.gd` 的信号连接**

  标题页直接打开故事地图或自由对战；世界地图返回与试玩选择页返回都显示新的标题主菜单。不得再由启动流程实例化 `Opening`。

- [x] **Step 3: 检视路由与页面依赖（源码检查）**

  确认启动、地图返回、自由对战返回均只经过新标题页；旧开场页面不会出现在玩家可达的启动流程中。

### Task 2: 六槽选队界面与随机对手生成

**Files:**
- Modify: `scenes/playtest/selection.gd`
- Modify: `scenes/playtest/main.gd`

**Interfaces:**
- `Selection` 新增 `team_confirmed(team_ids: Array[int])` 信号和 `set_team(team_ids: Array[int])` 方法；队伍按槽位顺序提交。
- `main.gd` 接收完整玩家队伍，并在 `_start_match(team_ids: Array[int])` 中为 `Battle.setup_teams(...)` 生成对手队伍。

- [ ] **Step 1: 将 `selection.gd` 单只提交状态改为有序六槽队伍**

  保留现有图鉴、立绘、场地选择与主菜单返回；添加六个可点击的队伍槽。加入当前预览精灵填充下一个空槽，点击占用槽移除。重复精灵不加入；未满六只时禁用开始按钮；不再从选精灵页进入单只详情页。

- [ ] **Step 2: 更新 `main.gd` 选择页接线**

  连接 `team_confirmed`，保留场地选择和当前队伍供重新对战使用；战斗结束的「更换队伍」返回已填入当前玩家队伍的六槽页。

- [ ] **Step 3: 生成六只不同的随机对手**

  从 `Roster.all()` 得到去重后的 `Roster.playtest_id` 列表，排除玩家队伍 ID 后抽取六只。重新对战时沿用玩家队伍并重新抽取对手队伍。

- [ ] **Step 4: 检视选队和进入战斗的接口**

  确认只有六个有效且不重复的玩家 ID 才会发出 `team_confirmed`，对手 ID 列表长度为六且无重复。

### Task 3: 六只队伍状态与自动换人

**Files:**
- Modify: `scenes/playtest/battle.gd`
- Modify: `scenes/playtest/main.gd`

**Interfaces:**
- `Battle.setup_teams(player_ids: Array[int], enemy_ids: Array[int], nature: StringName = Roster.DEFAULT_NATURE, player_abilities: Array[int] = [], enemy_abilities: Array[int] = [])` 接收双方队伍及可选特性；自由对战不进入详情页时使用各精灵默认特性。
- 保留 `Battle.setup(player_id: int, enemy_id: int, nature, player_ability, enemy_ability)`，由其使用单元素队伍调用共同初始化路径。
- `Battle.switch_player_to_slot(slot: int) -> bool` 切换玩家上场队员；无效、倒下、当前槽或战斗未开始時返回 `false`。

- [ ] **Step 1: 为战斗场景加入双方队伍状态**

  每方保留六个 `Fighter` 实例及当前槽位；`fighters`、`player` 与 `enemy` 继续只指向双方当前上场角色，避免把候补送入现有碰撞、索敌和对波循环。队伍成员的 HP、体力、PP、状态与冷却随实例保存。

- [ ] **Step 2: 为 `setup_teams(...)` 建立首发与兼容路径**

  用双方第一槽初始化上场、场地屏幕、天气与 HUD；保留 `setup(...)` 的单对单调用行为，并复用队伍初始化路径。

- [ ] **Step 3: 在战斗帧结算加入队伍替补**

  每帧命中结算后检查双方当前成员。若当前 HP 归零且队伍尚有存活成员，按队伍顺序自动换上下一只；只在至少一方整队耗尽时设置胜负结果，双方同帧整队耗尽则显示平局。

- [ ] **Step 4: 给换下场成员和持续效果保留稳定队伍侧别**

  用不随 `fighters` 重排改变的队伍侧别记录成员归属；换人时更新两只活动角色、世界视图、场地屏幕和天气入场效果。已发射的效果继续引用原发射者和锁定目标，不得因为其暂时不在活动 `fighters` 中触发无效数组索引。

### Task 4: 玩家换人输入、队伍 HUD 与结算选项

**Files:**
- Modify: `scenes/playtest/battle.gd`
- Modify: `scenes/playtest/battle_hud.gd`
- Modify: `scenes/playtest/main.gd`

**Interfaces:**
- `BattleHud` 发出 `party_switch_requested(slot: int)`，提供六个带数字、精灵名称与 HP 状态的可点击槽位。
- `Battle` 在 `_input` 接受数字键 1–6，并将 HUD 信号接入 `switch_player_to_slot(slot)`。
- `BattleHud` 新增主菜单返回信号；`main.gd` 转发至顶层 `launcher_requested`。

- [ ] **Step 1: 添加键盘与鼠标换人输入**

  数字键 1–6 与 HUD 点击统一调用 `switch_player_to_slot(slot)`。正式战斗开始后、结果锁定前均响应换人；合法切换立即生效，取消换下精灵尚未释放的动作，保留已发射弹体；被换下精灵状态不重置。入场动画和结果锁定期间不接受换人。

- [ ] **Step 2: 在 `battle_hud.gd` 加入六槽队伍条**

  在玩家状态卡附近显示六个方形槽位、顺序数字、当前选中边框和迷你 HP 条；倒下槽位不可点击且显灰。刷新时读取双方队伍当前状态。

- [ ] **Step 3: 接通战斗结束操作**

  战斗结束后显示「重新对战」「更换队伍」「返回主菜单」；重新对战保留玩家队伍并重置 HP、体力、PP、状态与冷却，更换队伍回到六槽页，返回主菜单发出顶层返回信号。

- [ ] **Step 4: 检视端到端信号与双人阵位**

  确认战斗中任意有效数字键或 HUD 槽位都切换到对应玩家成员；自动替补按队伍顺序；双方整队耗尽后结果面板的三个选项分别返回预定页面。
