# 绿荫镇对战帐篷：走廊与赛场的 3D 预览

这两张地图只供审查场景模型，不计入故事地图。进入现有的帐篷大厅后按 **F3 → F5 → F3** 看走廊，再按一次相同组合看赛场。预览中仍可正常走动。重复组合可退出至下一张常规调试地图；也可从菜单读取原存档。预览的保存操作不会覆盖故事存档。

- 走廊（5×8）沿用大厅的双扇玻璃门、引导员和墙体配色，沿用 `Building__BattleTent`。底部地垫从原图像素 x=24 到 55，中央对齐第 2 格中心，并非整格起点。
- 赛场（13×9）沿用 `General__BattleTent`。比赛垫在 (3,3) 起占 8×5 格，外沿为分层圆角，中心线和同心圈使用原图；右上角保留内凹出场通道。草簇使用 101 号公路的八叶模型和赛场自己的叶色，三处花簇各三朵。赛场采用固定镜头。
- 两处数据由同名 `source_maps/VerdanturfTown_BattleTent*.json` 通过 `map_json_bridge.gd` 校验后写入 `maps/verdanturf_battle_tent_{corridor,room}.json`。两份副本保留全部源格的 raw 值、图块、原引导员、朝向和图集；设为 `playable=false`、`debug_preview=true`。原赛场为脚本演出，不支持自由行走，故其墙壁没有普通碰撞；仅在预览副本中，前两行（y=0、1）设为不可走，避免穿墙。保留两个动态演员槽位的来源记录，但不实例化替身或虚构对手。无额外物理碰撞体。
- 原项目在 `third_party/pokeemerald_source/data/maps/` 下，帐篷大厅、走廊和赛场的 `scripts.inc` 分别给出了前往走廊 (2,7)、赛场 (6,5) 与返回大厅 (6,6) 的脚本。剧情需要选队、存档、对手和挑战状态；不添加常驻传送门，也不虚构赛事。调试预览采用前两个原脚本落点，真实大厅和接待员行为不变。

## 验证

```sh
godot --headless --path . --script tests/verdanturf_tent_preview_test.gd
```

切换至图形环境，去掉 `--headless` 并在命令末尾加 `-- <已存在的截图目录>`，可从实际故事模式生成 Corridor.png 与 BattleRoom.png。仅在新建的隔离空白用户目录中设置 `TENT_EMPTY_PROFILE_TEST=1`，可同时检查两次预览保存后大厅存档的 SHA-256 及读档落点。
