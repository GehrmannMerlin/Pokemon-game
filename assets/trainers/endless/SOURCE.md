# 无尽挑战 NPC 立绘来源

本目录的运行时目录 [npcs.json](npcs.json) 由 [build_endless_trainer_catalog.py](../../../scripts/tools/build_endless_trainer_catalog.py) 生成。

- 既有 86 套动画对手直接引用 `assets/trainers/entrance/opponents/` 与 `assets/trainers/entrance/trainers.json`，未复制、未改动。
- 新增 96 张静态 NPC 立绘来自 [历代训练家资源归档](../../../美术资源归档/历代训练家/README.md) 的 `立绘` 目录。归档内 `角色配对.csv` 记录人物 ID、中文名、定位与来源；逐文件路径与 SHA-256 记录在该目录的 `来源与尺寸.csv`。
- 新增文件保存在 `portraits/<人物ID>.png`：优先使用 64×64/80×80 单帧；芽米取自宽条中的完整正面动画帧。9 张纯色不透明底的运行时副本按四角连通色去底；归档源文件保持只读原样。
- 因无正面立绘或色板损坏而未收入：老人、宝可梦大叔、阿杏、暗之三位一体。最终合并目录为 182 套素材、179 个独立人物，名称去重映射见生成脚本与 `npcs.json`。

归档 README 已注明：保留原始 PNG，公开下载不等于取得再发行许可；对外发布前需逐项核对上游授权和署名要求。来源包括 Eevee Expo 1667 原包、Pokabbie 的 Emerald Rogue、pret 系列仓库、Wilds、Pokémon Showdown 与 Bulbagarden Archives 等，具体逐文件见归档的 `来源与尺寸.csv`。
