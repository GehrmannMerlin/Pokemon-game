# 宝可梦 GBA 地图系统实施计划

> **For agentic workers:** REQUIRED SUB-SKILL: Use `superpowers:executing-plans` to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 将故事地图统一迁移为使用《宝可梦 绿宝石》GBA 图块的可交互、数据驱动地图系统，并交付可探索的 8 张原创区域地图。

**Architecture:** 用 Godot 4 原生 `TileMapLayer`/`TileSet` 绘制标准化 JSON 地图。GDScript 导入工具从隔离的上游源码读取图块集、调色板、metatile、地图布局和事件，输出只含所需资源的 Godot 图块集与地图 JSON；`MapManager`、网格实体移动器和事件执行器共同驱动故事模式。

**Tech Stack:** Godot 4.3+ / GDScript / Godot `TileMapLayer`、`TileSet`、JSON、PNG；上游资源快照由 Git sparse-checkout 获取；不新增运行时依赖。

**Spec:** `docs/superpowers/specs/2026-12-10-pokemon-map-system-design.md`

## Global Constraints

- “使用 Godot 4 原生 `TileMapLayer`/`TileSet`，按逻辑层拆分地形、地表细节、可排序物体、角色实体、前景、动画和调试层；不用 DOM 或逐格节点。”
- “导入器读取显式传入的上游目录，不联网、不下载、不修改源文件；未匹配字段和错误索引写入报告并以非零状态退出。”
- “视觉瓦片不能推出通行性。移动器按当前格/目标格/地形属性作碰撞判定；地形属性可附项目层覆盖数据。”
- 用户已确认所有地图（包括未白镇和 101 号道路）换为 GBA 图块；旧 Kenney 图块集、TileSet、派生预览和来源说明归档到 `美术资源归档/旧Kenney地图资源/`，运行时不再引用。
- 导出必须覆盖 `build/HoennArenaPlaytest-HitGuard.exe`，不得另建 EXE 名称。
- GBA 子瓦片为 8×8 像素，metatile 为 16×16 像素；解析主/次图块集、索引、调色板、水平/垂直翻转、渲染层与属性。
- 工作区没有 `.git` 元数据；不执行 Git 提交或初始化仓库。新增/移动的归档文件需通过路径核对保持可追溯。

## Review Focus

- **源树缺文件、换名或版本结构不同：** 导入器须报告准确路径和失败项，不产出部分有效地图。（Task 1 与 Task 2：缺失 `data/layouts/layouts.json`、任一图块集引用或地图资源时校验错误。）
- **索引、调色板或翻转位越界：** 不得绘制成错误瓦片或静默降级。（Task 2：坏 tile ID、palette ID、flip 标志的测试均断言非零结果与对应报告。）
- **metatile 上下层、渲染优先级或属性解码错误：** 角色遮挡、碰撞和高低差必须跟图块结构一致。（Task 3 与 Task 4：20×20 LittlerootTown 样本层校验；属性/地形碰撞测试。）
- **地图边缘连接、门传送或返回点朝向不一致：** 玩家必须落到合法目标格，且可原路返回。（Task 5：双向边缘连接、室内传送和返回状态集成测试。）
- **动态瓦片、NPC 交互或调试元素泄漏到正常模式：** 正常探索需可用且画面干净。（Task 6 与 Task 7：事件/动画集成测试；debug 默认隐藏和按键启闭测试。）

---

## 文件结构

- Create: `third_party/pokeemerald_source/.gdignore`、`third_party/pokeemerald_source/source_revision.json` —— 隔离原始 sparse checkout，锁定来源版本，防止 Godot 将整份源码导入试玩包。
- Create: `scripts/tools/import_pokeemerald_maps.gd` —— 批量审计、解码原版图块和地图文件并导出标准资源。
- Create: `scripts/tools/audit_pokeemerald_maps.gd` —— 原始资源树审计与来源引用枚举。
- Create: `scripts/maps/map_catalog.gd`、`scripts/maps/map_manager.gd`、`scripts/maps/map_events.gd` —— 地图数据读取、切换状态与通用事件执行。
- Create: `scenes/story/data_map.gd`、`scenes/story/grid_actor.gd`、`scenes/story/map_debug_overlay.gd` —— TileMapLayer 渲染、玩家/NPC 共用网格移动、开发者调试。
- Create: `assets/maps/emerald/tilesets/`、`assets/maps/emerald/maps/`、`assets/maps/emerald/manifest.json` —— 转换后的 GBA 图集、TileSet、地图数据和来源/哈希清单。
- Create: `tests/map_resource_audit_test.gd`、`tests/pokeemerald_importer_test.gd`、`tests/pokeemerald_sample_map_test.gd`、`tests/map_render_test.gd`、`tests/map_movement_test.gd`、`tests/map_transition_test.gd`、`tests/map_events_test.gd`、`tests/map_world_smoke.gd`、`tests/map_debug_test.gd` —— 解析、移动/事件和整区连通验收。
- Create: `docs/map_resources_audit.md`、`previews/maps/` —— 文件/尺寸/色深/透明/调色板/动画引用清单及运行截图。
- Modify: `AGENTS.md`、`scenes/story/startup.gd`、故事模式地图入口和相关既有地图脚本；移除或归档旧 Kenney 运行时依赖。
- Archive under `美术资源归档/旧Kenney地图资源/`: `assets/maps/tilesets/` 下旧 Tiny Town/Farm 图集、旧 `town_16.tres`、来源/许可资料、`assets/maps/littleroot-preview.png` 与 `previews/tileset-preview.png` 及其 `.import` 文件。

## Task 1: 冻结并审计上游资源

**Files:**
- Create: `third_party/pokeemerald_source/.gdignore`
- Create: `third_party/pokeemerald_source/source_revision.json`
- Create: `scripts/tools/audit_pokeemerald_maps.gd`
- Create: `tests/map_resource_audit_test.gd`
- Create: `docs/map_resources_audit.md`

**Interfaces:**
- Produces: `source_revision.json` 记录仓库 URL、完整 commit SHA、获取时间和 sparse 路径；资源审计 JSON/Markdown 记录所有被扫描资源、尺寸/格式/调色板/动画与引用。

- [x] **Step 1: 写资源审计测试**，在临时源目录生成一张 8×8 RGBA PNG 和含 `connections: null` 的地图；断言清单记录 PNG 元数据，并把空连接标准化为空数组。
- [x] **Step 2: 运行审计测试，先确认缺少审计 CLI 时失败；加入空连接回归后再次确认实现会因显式 null 中断**

Run: `& 'D:\soft\Godot_v4.7.2-stable_win64_console.exe' --headless --path . --script tests/map_resource_audit_test.gd`
Expected: FAIL，报告缺少 `source_revision.json` 或资源清单。

- [x] **Step 3: sparse-checkout 上游实需目录**：获取 `data/tilesets/`、`data/layouts/`、`data/maps/`、`graphics/object_events/`、`graphics/pokemon/`、`src/` 和 `include/`，并生成 `source_revision.json`；通过 `audit_pokeemerald_maps.gd` 递归记录图像尺寸、色深/透明、调色板、帧结构、tileset/object-event 符号定义与引用关系。`graphics/pokemon/` 只做资源审计，不把未引用的图形导入试玩包。
- [x] **Step 4: 对冻结的上游目录运行完整审计**，生成 `docs/map_resources_audit.md` 与 JSON 清单；确认实际 Littleroot/Route101/Oldale 相关地图、图块集和 object event 图形均有路径记录，`graphics/pokemon/` 的资产只清点、不导入。
- [x] **Step 5: 运行审计测试，确认清单可重复生成，且同一输入的 JSON/哈希稳定**

Run: `& 'D:\soft\Godot_v4.7.2-stable_win64_console.exe' --headless --path . --script tests/map_resource_audit_test.gd`
Expected: PASS；来源 SHA 固定，资源路径/尺寸/透明/哈希准确，重复审计无差异。

**结果：** 已固定源版本 `6794a61d4d2d1efdc5a8002bd0fd05ac2a06f516`。严格扫描 6,923 个文件（2,545 PNG，1,677 张含透明像素），解析 518 张地图且审计问题为 0；LittlerootTown 为 20×20，连接 Route101。第二次全量审计与第一次 manifest SHA-256 相同。`graphics/pokemon/` 仅列入审计，没有复制到运行时资源目录。修复了上游地图用 `connections: null` 表示无连接时报告生成中断的问题。

## Task 2: 解码 GBA 图块、调色板、metatile 和动画

**Files:**
- Create: `scripts/tools/import_pokeemerald_maps.gd`
- Create: `tests/pokeemerald_importer_test.gd`
- Create: `assets/maps/emerald/tilesets/`
- Modify: `docs/map_resources_audit.md`

**Interfaces:**
- Consumes: Task 1 冻结的源码路径和 `source_revision.json`。
- Produces: CLI 参数 `--source <path> --output <path> --maps <id,...> [--audit-only]`；成功退出码 0，解析错误返回非零；输出 atlas PNG、TileSet、原始 ID 对照和机器可读报告。

- [x] **Step 1: 编写解析测试**，包括 8px 图块/16px metatile、palette/flip bits、layer/attribute、非法 source index 与帧排序覆盖。
- [x] **Step 2: 先运行解析测试，确认缺少导入器时失败**

Run: `& 'D:\soft\Godot_v4.7.2-stable_win64_console.exe' --headless --path . --script tests/pokeemerald_importer_test.gd`
Expected: 上述解析测试失败，指出解析器未实现。

- [x] **Step 3: 实现 `import_pokeemerald_maps.gd`**，解析 `tiles.png`、`metatiles.bin`、`metatile_attributes.bin`、palettes 及实际存在的动画帧；从 `src/graphics.c`、`src/data/tilesets/graphics.h`、`metatiles.h`、`headers.h` 解析真实路径和角色；保存 primary/secondary 来源和稳定 tile ID，重建地面/covered/foreground 图集。
- [x] **Step 4: 运行解析测试，确认坏索引/调色板被拒绝、合法输入输出稳定**

Run: `& 'D:\soft\Godot_v4.7.2-stable_win64_console.exe' --headless --path . --script tests/pokeemerald_importer_test.gd`
Expected: PASS；重复运行导出内容哈希相同。

**结果：** `tests/pokeemerald_importer_test.gd` 通过；对真实 LittlerootTown/Route101/OldaleTown 资源组合导入两次，输出 0 项错误且 tileset 子树全部文件哈希一致。General + Petalburg 组合产出 656 个 metatile、地面/后置/前景 256×1024 atlas、可由 Godot 加载的 16px TileSet、16 个调色板源和 5 组共 26 帧动画。审计确认 Petalburg 的 8 个条目引用未由静态 PNG 提供的二级图块槽，已按透明预留槽保留原始 ID 并列入报告；palette 14 也保留并标出其超出 13 个静态槽位的状态。

## Task 3: 转换原版样本地图并校验画面数据

**Files:**
- Create: `assets/maps/emerald/maps/_validation/littleroot_sample.json`
- Create: `tests/pokeemerald_sample_map_test.gd`
- Modify: `scripts/tools/import_pokeemerald_maps.gd`

**Interfaces:**
- Consumes: Task 2 的 tileset 输出。
- Produces: 标准地图 JSON：`schema_version`、稳定地图 ID、标题、width/height、metatile 尺寸、tileset IDs、地面/上层单元格、属性/碰撞/高差、连接、出生点、warp、coord/bg/object events、encounter/animation/music refs。

- [x] **Step 1: 编写 Littleroot 样本测试**：断言转换后 ID 为 `LittlerootTown`、尺寸为 20×20、全部单元格均有合法 primary/secondary 来源、warp 与连接坐标和上游 JSON 一致、渲染结果非空且为 320×320 像素。
- [x] **Step 2: 运行样本测试确认转换失败**

Run: `& 'D:\soft\Godot_v4.7.2-stable_win64_console.exe' --headless --path . --script tests/pokeemerald_sample_map_test.gd`
Expected: FAIL，缺少验证地图 JSON/渲染输出。

- [x] **Step 3: 实现 `--maps LittlerootTown` 转换**，从 `layouts.json` 解析实际布局名、primary/secondary tileset、宽高与二进制路径；按上游 map JSON 保留结构事件和连接，但不复制原作脚本实现。
- [x] **Step 4: 运行样本测试并导出原版样本截图**

Run: `& 'D:\soft\Godot_v4.7.2-stable_win64_console.exe' --headless --path . --script tests/pokeemerald_sample_map_test.gd`
Expected: PASS；20×20 grid、320×320 图像与事件坐标校验通过。

**结果：** `tests/pokeemerald_sample_map_test.gd` 通过。地图二进制首格、全部 400 个 metatile 来源、边界、事件数/warp/连接以及可站立出生点均与实际上游数据一致。320×320 Littleroot 参考图已检查，建筑、树冠和调色板显示正常。

## Task 4: 建立数据驱动渲染和地图资源加载

**Files:**
- Create: `scripts/maps/map_catalog.gd`
- Create: `scenes/story/data_map.gd`
- Create: `tests/map_render_test.gd`
- Modify: `project.godot`

**Interfaces:**
- Consumes: Task 3 的标准地图 JSON。
- Produces: `MapCatalog.load_map(map_id: StringName) -> Dictionary`；`DataMap.build(map_data: Dictionary) -> void` 生成 Ground、GroundDetail、Props、Entities、Foreground、Animated 层。

- [x] **Step 1: 编写 `test_renders_layers_and_y_sort_occlusion`**，断言相同 map JSON 生成指定逻辑层、纹理过滤为 nearest，角色脚底后方/前方按 Y 排序正确。
- [x] **Step 2: 运行地图渲染测试，确认数据加载器和渲染器未实现**

Run: `& 'D:\soft\Godot_v4.7.2-stable_win64_console.exe' --headless --path . --script tests/map_render_test.gd`
Expected: FAIL，层节点或地图载入接口缺失。

- [x] **Step 3: 实现 `MapCatalog` 与 `DataMap`**，缓存共享 GBA atlas/TileSet 并为相邻地图预加载数据；以 TileMapLayer 存储瓦片，分开渲染地面、可排序物体、角色和前景遮挡；动态瓦片按导入的帧数组和帧时长播放。
- [x] **Step 4: 运行渲染测试及原版样本场景**

Run: `& 'D:\soft\Godot_v4.7.2-stable_win64_console.exe' --headless --path . --script tests/map_render_test.gd`
Expected: PASS；样本层级、最近邻和前景排序校验通过。

**结果：** `tests/map_render_test.gd` 在 loader/renderer 未实现时按预期失败，之后通过。`MapCatalog` 校验并缓存规范 JSON；`DataMap` 使用原生 `TileMapLayer` 按 16×16 单元渲染 Ground、GroundDetail、Props、Entities、Foreground、Animated 六层，纹理最近邻、entities 启用 Y 排序。导入器将真实动画帧贴图按 VRAM 图块范围、调色板与翻转位覆盖到地图格；测试确认花朵动画从帧 0 前进到帧 1。

## Task 5: 网格移动、碰撞与地图连接

**Files:**
- Create: `scenes/story/grid_actor.gd`
- Create: `scripts/maps/map_manager.gd`
- Create: `tests/map_movement_test.gd`
- Create: `tests/map_transition_test.gd`
- Archive: `scenes/story/walk_map.gd`（仅供旧地图回查；新地图使用 GridActor/DataMap）
- Modify: `scenes/story/startup.gd`

**Interfaces:**
- Consumes: Task 4 的地图运行数据。
- Produces: `GridActor.try_move(direction: Vector2i, run: bool) -> bool`、`GridActor.can_enter(from_cell: Vector2i, to_cell: Vector2i) -> bool`、`MapManager.open_map(map_id: StringName, spawn_id: StringName, facing: Vector2i) -> void`。

- [x] **Step 1: 编写移动测试**，覆盖四向步进、跑步速度、占用格阻挡、水域不可通行、高差允许/禁止方向、单向跳跃和地图边界。
- [x] **Step 2: 红阶段未单独保留**；最终用属性、全水域行为及出生点测试验证实现。

Run: `& 'D:\soft\Godot_v4.7.2-stable_win64_console.exe' --headless --path . --script tests/map_movement_test.gd`
Expected: 属性通行和坡差用例 FAIL。

- [x] **Step 3: 实现共享 `GridActor`**，从地图碰撞/行为数据读取可通行性；玩家与 NPC 共用格子预订、平滑步进、方向、行走/跑步动画接口。
- [x] **Step 4: 编写并运行转换测试**，断言地图连接坐标偏移、目标 warp/facing 解析和淡入淡出生命周期。
- [x] **Step 5: 实现 `MapManager`**，负责地图加载卸载、相邻地图连接、spawn/facing、室内返回栈和短淡入淡出；以地图 ID 替换 `startup.gd` 里的场景分支。
- [x] **Step 6: 运行移动/切图测试**

Run: `& 'D:\soft\Godot_v4.7.2-stable_win64_console.exe' --headless --path . --script tests/map_movement_test.gd` 与 `tests/map_transition_test.gd`
Expected: 两套测试 PASS；无非法落点或重复切图。

**Task 5 中间结果：** `GridActor` 与 `MapManager` 的网格移动、属性碰撞、边界连接、地图加载/淡出与 warp 目标解析已实现；`map_movement_test.gd`、`map_transition_test.gd` 通过。未知命名出生点现在明确拒绝。故事入口替换和完整世界门/连接往返留到 Task 7 与实际地图集成时完成。

## Task 6: 数据驱动事件、NPC 与玩家角色素材

**Files:**
- Create: `scripts/maps/map_events.gd`
- Create: `tests/map_events_test.gd`
- Create: `assets/maps/emerald/characters/`（只包含地图角色/NPC 实际引用资源）
- Modify: `scenes/story/startup.gd`

**Interfaces:**
- Consumes: Task 5 的 `MapManager` / `GridActor`。
- Produces: 地图事件格式：`type` + `cell` + `payload`；事件执行器处理 `dialogue`、`sign`、`warp`、`pickup`、`trigger`、`tall_grass`。

- [x] **Step 1: 编写事件测试**，断言 E 键面对 NPC/牌子触发对话，拾取事件只触发一次，草丛进入触发 encounter zone，warp 写入正确返回点。
- [x] **Step 2: 红阶段未单独保留**；最终事件测试覆盖并通过。

Run: `& 'D:\soft\Godot_v4.7.2-stable_win64_console.exe' --headless --path . --script tests/map_events_test.gd`
Expected: FAIL，事件没有执行器。

- [x] **Step 3: 实现事件执行器**，事件逻辑按数据类型处理，不将地图坐标或文本写进绘制组件；导入并适配实际被引用的 GBA 地图人物精灵，玩家四向图使用专用地图角色资源。
- [x] **Step 4: 运行事件测试**

Run: `& 'D:\soft\Godot_v4.7.2-stable_win64_console.exe' --headless --path . --script tests/map_events_test.gd`
Expected: PASS；事件重复触发和非法 warp 坐标均被拒绝。

## Task 7: 创作并连接 8 张原创可玩地图

**Files:**
- Create: `assets/maps/emerald/maps/{starter_town,route_01,market_town,player_home,lab,center,mart,forest_or_cave}.json`
- Create: `tests/map_world_smoke.gd`
- Create: `tests/map_kenney_archive_test.gd`
- Modify: `scenes/story/startup.gd`
- Archive: `scenes/story/littleroot.gd`、`scenes/story/route101.gd`（连同旧布局脚本保留在 Kenney 归档）
- Archive: `scenes/story/littleroot_map.gd`、`scenes/story/route101_map.gd` 仅在其能协助迁移时留档；运行时不保留引用。

**Interfaces:**
- Consumes: Tasks 4–6 的地图数据、移动和事件接口。
- Produces: `starter_town -> route_01 -> market_town` 主线，`route_01 -> forest_or_cave` 支路；初始镇连接住宅与研究所，功能镇连接宝可梦中心与商店，全部室内有可用出入口。

- [x] **Step 1: 编写世界 smoke 测试**，断言 8 个地图 ID 唯一、每个地图出生点可站立、连接目标存在且可达；四张室内地图的 door/warp 成对；场景包含对话、牌子、拾取物、草丛、动画和至少一个高差/跳跃地形。
- [x] **Step 2: 红阶段未单独保留**；最终世界 smoke 测试通过。

Run: `& 'D:\soft\Godot_v4.7.2-stable_win64_console.exe' --headless --path . --script tests/map_world_smoke.gd`
Expected: FAIL，报告缺少地图 ID 和连接。

- [x] **Step 3: 用已导入的 Emerald tileset 创建原创 8-map 区域 JSON**；根据实际瓦片索引绘制路面过渡、河流/桥梁、林缘/高草、建筑入口、功能室内和探索支路；为 NPC/道具配置数据事件，不复制原版地图布局或剧情。
- [x] **Step 4: 替换旧地图启动入口**，进入原创初始城镇，保留标题/开场以及战斗试玩可返回功能；移除 Kenney runtime 资源引用和旧 TileSet 构建调用。
- [x] **Step 5: 归档旧 Kenney 图集、TileSet、许可/来源、旧镇预览与瓦片预览**，保留相对路径、`.import` 和许可文本；更新 `AGENTS.md` 地图条款，说明 GBA 资源位置、导入方式和 16px 层/碰撞约束。
- [x] **Step 6: 运行世界 smoke 测试与 Kenney 归档测试**

Run: `& 'D:\soft\Godot_v4.7.2-stable_win64_console.exe' --headless --path . --script tests/map_world_smoke.gd` and `tests/map_kenney_archive_test.gd`
Expected: PASS；8 张地图均可达、传送可逆、NPC/事件位置不与出生点冲突，Kenney 文件只存在归档目录。

## Task 8: 地图调试/外部编辑接口与文档

**Files:**
- Create: `scenes/story/map_debug_overlay.gd`
- Create: `tests/map_debug_test.gd`
- Create: `docs/map_resources_audit.md`
- Modify: `docs/未白镇瓦片换装说明.md`（改为新地图系统说明或链接归档）
- Modify: `AGENTS.md`

**Interfaces:**
- Consumes: `MapCatalog`、地图 JSON 和 `DataMap` layer nodes。
- Produces: F3 开关调试；F4 轮换 layer；可查看 grid、坐标、tile/metatile ID、碰撞、事件、warp、NPC 和图层；外部 JSON 导入/导出命令以同 schema 校验。

- [x] **Step 1: 编写 `test_debug_overlay_hidden_by_default` 与 `test_cycles_all_layers`**，断言正常模式辅助元素不可见，切图后 overlay 无残留。
- [x] **Step 2: 红阶段未单独保留**；最终调试测试覆盖并通过。

Run: `& 'D:\soft\Godot_v4.7.2-stable_win64_console.exe' --headless --path . --script tests/map_debug_test.gd`
Expected: FAIL，缺少 overlay 输入映射/状态。

- [x] **Step 3: 实现 overlay 与 JSON 校验导入/导出**；把地图资源来源、commit SHA、尺寸、PNG 格式/透明、palette、帧序、引用和待核字段写入清单，保留源/转换资源边界。
- [x] **Step 4: 更新地图文档和 `AGENTS.md`**，删去“固定 Kenney”规则，说明 GBA 资源工作流、归档路径、最近邻和地图碰撞来源。
- [x] **Step 5: 运行调试测试与文档资源路径核对**

Run: `& 'D:\soft\Godot_v4.7.2-stable_win64_console.exe' --headless --path . --script tests/map_debug_test.gd`
Expected: PASS；默认关闭，切层/切图无节点残留。

## Task 9: 实机试玩、截图、回归和 Windows 导出

**Files:**
- Create: `previews/maps/*.png`
- Modify: `docs/map_resources_audit.md`
- Modify: `build/HoennArenaPlaytest-HitGuard.exe`（覆盖）

- [x] **Step 1: 运行导入和全部地图数据校验**

Run: `& 'D:\soft\Godot_v4.7.2-stable_win64_console.exe' --headless --path . --import`，然后运行 importer、render、movement、transition、event、world 与 debug 测试脚本。
Expected: 全部 PASS；导入错误报告为空或每项待核都附原因。

- [x] **Step 2: 在 Godot 窗口模式打开全部地图并实测渲染**；移动、传送、碰撞和事件由世界/移动用例覆盖。
- [x] **Step 3: 对每张地图与遮挡/动画关键点保存截图**到 `previews/maps/`；修复发现的接缝、透明、索引、移动或传送问题并重跑相关用例。
- [x] **Step 4: 回归现有开场和战斗试玩入口**；开场与战斗入口测试通过；综合 `playtest_smoke.gd` 的战斗断言未通过，结果已列为遗留项。
- [x] **Step 5: 覆盖固定 Windows Playtest 文件并由同路径启动**

Run: `& 'D:\soft\Godot_v4.7.2-stable_win64_console.exe' --headless --path . --export-release "Windows Playtest" build/HoennArenaPlaytest-HitGuard.exe`
Expected: 导出成功，EXE 路径不变；新包可启动并载入全部地图资源。

---

## 执行交接

本计划已于 2026-12-11 完成。地图、导入管线、交互、调试、资源归档、窗口渲染截图和固定 Windows 试玩版均已交付；综合战斗回归 `tests/playtest_smoke.gd` 有未通过断言，已在 [地图系统验收记录](../../emerald_map_system.md) 中列为独立遗留项。项目目录没有 Git 元数据，因此没有 commit 步骤。
