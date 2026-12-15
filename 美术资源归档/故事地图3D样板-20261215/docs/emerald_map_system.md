# 绿宝石地图系统

当前故事地图使用 Godot 4 原生 `TileMapLayer` 绘制，读取由《宝可梦 绿宝石》反编译数据转换出的 16×16 Metatile 地图。Kenney Tiny Town/Farm 不再进入运行时；旧瓦片、许可、预览与旧绘制脚本保存在 `美术资源归档/旧Kenney地图资源/`。

2026-12-15 起，故事地图的默认画面改为二渲三：逻辑仍通过 `TileMapLayer`、`DataMap`、`GridActor` 和 `MapManager` 运行，可见地形被渲染到 3D 倾斜地面，树木、房屋、草丛等从原图块切成竖直立牌。实现、切图规则和限制见 [故事地图二渲三](./故事地图二渲三.md)。

## 地图清单与连接

### 室外与道路

| 地图 ID | 尺寸 | 用途 | 连接 |
| --- | ---: | --- | --- |
| `starter_town` | 20×20 | 未白镇 | 北接101公路，南面为树墙，住宅与研究所可进入 |
| `route_01` | 20×20 | 101公路 | 南接未白镇，北接古玫镇 |
| `market_town` | 20×20 | 古玫镇 | 南接101公路，西接102公路，北接103公路 |
| `route_102` | 50×20 | 102公路 | 东接古玫镇，西接橙华市 |
| `route_103` | 80×22 | 103公路 | 南接古玫镇 |
| `petalburg_city` | 30×30 | 橙华市 | 东接102公路，西接104公路 |
| `route_104` | 40×80 | 104公路 | 东接橙华市，北接卡那兹市，林口传送到橙华森林 |
| `forest_or_cave` | 48×44 | 橙华森林 | 入口与出口经原版门口传送返回104公路 |
| `rustboro_city` | 40×60 | 卡那兹市 | 南接104公路，东接116公路 |
| `route_116` | 100×20 | 116公路 | 西接卡那兹市，东侧洞口连接卡绿隧道，南接哈吉镇 |
| `rusturf_tunnel` | 36×24 | 卡绿隧道 | 两端分别连接116公路与哈吉镇 |
| `verdanturf_town` | 20×20 | 哈吉镇 | 北接116公路，东接117公路 |
| `route_117` | 60×20 | 117公路 | 西接哈吉镇，东接紫堇市 |
| `mauville_city` | 40×20 | 紫堇市 | 西接117公路 |

### 室内地图

| 区域 | 已接入地图 |
| --- | --- |
| 未白镇 | `player_home`、`player_home_2f`、`may_house`、`may_house_2f`、`lab` |
| 古玫镇 | `center`、`oldale_center_2f`、`mart`、`oldale_house_1`、`oldale_house_2` |
| 橙华市 | `petalburg_center`、`petalburg_center_2f`、`petalburg_mart`、`petalburg_gym`、两间民宅、小胜之家 |
| 104公路 | 哈奇老人之家、花店 |
| 卡那兹市 | 宝可梦中心及2F、商店、道馆、训练家学校、得文公司1–3F、砍树叔叔之家、三间民宅、公寓A两层、公寓B三层 |
| 116公路 | 隧道工人休息处 |
| 哈吉镇 | 宝可梦中心及2F、商店、对战帐篷大厅、亲密度评价师之家、小田家、两间民宅 |
| 117公路 | 宝可梦寄放屋 |
| 紫堇市 | 宝可梦中心及2F、商店、道馆、自行车店、游戏厅、两间民宅 |

当前包含14张室外／道路地图和53张室内地图。地图网格、图块、NPC、路牌、室内外门口及楼层门口以本地 Emerald 源码转换数据为准；地图 ID 与源地图 ID 的映射集中在 `scripts/tools/build_emerald_world.gd`。未白镇南侧树墙和故事对白仍由项目补充，野外遭遇读取上游 `src/data/wild_encounters.json`。原作对战帐篷走廊和对战房间由战斗脚本单独调度，当前故事地图没有把它们伪装成可自由进出的门。

门口、树林入口和镇间道路均由地图 JSON 中的原版连接或传送事件驱动。出入口保存目标地图、原版目标门口编号、到达坐标、朝向和触发格；室内退场回到各自门廊，楼层之间也可往返。

## 数据与渲染

- 上游快照：`third_party/pokeemerald_source/`。审计清单、源版本、资源用途和二进制解析结果见[地图资源审计](./map_resources_audit.md)。
- 转换后的原版地图样本：`assets/maps/emerald/source_maps/`；原创可玩地图：`assets/maps/emerald/maps/`；复用 TileSet、图集、调色板和动画帧：`assets/maps/emerald/tilesets/`。
- 原版底层 Tile 为 8×8 像素。转换器先解析两个图块集、16 色调色板和 8 个 Tile 组成的 16×16 Metatile，再应用翻转、图层、行为、海拔与碰撞属性；不是把原始图集直接切成 16×16。
- `MapCatalog` 校验地图 JSON 和资源引用；`DataMap` 建立 `Ground`、`GroundDetail`、`Props`、`Entities`、`Foreground`、`Animated` 六个 `TileMapLayer`/实体层；所有地图瓦片最近邻采样、物理碰撞关闭。
- `GridActor` 根据行为、碰撞、海拔、NPC 占格和方向性跳崖判定移动。水面不能出生或步行进入；动画仍使用共享脚底锚点与 128×128 行走素材。
- `MapManager` 按连接方向与偏移拼接相邻地图，镜头始终跟随玩家居中。跨界沿用普通走跑步长，落脚后更新逻辑网格。房门和森林入口直接切换区域，取消黑屏。可玩范围外平铺边界瓦片，不增加逻辑通行格。`MapEvents` 按 JSON 处理对话、路牌、拾取物、剧情触发、高草区域和传送。
- 画面由 `scenes/story/map_perspective.gd` 二渲三呈现：1024×1024 的 `SubViewport` 渲染玩家周围地图，3D 摄像机跟随玩家；`DataMap` 中的树木、房屋、招牌和独立家具由 `scripts/tools/build_map_object_billboards.py` 切成竖直立牌，高草使用草叶立牌，角色使用 128×128 图集的 3D 立牌。详细结构、生成数据和限制见 [故事地图二渲三](./故事地图二渲三.md)。

### 遮挡规则

- 玩家和 NPC 共用脚底锚点。前景图块按下沿与角色脚底排序，树冠、屋檐及柜台只遮住处于后方且实际重叠的部分。普通地面和低矮装饰保留在角色下层。
- 普通高草沿草尖遮住脚底上方约 4～6 像素，所有草类最多遮 7 像素。遮挡随走跑进度和跳跃高度变化，不修改碰撞、遭遇和移动逻辑。

## 资源转换和地图编辑

在项目根目录运行：

```powershell
godot --headless --path . --script res://scripts/tools/audit_pokeemerald_maps.gd -- --source third_party/pokeemerald_source --output assets/maps/emerald
$mapList = (Get-Content -Raw assets/maps/emerald/import_report.json | ConvertFrom-Json).requested_maps -join ","
godot --headless --path . --script res://scripts/tools/import_pokeemerald_maps.gd -- --source third_party/pokeemerald_source --output assets/maps/emerald --map-output source_maps --maps $mapList
godot --headless --path . --script res://scripts/tools/build_emerald_world.gd -- --output .godot/emerald_stage
foreach ($map in Get-ChildItem .godot/emerald_stage -File -Filter *.json) {
    godot --headless --path . --script res://scripts/tools/map_json_bridge.gd -- --import $map.FullName --output assets/maps/emerald/maps
    if ($LASTEXITCODE) { throw $map.Name }
}
$objects = @(Get-ChildItem assets/maps/emerald/source_maps -File -Filter *.json | ForEach-Object { (Get-Content -Raw $_.FullName | ConvertFrom-Json).npc_events | ForEach-Object { $_.graphics_id } } | Where-Object { $_ -and $_ -notmatch '^OBJ_EVENT_GFX_VAR_' -and $_ -notin @('OBJ_EVENT_GFX_TRUCK') } | Sort-Object -Unique) -join ","
godot --headless --path . --script res://scripts/tools/import_pokeemerald_object_events.gd -- --source third_party/pokeemerald_source --output assets/maps/emerald --objects $objects
python scripts/tools/build_map_object_billboards.py
```

审计与导入可重复执行，生成报告和错误清单；输入只从上游快照读取。原创地图可用任意外部地图编辑器编辑标准 JSON，再验证后导入：

```powershell
godot --headless --path . --script res://scripts/tools/map_json_bridge.gd -- --export starter_town --output D:/temp/starter_town.json
godot --headless --path . --script res://scripts/tools/map_json_bridge.gd -- --import D:/temp/starter_town.json --output assets/maps/emerald/maps
```

导出和导入都检查唯一 ID、地图网格、16×16 尺寸和 TileSet 引用；导入不会覆盖上游文件。完成 JSON 编辑后运行 `tests/map_world_smoke.gd` 检查传送和坐标。

Windows 发布预设会包含当前67张可玩地图、人物素材和运行所需 TileSet，排除 `source_maps/`、测试、文档、预览及旧 Kenney 归档。

## 游戏控制与调试

- `WASD` 或方向键移动；`Shift` 跑步；`E` 对话、阅读或互动；`Esc` 返回故事菜单。
- `F3` 显示/隐藏网格、Metatile ID、碰撞、NPC、事件、传送和遭遇格；`F4` 逐层检查渲染；`F5` 快速切换可玩地图。
- 截取真实游戏视口：以窗口模式运行 `godot --path . --script res://scripts/tools/capture_emerald_world.gd`，图片写入 `previews/maps/`。

## 已知边界

- `graphics/pokemon/` 资源完成审计，但当前故事地图只加载玩家和 NPC 行走图；跟随宝可梦、天气昼夜、NPC 寻路与独立野生战斗入口尚未接入。
- 高草区域保存遭遇数据并发出进入区域信号，战斗如何消费该信号仍由后续故事/遭遇系统接入。
- 上游少数 Metatile 引用指向原始数据未提供像素的预留 Tile 槽，转换器保留 ID 并透明显示，具体记录见审计报告。
- 个别原作地图事件使用 `OBJ_EVENT_GFX_VAR_0` 至 `OBJ_EVENT_GFX_VAR_B` 动态图形占位；实际外观由原作剧情状态决定，静态地图数据暂不推断其外观。
- 二渲三的物体是从俯视图块切出的竖直纸片，不是重建的 3D 模型；高草和物体动画只取首帧，室内墙体、柜台和家具会立起来，但地板和不参与碰撞的装饰仍贴在倾斜地面上。地图边界和紧邻镜头的巨大树墙/岩壁可能遮挡较多画面。详见 [故事地图二渲三](./故事地图二渲三.md#已知边界)。

## 验收记录（2026-12-11）

- 源审计报告覆盖 6,923 个文件、2,545 张 PNG、518 张地图，透明素材 1,677 张；本地源样本和 TileSet 导入检查通过。
- `map_resource_audit_test.gd`、`pokeemerald_importer_test.gd`、`pokeemerald_sample_map_test.gd`、`map_events_test.gd`、`map_movement_test.gd`、`map_render_test.gd`、`map_transition_test.gd`、`map_debug_test.gd`、`map_world_smoke.gd`、`map_kenney_archive_test.gd`、`story_opening_smoke.gd` 均通过。原版 20×20 未白镇样本通过原生 TileMapLayer 渲染；12 张可玩地图、4 个室内门、六条地图连接和森林入口均可加载/往返；路线湖面不会被认作玩家出生地。
- 以 Godot 窗口渲染器实际打开地图并保存截图到 `previews/maps/`，包含原版样本、十二张可玩地图和森林全图。动态水面帧、角色层级、最近邻像素与室内外遮挡已在运行画面检查。
- `build/HoennArenaPlaytest-HitGuard.exe` 已由 `Windows Playtest` 预设覆盖；包内包含 `starter_town.json`，不包含 Kenney TileSet；导出的 EXE 使用 `--headless --quit-after 120` 启动并正常退出。`story_opening_smoke.gd` 确认标题/开场/角色选择/进入世界/战斗入口流程正常。
- **未通过的既有战斗回归：** `tests/playtest_smoke.gd` 在战斗招式伤害、面板公式、冲刺/受击及远程索敌断言上返回非零。该脚本不是地图测试，本次未改战斗实现；因此本次只能确认故事入口和战斗入口未断，完整战斗回归仍需单独排查。

## 地图扩展记录（2026-12-13）

- 从本地 Emerald 源码导入69张原版地图及其 TileSet、动画和对象图形；可玩地图构建器接入14张室外／道路地图和53张室内地图，范围从未白镇延伸到紫堇市。
- 保留原版道路连接与202个室内外传送事件；卡那兹市、116号道路、卡绿隧道、哈吉镇、117号道路、紫堇市及沿线住宅、道馆、商店、公司、学校、寄放屋和楼层都映射到可玩地图 ID。
- 67张标准化地图均通过 `map_json_bridge.gd` 与 `MapCatalog.validate_map_data()` 导入；传送目标和目标门口编号均能对应到已接入地图。
- 绿宝石地图对象图形索引新增83种源素材，含 NPC、道具球和莓果树；玩家男女主角行走素材沿用同一转换流程。
- 本次未运行 `tests/` 下的测试脚本。未移植的原作剧情脚本继续以项目对白或地图事件占位方式呈现。

## 二渲三验收（2026-12-15）

- `scripts/tools/build_map_object_billboards.py` 为全部 67 张可玩地图生成物体切图和元数据；室外地图的树木、房屋、招牌、岩壁等和室内地图的墙体、柜台、家具等都会生成竖直立牌，不参与碰撞的地板与装饰留在平面。
- `story_map_perspective_test.gd` 通过：3D 摄像机、地图预览层、原 2D 图层隐藏、物体立牌、角色立牌与阴影、跟随镜头、F3 调试叠层、室内切换和高草立牌均已覆盖。
- 地图逻辑回归本轮复跑：`map_render_test.gd`、`map_movement_test.gd`、`map_transition_test.gd`、`map_events_test.gd`、`map_debug_test.gd`、`pokeemerald_sample_map_test.gd`、`pokeemerald_importer_test.gd`、`map_resource_audit_test.gd`、`map_kenney_archive_test.gd`、`story_opening_smoke.gd` 全部通过。`map_debug_test.gd` 的 F5 预期已改为从 `MapCatalog.list_map_ids()` 读取下一张地图，不再固定为旧十二张地图时的 `center`。
- 已知未通过：`map_world_smoke.gd` 仍按旧十二张地图、旧门口配对和旧 NPC 对白检查当前 67 张地图，返回 79 条既有数据期望错误；本轮未改该旧测试或地图数据。
