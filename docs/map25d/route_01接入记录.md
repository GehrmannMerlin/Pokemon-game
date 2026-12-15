# 101 公路（route_01）2.5D 接入记录

2026-12-15 · Godot 4.7.2 / Compatibility · 以未白镇为样板的数据驱动延伸

[返回接力首页](../地图2.5D化设计与接力.md) · [室外与树木](室外与树木.md) · [接入与验收](接入与验收.md)

![101公路 2.5D 中心机位](figures/route_01_center.png)

## 接入表

| 记录项 | 本次内容 |
| --- | --- |
| 地图 ID / 相邻地图 / 室内外 / 楼层 / 尺寸 | `route_01`（101公路）；北接 `market_town`，南接 `starter_town`；室外道路；无楼层；20×20 |
| 源 tileset / atlas_files / 运行时 JSON / 原始俯视截图 | `gTileset_General` + `gTileset_Petalburg`；`tilesets/General__Petalburg/{ground,behind_entities,foreground}.png`；`assets/maps/emerald/maps/route_01.json`；[原版俯视预览](../../previews/maps/emerald_route_01.png)、[同角色格 2D](figures/route_01_original_2d.png) |
| 复用的视图类 / 新增的文件 / 影响其他地图的共享改动 | 继承 `res://scenes/story/sunlit_town.gd`；新增 `scenes/story/route_01.gd`（及 Godot 生成的 `.uid`），旧 `route_grass_cover.gdshader` 已删除；`scripts/maps/map_manager.gd` 增加 `route_01` 精确分支和 2.5D 视图交接时的上一帧保持。未改 `sunlit_town.gd`、`interior_base.gd`、`lab_interior.gd`、`home_interior.gd`、`pixel_actor_3d.gd` 和角色素材 |
| 物件名 | 树：地图内 37 个 2×2 图块，边界外 551 个实例，共 588 棵；原画像素为 468/469 与 476–487 组成的 32×32（部分树另有 454/455、462/463 树梢）。锚格为 2×2 块左上格，阻挡为块内四格，头顶覆盖为 2×2 格及上方树梢。遮挡用共享树冠 billboard、实体树干、独立投影与 `leaf_billboard.gdshader` 对树后角色局部镂空 |
| 物件名 | 路牌：原画 metatile 3，锚格 (5,9)，该格阻挡，使用 `_sign` 的牌面、双腿、脚座、顶盖；交互仍读 JSON 的 `background_0` |
| 物件名 | 高草：原画 metatile 13，共 77 格。保留原图平面底纹作为根层，再为每格立一个由同一格原画去底色像素构成的草簇 billboard（宽 1.0、高 0.72、向镜头前移 0.22 格，按格哈希微调宽高）。草簇复用 `leaf_billboard.gdshader` 的面向镜头基向量，使用独立材质并把 `player_xz` 放到远处以关闭树冠淡出；人物不再裁切网格，由前方草簇按真实深度遮住下半身 |
| 物件名 | 单向土坎：metatile 110/135/142/213/214，分别位于 y=6 的 x=6–10、y=7 的 x=2–6、y=13 的 x=8–11；每格阻挡，`MB_JUMP_SOUTH` 只允许由北向南跳下。原画下半部的 8 行折成两层：第 8–9 行作高度 0.42 的顶沿（Z 从 `y+0.48` 到 `y+0.64`），第 10–15 行作 `z=y+0.64` 的垂直立面（高度 0.42 到 0）。拐角 (6,7) 仍是原数据的 `MB_JUMP_SOUTHEAST`，沿用现有 `GridActor` 对斜向跳坎的处理，不新增移动规则 |
| 触发格 / 事件 / 目标 / 到达 / 返程 | 无 `warp_events`。南侧连接：route_01 (10,19) 向下 → `starter_town` (10,0)；从 (10,0) 向上回 route_01 (10,19)。北侧连接：route_01 (9,0) 向上 → `market_town` (9,19)；从 (9,19) 向下回 route_01 (9,0)。两处都实际走通并验证了目标格合法 |
| 地图交接 / 过渡 | 新挂载的 SubViewport 首帧尚未绘制时，原生 2D 地图会露出 1 帧，形成接缝闪帧。`MapManager._sync_town` 在旧 3D 视图移除前把上一帧画面存成快照，放在 HUD 下方、3D 上方的 `MapViewHold` 层，保持 1 帧；新视图首帧渲染后隐藏快照。只在旧/新至少一侧使用 2.5D 时启用，headless 下仍是纯 2D 逻辑。固定 60fps 逐帧抓取验证了未白镇↔101公路、古玫镇↔101公路四处接缝，切换帧不再出现意外的原生 2D 画面 |
| 交互 | 路牌 `background_0`：在 (5,10) 面向北按 E，显示“101公路”。少年 `npc_0`：在 (16,9) 面向北按 E，显示“这里是101公路，慢慢探索周围吧。”，对话结束正常关闭 |
| 家具格 / 姿势 | 无；本图没有室内、座椅、床或 `hold_pose` 交互 |
| 相机 / 光照 | FOV 28°、X −44°、距离 29.9；注视 `(玩家 X, 0, min(玩家 Z − 0.75, 18.6))`。北端不设限位，南端限位避免过多林带占屏。光照继承室外的 #d6e3ff 环境光 0.82、#fff1d4 主光 0.22、方向光旋转 (−50°,−112°,0°)、阴影距离 42、bias 0.12 |
| 地图数据变化 / 校验 | 无。没有生成或改写 `route_01.json`，没有走 JSON 桥接；本次未改任何 `assets/maps/emerald/` 文件 |
| 静态合成范围 | DataMap 实测 `route_01` 的动画瓦片实例为 0，`ground_detail` 为空；`animation_refs` 中的花、水面等动画没有被本图网格使用。2.5D 静态合成与 2D 原生地图内容一致，不需要动态层同步 |
| 原图与实机对照 | [2D 原图](figures/route_01_original_2d.png)、[2.5D 中心机位](figures/route_01_center.png)、[南入口](figures/route_01_south.png)、[北入口](figures/route_01_north.png)、[高草前旧/新对照](figures/route_01_grass_compare.png)、[高草](figures/route_01_grass.png)、[跳坎](figures/route_01_jump.png)、[落在土坎上](figures/route_01_on_ledge.png)、[树冠镂空](figures/route_01_canopy_fade.png)、[路牌对话](figures/route_01_sign_dialogue.png) |
| 接缝诊断 | [切换帧对照](figures/route_01_transition_compare.png)：修复前同一位置会露出原生 2D；修复后切换帧保持旧 3D 画面，下一帧进入新地图 3D |
| 诊断视角 | [侧转 90°](figures/route_01_side_90.png)。仅用于检查树冠、草簇与土坎厚度，冻结/旋转了诊断相机；游戏输入不提供自由旋转，不作为正常镜头验收 |
| 未覆盖 / 已知边界 | ① 未从标题菜单开始做完整剧情步行通关；已用 `story_opening_smoke.gd` 验证标题、开场、双主角、进入世界和战斗入口。② `tests/map_world_smoke.gd` 仍按“12 张地图、南侧树墙完整、旧四扇门”的旧状态断言，本次未修该测试也未改地图数据。③ 树梢格 454/455、462/463 在原数据里也带 `MB_TALL_GRASS` 行为；3D 草簇只生成在可见高草 metatile 13 上，2D 原生视图仍由 `GridActor` 的草沿遮罩处理。④ JSON 中的 `npc_1`（小田卷博士，9,13）与 `npc_3`（蛇纹熊，10,13）站在 `MB_JUMP_SOUTH` 阻挡格上，现有 `MapManager` 落点检查在 2D 和 2.5D 下都不生成它们，本次未改 NPC 或地图数据。 |
| 试玩版路径与启动结果 | 2026-12-15 13:13 通过 `Windows Playtest` 预设覆盖 `build/HoennArenaPlaytest-HitGuard.exe`（365,447,576 字节）。导出日志确认包含 `route_01.gdc`、`leaf_billboard.gdshader` 和 `assets/maps/emerald/maps/route_01.json`，不再包含已删除的草沿裁切 shader；以 `--headless --quit-after 30 --log-file user://map25d_startup.log` 启动退出码 0，日志无脚本、资源或着色器错误。该启动检查只覆盖启动；本记录里的地图走查和画面结论来自导出前的 Godot 4.7.2 编辑器运行时 |

## 本次重点改动

![高草改造前后对照](figures/route_01_grass_compare.png)

### 高草：由裁切人物改为立起草簇

旧实现把 2D 的 5.5px 草沿移植到人物网格上，人物脚部像素被丢去后露出地面，形成“下半身变空白”的观感，而且草丛仍只是平面贴图。本次删除了 `route_grass_cover.gdshader` 与对应的人物材质覆盖，改为：

- 每格高草的平面原画继续绘制，作为草根与地面衔接层。
- 从原图 metatile 13 的去底色贴图生成一张 1.0×0.72 的草簇网格，共 77 个实例合并为一个 `MultiMeshInstance3D`。草簇根点落在 `(格 X+0.5, 0, 格 Y+0.72)`，并用格坐标哈希在宽度 ±3%、高度 ±8% 范围内轻微变化。
- 草簇与树冠共用 `leaf_billboard.gdshader` 的面向相机基向量和剪切；另建材质并把 `player_xz` 放到远处，关闭树冠的局部镂空。草簇不掉像素、不裁人物，遮挡完全由深度测试产生。人物走入、走出高草时仍使用父类创建的同一套 3D 人物网格和步态。
- 角色脚部的独立接触阴影保留；角色网格不再出现材质切换或空白断层。原生 2D 视图仍使用原项目的 `grass_cover.gdshader`，不受本次 3D 改动影响。

### 土坎：顶沿 + 垂直立面

旧斜率版本只有一段薄斜面；现在把土坎原画下半部拆为顶沿（像素行 8–9）与立面（像素行 10–15）：顶沿水平放置在高度 0.42、Z 为 `y+0.48` 到 `y+0.64`；立面在 `z=y+0.64` 从高度 0.42 落到 0。土坎现在有明确的亮顶、暗立面和投影，跳跃时仍与 `GridActor` 的碰撞/方向逻辑共用同一份数据。落地格 (8,6) 也能看到角色站在土坎上表面。

### 地图交接：用上一帧保持消除 2D 闪帧

[切换帧对照](figures/route_01_transition_compare.png)

原来的 `_sync_town` 在 `map_changed` 时同步移除旧视图并添加新视图；新 `SubViewport` 在第一帧还没有可显示结果，底层会露出 1 帧原生 2D 地图。画面从 3D 瞬间变成平面树/纸牌人物，再回到 3D，形成用户看到的闪烁。

本次在 `MapManager` 增加通用交接层：交换视图前把上一帧画面读入快照，置于 `CanvasLayer.layer=5` 并立即显示，一帧后新视图已提交首帧再隐藏。只有旧、新至少一侧是 2.5D 时触发，且无窗口模式不创建任何视图。快照不会改变地图、玩家或事件状态；它只负责视觉交接。

- 修复前抓帧：`旧地图3D → 同一帧原生2D → 新地图3D`。
- 修复后抓帧：`动画3D → 同一帧保持旧3D → 新地图3D`。
- 固定 60fps 的四处连接抓帧（`starter_town→route_01`、`route_01→starter_town`、`market_town→route_01`、`route_01→market_town`）均没有意外的原生 2D 闪帧。

## 实测

运行环境：Godot 4.7.2 / Compatibility，896×640 窗口，显卡 GL 渲染。

```powershell
$godot = 'D:\soft\Godot_v4.7.2-stable_win64_console.exe'
& $godot --headless --path . --check-only --script res://scenes/story/route_01.gd
& $godot --headless --path . --script res://tests/map_transition_test.gd
& $godot --headless --path . --script res://tests/map_render_test.gd
& $godot --headless --path . --script res://tests/map_movement_test.gd
& $godot --headless --path . --script res://tests/map_events_test.gd
& $godot --headless --path . --script res://tests/map_debug_test.gd
& $godot --headless --path . --script res://tests/story_opening_smoke.gd
& $godot --headless --path . --export-release "Windows Playtest" "build/HoennArenaPlaytest-HitGuard.exe"
```

结果：

- 上述脚本检查与导出全部退出码 0。`map_transition_test.gd` 打印 `missing_spawn` 警告的负例，最终仍为通过。
- 以主场景 `res://scenes/story/startup.tscn` 实窗启动 120 帧后退出码 0，日志没有脚本、资源或着色器错误；标题、开场、双主角与战斗入口由 `story_opening_smoke.gd` 覆盖。
- 图形探针打开六张未白镇样板图与 `route_01`，均存在 2.5D 视图并成功保存 PNG；未白镇、研究所和四个住宅的共享类未改动。
- 101公路实机走查（窗口模式，真实输入动作/按键注入，共 59 项断言全部通过）覆盖：
  - 高草批次为 77 个实例，角色在 (3,4)、(3,5) 高草内和离开后的 (5,5)，`material_override` 始终为空，人物网格没有被裁切；新草簇由前方深度自然遮住下半身。
  - (8,5) 向南跳上土坎格 (8,6) 再走到 (8,7)，从下方朝北被土坎挡住；手动推进到跳跃最高点时离地 8px，土坎不阻挡。新顶沿/立面与跳跃动作同时可见。
  - 南入口 (10,18) 的打开与上下行走；两次向下走到 (10,19) 后穿到 `starter_town` (10,0)，再向上回到 `route_01` (10,19)。返回后旧视图已释放、只保留一个 `SubViewport`，5 个角色重建且不重复。
  - 北入口 (9,0) 向上进入 2D `market_town` (9,19)，再向下返回 `route_01` (9,0)；2D 地图中不残留 `SubViewport`，返回后恢复 2.5D 视图。
  - 从 (10,10) 开启 F3：3D 层隐藏、原生 2D 与调试叠层显示；F4 切到 Ground 图层；再按 F3 恢复 3D。F3 开启时 F5 切换到 `route_102`，`route_01` 视图被释放，随后 F3 关闭调试。
  - (2,8) 的树冠后方站位触发 `leaf_billboard.gdshader` 的局部镂空；`leaves` 的 `player_xz` 同步为 (2.5,8.5)。
  - 路牌与 NPC 对话由 E 键打开和关闭；对话文本、关闭流程与 HUD 都正常。
  - 连续 3 次 `route_01 → route_102 → route_01` 往返，每次 2D 地图无 `SubViewport`，进入 `route_01` 后仅一个 2.5D 视图、一个 `SubViewport` 和一个草簇批次，角色数保持 5。
- `tests/map_world_smoke.gd` 失败：脚本仍断言只有 12 张可玩地图、未白镇南侧两行必须全是树、以及旧门位置；当前工程为 67 张地图且南侧树墙在前序 2.5D 阶段按需求移除。该失败与本次新增分支无关，本次未修改测试或地图数据。
- `build/HoennArenaPlaytest-HitGuard.exe` 已由 `Windows Playtest` 覆盖导出（365,447,576 字节），启动检查退出码 0；导出包内的地图与交互未单独复跑，地图走查和画面结论以编辑器运行时为准。
