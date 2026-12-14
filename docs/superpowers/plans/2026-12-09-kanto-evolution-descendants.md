# 初代进化链后续形态补齐实施计划

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [x]`) syntax for tracking.

**Goal:** 将初代进化链在后续世代新增的25种宝可梦接入现有 Godot 试玩版，并提供按图鉴号管理的动作、叫声和可追溯数据。

**Architecture:** 新建独立的后续进化数据表并并入 `Roster.all()`，沿用现有排序、战斗配置和图鉴号资源路径。为 SpriteCollab 增加一个精确 ID 集合的素材导入入口；Showdown 叫声沿用战斗当前的四位图鉴号查找逻辑。

**Tech Stack:** Godot 4 / GDScript，Python 3 / Pillow，SpriteCollab 动画图集，Pokémon Showdown MP3。

**Spec:** [`docs/superpowers/specs/2026-12-09-kanto-evolution-descendants-design.md`](../specs/2026-12-09-kanto-evolution-descendants-design.md)

## Global Constraints

- 游戏使用 Godot 4；即时战斗移动、朝向和碰撞由战斗场景处理。
- 局内像素素材为 128 × 128；共享脚底锚点 `(64, 83)`。
- 默认按第九世代《朱／紫》核对；条目不在该版本时注明替代版本和形态。
- 使用项目现有养成面板和战斗公式，不为单只复制规则。
- 远程招式使用全场索敌，不在施法前摇绘制瞄准虚线。
- 用 `Windows Playtest` 预设覆盖 `build/HoennArenaPlaytest-HitGuard.exe`。

## Review Focus

1. 25个全国图鉴编号完整、唯一且进入现有名单：`evolution_descendants_test.gd` 核验预期 ID 与 `Roster.get_species()`。
2. 每条数据的版本、形态、招式习得来源与进化条件相符：对照逐条来源表，并核对项目招式注册表解析出的配置。
3. 同进化链配招尽量减少重合，尤其是多分支的伊布、飞天螳螂与多边兽：在新数据文档中列出逐条招式，并计算成员两两交集。
4. 动作定义不全的葱游兵能使用安全回退：导入器检查每一角色图集，Godot 测试检查运行时角色可加载。
5. Showdown 文件名与四位本地图鉴号正确对应：Godot 测试逐项检查25个叫声路径。

## File Structure

- `assets/pokemon/data/evolution_descendants.gd`：25个参战物种的版本、六维、特性、进化条件、招式和习得来源。
- `assets/pokemon/data/evolution_animations.gd`：转换器生成的动作和帧时长索引。
- `assets/pokemon/sprites/evolutions/<图鉴号>/`：运行时动作图集；`assets/pokemon/portraits/<图鉴号>.png`：共用头像目录。
- `assets/audio/cries/<图鉴号>.mp3`：本地叫声；`assets/audio/cries/来源.md`：来源索引。
- `美术资源归档/SpriteCollab后续进化/`：钉住的原始 SpriteCollab 资源、清单与逐只署名。
- `scripts/tools/import_starter_animations.py`、`scenes/playtest/starter_art.gd`：素材导入和运行时动作加载。
- `tests/evolution_descendants_test.gd`、`tests/playtest_smoke.gd`：数据/素材回归与对战入口覆盖。
- `docs/初代进化链后续形态试玩数据.md`、`docs/第一世代试玩数据.md`：逐条资料及与初代阵容的索引。

---

### Task 1: 建立图鉴覆盖回归测试

**Files:**
- Create: `tests/evolution_descendants_test.gd`
- Test: `assets/pokemon/data/evolution_descendants.gd` 的预期数据缺失行为

**Interfaces:**
- Consumes: `scripts/playtest/roster.gd` 中已有的 `Roster.get_species(id)` 和 `Roster.playtest_id(species)`。
- Produces: 精确的 `EXPECTED_IDS` 列表和可由 Godot headless 单独执行的测试脚本。

- [x] **Step 1: 写失败测试**

测试检查预期 ID `[169, 182, 186, 196, 197, 199, 208, 212, 230, 233, 242, 462, 463, 464, 465, 466, 467, 470, 471, 474, 700, 863, 865, 900, 979]` 全部能从 `Roster.get_species(id)` 取到，并且有完整、互不重复的 `playtest_id`。

- [x] **Step 2: 运行测试确认按预期失败**

运行：`& 'D:\Soft\Godot_v4.7.2-stable_win64_console.exe' --headless --path . --script res://tests/evolution_descendants_test.gd`

预期：缺少 #0169 时测试失败，证明检查覆盖当前遗漏。

### Task 2: 接入版本化资料、招式与阵容

**Files:**
- Create: `assets/pokemon/data/evolution_descendants.gd`
- Modify: `scripts/playtest/roster.gd`
- Create: `docs/初代进化链后续形态试玩数据.md`
- Modify: `docs/第一世代试玩数据.md`
- Test: `tests/evolution_descendants_test.gd`

**Interfaces:**
- Consumes: Task 1 的 `EXPECTED_IDS`；`Roster` 现有物种和招式接口。
- Produces: `EvolutionDescendants.SPECIES`；`Roster.all()` 中包含全部25种新成员。

- [x] **Step 1: 按图鉴号逐条整理来源**

官方图鉴核验编号与名称；从该物种可用的《朱／紫》、DLC 或最近可追溯的主系列游戏数据取得属性、六维、特性、成长组、基础经验、进化条件和招式许可。标记 Galarian Meowth / Farfetch'd 或 Hisuian Scyther 等特定前身形态要求。招式仅选项目已有真实结算的招式，来源版本写进每条资料。

- [x] **Step 2: 添加失败测试要求的数据接口**

在 `evolution_descendants.gd` 为每条写入 `id`、`name`、`form`、`types`、`stage`、`version`、`base_stats`、`base_exp`、`growth_group`、特性、进化关系、`moves` 和对应的 `learn` 来源。

- [x] **Step 3: 并入阵容并记录完整来源**

在 `roster.gd` preload 新表并拼入 `_species`；新文档逐项提供官方图鉴链接、游戏数据来源、主系列招式习得条件和进化链，原第一世代文档链接至新增表。按同一项目预设复算Lv.100面板、经验曲线、基础经验和战斗派生值；为同进化线计算配招交集并记录必要的重合。

- [x] **Step 4: 运行测试确认资料可用**

运行 Task 1 的 Godot headless 测试。

预期：25个编号均存在、`playtest_id` 唯一、六维为六项、每个招式均可解析为项目数据。

### Task 3: 下载并导入 SpriteCollab 动作

**Files:**
- Modify: `scripts/tools/import_starter_animations.py`
- Modify: `scenes/playtest/starter_art.gd`
- Create: `美术资源归档/SpriteCollab后续进化/` 原始素材和署名清单
- Generate: `assets/pokemon/data/evolution_animations.gd`
- Generate: `assets/pokemon/sprites/evolutions/<图鉴号>/` 与 `assets/pokemon/portraits/<图鉴号>.png`
- Test: `tests/evolution_descendants_test.gd`

**Interfaces:**
- Consumes: Task 2 的25个图鉴号和现有 `StarterArt.Clip` 格式。
- Produces: `StarterArt.from_stem(stem)` 能返回所有新成员的角色图集。

- [x] **Step 1: 加入失败的动作解析断言**

逐个断言头像加载、`StarterArt.from_stem()` 非空，且待机、行走、跳跃、受击、攻击和远程等角色均有真实图集。

- [x] **Step 2: 运行测试确认素材未导入时失败**

运行 Task 1 的 Godot headless 命令；预期动作加载检查失败。

- [x] **Step 3: 获取固定版本的原始资源并转换**

从 `PMDCollab/SpriteCollab` 提交 `1fb4c043e20511a6bd863ffe8b88cff59c744ebb` 归档25个 `sprite/<图鉴号>` 源目录及署名；为转换器加入 `--evolutions` 精确列表入口，输出独立 `evolutions` 资源组。使用现有角色回退表处理缺失动作，帧为128×128并保持共同锚点 `(64, 83)`。在 `StarterArt` 中加载新索引。

- [x] **Step 4: 运行测试确认动画角色全部可加载**

运行 Godot headless 资源测试并检查每个输出图集为有效透明 PNG；预期25个头像和动作索引均加载成功。

### Task 4: 下载并接入 Showdown 叫声

**Files:**
- Create: `assets/audio/cries/0169.mp3` 至 `0979.mp3` 中对应25个图鉴号文件
- Modify: `assets/audio/cries/来源.md`
- Test: `tests/evolution_descendants_test.gd`

**Interfaces:**
- Consumes: Task 1 的 `EXPECTED_IDS`；`battle.gd` 已有按图鉴号读取 `assets/audio/cries/%04d.mp3` 的逻辑。
- Produces: 25个已导入音频可在球放出精灵时由现有逻辑播放。

- [x] **Step 1: 加入缺失叫声的失败断言**

逐项检查本地图鉴号音频文件存在且可由 Godot 作为音频资源载入。

- [x] **Step 2: 运行测试确认音频尚缺时失败**

运行 Godot headless 资源测试；预期缺少 #0169 叫声。

- [x] **Step 3: 下载与记录来源**

从 Showdown `audio/cries/<toID 名称>.mp3` 下载确认可用的25条音频，保存为 `%04d.mp3`，并在来源表逐条写入原文件链接。

- [x] **Step 4: 运行测试确认叫声可用**

重新导入 Godot 资源并运行资源测试；预期25个音频全部可加载。

### Task 5: 对战入口、整体验收与导出

**Files:**
- Modify: `tests/playtest_smoke.gd`
- Review: `assets/pokemon/data/evolution_descendants.gd`、`docs/初代进化链后续形态试玩数据.md`
- Export: `build/HoennArenaPlaytest-HitGuard.exe`

**Interfaces:**
- Consumes: Tasks 2–4 的阵容、招式与完整资源。
- Produces: 全部新增图鉴号的选角、登场、属性、招式、受击和对战验收结果。

- [x] **Step 1: 将25个图鉴号加入对战冒烟覆盖**

逐只验证选角、玩家/对手配置、动作状态、招式槽与球出场叫声路径。远程攻击沿用共用全场索敌；新增独立招式时另测场地对角的原地目标命中并确认无瞄准虚线。

- [x] **Step 2: 检查所有版本化字段及同链配招差异**

核对四维来源表与实际配置一致；重新计算面板和体力、移速、冷却；确认技能 ID、习得条件、属性、伤害分类、威力与效果没有空项或互相错位。列明版本回退和 SpriteCollab 动作回退。

- [x] **Step 3: 运行资源导入和完整试玩冒烟**

运行：

```powershell
& 'D:\Soft\Godot_v4.7.2-stable_win64_console.exe' --headless --path . --editor --import
& 'D:\Soft\Godot_v4.7.2-stable_win64_console.exe' --headless --path . --script res://tests/evolution_descendants_test.gd
& 'D:\Soft\Godot_v4.7.2-stable_win64_console.exe' --headless --path . --script res://tests/playtest_smoke.gd
```

预期：资源导入无错误；25个新条目的数据/资源检查与完整对战冒烟均通过。

- [x] **Step 4: 覆盖既有 Windows 试玩版并核验输出**

运行 `& 'D:\Soft\Godot_v4.7.2-stable_win64_console.exe' --headless --path . --export-release 'Windows Playtest' 'build/HoennArenaPlaytest-HitGuard.exe'`，检查目标文件存在且包中包含25个新成员的运行时图集、头像、叫声和数据。


