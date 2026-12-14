# SpriteCollab 初代进化链后续形态素材归档

素材按全国图鉴号单独存放：`<图鉴号>/sprite/` 保存该物种原始动作图集、动画定义、偏移、影子和原作者记录；`<图鉴号>/portrait/` 保存原始立绘和立绘作者记录。包含源仓库中该图鉴号目录下的所有变体子目录。

来源：[PMDCollab Sprite Repository](https://sprites.pmdcollab.org/) · [SpriteCollab GitHub 仓库](https://github.com/PMDCollab/SpriteCollab/tree/1fb4c043e20511a6bd863ffe8b88cff59c744ebb)。本次固定到提交 `1fb4c043e20511a6bd863ffe8b88cff59c744ebb`。原始许可文本随仓库副本保存在 `LICENSE.md` 与 `license_history/`；逐素材作者和许可标记见每只精灵的 `sprite/credits.txt`、`portrait/credits.txt`。素材许可因贡献者与文件而异，使用前请同时查看对应 credits 和许可记录。

游戏内转换后的 128×128 动画图集位于 `assets/pokemon/sprites/evolutions/<图鉴号>/`，立绘位于 `assets/pokemon/portraits/<图鉴号>.png`，角色索引位于 `assets/pokemon/data/evolution_animations.gd`。图集共用脚底锚点 `(64,83)`。转换由 `scripts/tools/import_starter_animations.py --evolutions` 生成。

导入器按功能选择最接近的现成动作；同一源动作可供多个战斗动作角色播放。没有独立受击／跳跃／远程动画时会按映射表复用站姿、走路或挥击。因此该表记录实际使用的源动作名，避免把复用动作误当成独立原作动画。

## 图鉴号

[0169](./0169/)、[0182](./0182/)、[0186](./0186/)、[0196](./0196/)、[0197](./0197/)、[0199](./0199/)、[0208](./0208/)、[0212](./0212/)、[0230](./0230/)、[0233](./0233/)、[0242](./0242/)、[0462](./0462/)、[0463](./0463/)、[0464](./0464/)、[0465](./0465/)、[0466](./0466/)、[0467](./0467/)、[0470](./0470/)、[0471](./0471/)、[0474](./0474/)、[0700](./0700/)、[0863](./0863/)、[0865](./0865/)、[0900](./0900/)、[0979](./0979/)

## 动作映射

每格为实际 SpriteCollab 源动作；`—` 表示该物种不配置飞行动作。

### 位移与状态

| 图鉴号 | 待机 | 行走 | 跳跃 | 飞行 | 受击 | 倒地 | 闪避 |
| --- | --- | --- | --- | --- | --- | --- | --- |
| 0169 | Idle | Walk | Hop | Hop | Hurt | Sleep | Rotate |
| 0182 | Idle | Walk | Hop | — | Hurt | Sleep | Rotate |
| 0186 | Idle | Walk | Hop | — | Hurt | Sleep | Rotate |
| 0196 | Idle | Walk | Hop | — | Hurt | Sleep | Rotate |
| 0197 | Idle | Walk | Hop | — | Hurt | Faint | Rotate |
| 0199 | Idle | Walk | Hop | — | Hurt | Sleep | Rotate |
| 0208 | Idle | Walk | Hop | — | Hurt | Sleep | Rotate |
| 0212 | Idle | Walk | Hop | — | Hurt | Sleep | Rotate |
| 0230 | Idle | Walk | Hop | — | Hurt | Sleep | Rotate |
| 0233 | Idle | Walk | Hop | — | Hurt | Sleep | Rotate |
| 0242 | Idle | Walk | Hop | — | Hurt | Sleep | Rotate |
| 0462 | Idle | Walk | Hop | Hop | Hurt | Sleep | Rotate |
| 0463 | Idle | Walk | Hop | — | Hurt | Sleep | Rotate |
| 0464 | Idle | Walk | Hop | — | Hurt | Sleep | Rotate |
| 0465 | Idle | Walk | Hop | — | Hurt | Sleep | Rotate |
| 0466 | Idle | Walk | Hop | — | Hurt | Sleep | Rotate |
| 0467 | Idle | Walk | Hop | — | Hurt | Sleep | Rotate |
| 0470 | Idle | Walk | Hop | — | Hurt | Faint | Rotate |
| 0471 | Idle | Walk | Hop | — | Hurt | Faint | Rotate |
| 0474 | Idle | Walk | Hop | — | Hurt | Sleep | Rotate |
| 0700 | Idle | Walk | Hop | — | Hurt | Sleep | Rotate |
| 0863 | Idle | Walk | Hop | — | Hurt | Sleep | Rotate |
| 0865 | Idle | Walk | Walk | — | Idle | Idle | Rotate |
| 0900 | Idle | Walk | Hop | — | Hurt | Sleep | Rotate |
| 0979 | Idle | Walk | Hop | — | Hurt | Sleep | Rotate |

### 攻击动作

| 图鉴号 | 突进 | 对波 | 近战 | 挥斩 | 踢击 | 远程 | 特殊 | 地面 |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 0169 | Charge | Double | Attack | Swing | Attack | Shoot | Shoot | Attack |
| 0182 | Charge | Double | Attack | Swing | Attack | Charge | Charge | Attack |
| 0186 | Charge | Double | Attack | Swing | Attack | Shoot | Shoot | Attack |
| 0196 | Charge | Double | Attack | Swing | Attack | Shoot | Shoot | Attack |
| 0197 | Charge | Double | Attack | Swing | Attack | Shoot | Shoot | Attack |
| 0199 | Charge | Double | Attack | Swing | Attack | Shoot | Shoot | Attack |
| 0208 | Charge | Double | Attack | Swing | Attack | Shoot | Shoot | Attack |
| 0212 | Charge | Double | Attack | Swing | Attack | Shoot | Charge | Charge |
| 0230 | Charge | Double | Attack | Swing | Attack | Shoot | Shoot | Attack |
| 0233 | Charge | Double | Attack | Swing | Attack | Shoot | RearUp | RearUp |
| 0242 | Charge | Double | Attack | Swing | Attack | Shoot | Shoot | Attack |
| 0462 | Charge | Double | Attack | Swing | Attack | Shoot | SpAttack | SpAttack |
| 0463 | Charge | Double | Attack | Swing | Strike | Shoot | Shoot | Withdraw |
| 0464 | Charge | Double | Attack | Swing | Strike | Shoot | Shoot | Rumble |
| 0465 | Charge | Double | Attack | Swing | Strike | Shoot | Emit | Emit |
| 0466 | Charge | Double | Attack | Swing | Attack | Shoot | Shoot | Emit |
| 0467 | Charge | Double | Attack | Swing | Strike | Shoot | SpAttack | SpAttack |
| 0470 | Charge | Double | Attack | Swing | Attack | Shoot | Shoot | Attack |
| 0471 | Charge | Double | Attack | Swing | Attack | Shoot | Shoot | Attack |
| 0474 | Charge | Double | Attack | Swing | Attack | Shoot | RearUp | RearUp |
| 0700 | Charge | Double | Attack | Swing | Attack | Shoot | Charge | Charge |
| 0863 | Charge | Double | Attack | Swing | Attack | Shoot | Shoot | Attack |
| 0865 | Swing | Double | Swing | Swing | Swing | Swing | Swing | Swing |
| 0900 | Charge | Double | Attack | Swing | Attack | Shoot | Shoot | Attack |
| 0979 | Charge | Double | Attack | Swing | Attack | Shoot | Shoot | Attack |

### 缺少专用动画的记录

- #0865 葱游兵的源动作只有待机、行走、挥击、双段攻击和转身；跳跃、受击、倒地以及多个攻击角色使用最接近的已有动作。
- 其他角色同样可能因源动画集不含独立动作而复用动作；完整来源目录仍保留该物种的所有原始图集。
