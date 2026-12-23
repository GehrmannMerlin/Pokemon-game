# 场边训练家行走图来源

本目录的 [map_sprites.json](map_sprites.json) 与 `sprites/*.png` 由 [build_battle_field_trainer_catalog.py](../../../scripts/tools/build_battle_field_trainer_catalog.py) 从只读归档生成。

- 源目录：`美术资源归档/历代训练家/`。每人的首选地图图集由归档的 `图册预览选图.csv` 指定，逐文件原始来源与 SHA-256 见 `来源与尺寸.csv`。
- 共 180 位：`assets/trainers/endless/npcs.json` 的 179 位 NPC 与玩家 `佑树`（`brendan`）。旧 86 套登场动画对手的名字也全部包含。
- 运行时副本只取朝左的侧身待机单帧（16×32 或 32×32），保留原始像素；部分 PNG 的不透明纯色底在运行时副本中按边框连通色去掉，归档原图未改。
- 仅用于战斗场边普通站立状态。登场横幅、特写、换人演出与牵绊变身过场仍使用 `assets/trainers/entrance/` 的原立绘。
- 归档 README 的授权提示同样适用：公开下载不等于取得再发行许可，对外发布前需逐项核对上游署名与授权要求。
