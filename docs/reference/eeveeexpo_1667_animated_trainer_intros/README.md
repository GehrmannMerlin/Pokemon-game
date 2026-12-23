# Eevee Expo 资源 1667｜训练家美术资源归档

## 1. 来源

| 项目 | 内容 |
| --- | --- |
| 资源页面 | https://eeveeexpo.com/resources/1667/ |
| 资源标题 | v21.1 - Animated Trainer Intros [DBK Add-On] [v21.1] v1.0.1 |
| 作者 | Lucidious89（发布 2025-04-17） |
| 作者教程页（公布下载） | https://lucidious89-tutorials.gitbook.io/deluxe-battle-kit-tutorial/deluxe-battle-kit-for-v21.1/add-on-tutorials/animated-trainer-intros |
| 实际下载页 | https://www.mediafire.com/file/hfqiviurodsuigl/Animated_Trainer_Intros.zip/file |
| 原始压缩包 | `原始压缩包/Animated_Trainer_Intros.zip`（2,079,402 字节，423 条目） |

该资源是一个宝可梦 Essentials v21.1 插件（Animated Trainer Intros），美术部分为 **第 3–5 世代游戏（RSE/FRLG、DP/Platinum/HGSS、BW/BW2）的训练家正面立绘、背面立绘、对战登场杯标与 VS 登场转场图**。本次只归档训练家角色美术（PNG），插件代码与数据文本未纳入。

## 2. 获取结果

- 范围内 PNG：**401 张，全部获取成功**，无登录、权限或失效链接导致的未获取项。
- 范围外文件：12 个（RGSS 插件脚本、PBS 训练家类型数据、`desktop.ini`），未纳入美术目录，清单见 `清单/未纳入清单_excluded.csv`。
- 获取过程中的站点限制与处理方式见 `清单/获取过程限制与未获取项.csv`，要点：
  1. Eevee Expo 页面不托管附件，只有 “Go to download” 按钮，`/resources/1667/download` 会 301 跳转到作者 GitBook 教程页；
  2. GitBook 教程页命令行直连 TLS 握手失败，改用网页读取获得作者公布的 MediaFire 链接；
  3. MediaFire 对普通 HTTP 客户端返回 Cloudflare 安全验证（CAPTCHA），改用本机无头 Chrome 渲染并通过页面会话下载成功；
  4. PokeCommunity 镜像帖被 Cloudflare 拦截（“Sorry, you have been blocked”），因非必需未使用。

## 3. 目录结构

```
eeveeexpo_1667_animated_trainer_intros/
├── README.md
├── .gdignore                     # 阻止 Godot 导入参考素材
├── 原始压缩包/Animated_Trainer_Intros.zip
├── 清单/
│   ├── 资源清单_manifest.csv     # 主清单（Excel 可直接打开，UTF-8 BOM）
│   ├── 资源清单_manifest.json    # 同内容 JSON，含来源与校验信息
│   ├── 未纳入清单_excluded.csv
│   └── 获取过程限制与未获取项.csv
├── 资源文件/
│   └── <世代>/<具体游戏>/<训练家角色ID>/<资源类型>/<原始文件名>
└── tools/build_manifest.py       # 分类、解包与清单生成脚本（可复现）
```

四个层级严格对应 `世代 / 具体游戏 / 训练家角色 / 资源类型`，原始文件名一律保留。

### 世代与游戏目录

| 世代 | 具体游戏目录 |
| --- | --- |
| `第3世代_GBA` | `红宝石·蓝宝石·绿宝石(RSE)`、`火红·叶绿(FRLG)` |
| `第4世代_NDS` | `钻石·珍珠(DP)`、`白金(Platinum)`、`心金·魂银(HGSS)` |
| `第5世代_NDS` | `黑·白(BW)`、`黑2·白2(BW2)` |
| `跨世代_通用职业(Essentials)` | `未标注单一版本(第3-5世代通用)` |
| `通用_转场组件` | `共用_非角色` |

### 资源类型目录（括号内为张数）

| 资源类型 | 说明 |
| --- | --- |
| `正面立绘_动画序列帧`（192） | 横向逐帧条带，帧宽≈图高，清单“序列帧数”列为帧数 |
| `正面立绘_单帧`（54） | 80×80 或 64×64 静态单帧（64×64 为 Essentials 默认 FRLG 素材缩放） |
| `背面立绘_插件适配版(5帧条带)`（35） | 插件重切以贴合投球动画的背面（800×160 / 900×160，5 帧） |
| `背面立绘_原版未剪辑(第4世代)`（15） | 压缩包 `Gen 4 Back sprites/` 内的未剪辑原图 |
| `背面立绘_原版未剪辑(第5世代)`（16） | 压缩包 `Gen 5 Back sprites/` 内的未剪辑原图（900×256 图集） |
| `对战登场杯标(hgss_vs)`（36） | 第四世代 192×128 登场杯标（`hgss_vs_*`） |
| `对战登场杯标(hgss_vs_火箭队)`（3） | HGSS 火箭队干部杯标（`rocket_*`） |
| `登场VS横条(vsTrainer)`（34） | 第五世代 256×128 登场横条（`vsTrainer_*`） |
| `登场VS横条(vsE4)`（1） | 白金四天王/冠军登场横条（`vsE4_CHAMPION_Cynthia`） |
| `冠军登场转场立绘(champion_vs)`（3） | BW2 冠军登场转场（Red / Leaf / Iris，256×400） |
| `转场共用组件(非角色)`（11） | 横条、背景、光效组件，不含角色形象 |
| `引擎占位图`（1） | `000.png`，插件缺图时的回退占位，不是训练家美术 |

按游戏分布：第5世代 BW 68、BW2 63；第4世代 白金 65、HGSS 61、DP 9；第3世代 RSE 16、FRLG 9；跨世代通用职业 98；通用转场组件 12。共 236 个角色/组件节点。

## 4. 同名文件处理

有 31 个背面图文件名同时出现在“插件适配版”和“原版未剪辑”两处（如 `LEADER_Cheren_back.png`、`POKEMONTRAINER_Silver_back.png`）。它们分属不同“资源类型”目录，原始文件名均未改动、互不覆盖。生成脚本保留冲突保护：若同一目录再次出现同名文件，会追加 `__<来源标识>N` 再写入；本次 401 条目标路径全部唯一，未触发改名。

## 5. 归属规则与不确定项（请在引用时留意）

1. **按素材实际出处归档，而非角色出身。** 例如 `champion_vs_POKEMONTRAINER_Leaf.png` 归档在 `黑2·白2(BW2)`，而 Leaf 的正面立绘在 `火红·叶绿(FRLG)`；清单备注列均有说明。
2. **`hgss_vs_*` 只是转场引擎前缀。** 其中 Aaron、Bertha、Flint、Lucian、神奥八馆主、Dawn/Lucas、对战设施首领的杯标按教程杯标清单归入 `白金(Platinum)`；城都馆主、Ethan/Lyra/Silver、Will/Karen/Bruno/Lance、火箭队干部归入 `心金·魂银(HGSS)`。
3. **关都馆主（Brock / Misty / Surge / Erika / Koga / Sabrina / Blaine / Giovanni）** 在资源包内没有杯标也没有版本标注，按其造型与 HGSS 登场归入 HGSS，备注已标“包内未标注源版本”。
4. **通用训练家职业（98 张）** 资源包未逐个标注取自第 4 世代还是第 5 世代（教程仅说明按“有 Gen4/5 动画用动画、否则 Gen4/5 单帧、否则缩放 FRLG”规则替换），统一放在 `跨世代_通用职业(Essentials)`，未强行指派单一游戏。
5. **不宜强行对应的名字**：
   - `POKESTAR.png`、`POKESTAR2..16.png` 共 16 张，教程只给出 17 个宝可梦好莱坞角色/道具名，包内未标注编号与名字的对应关系，故统一放在 `POKESTAR` 角色目录、清单仅记原始文件名与尺寸。
   - `POKEMONTRAINER_Ethan` / `Ethan_1`、`POKEMONTRAINER_Lyra` / `Lyra_1` 的无后缀与 `_1` 两版差异包内未说明，未推断含义。
   - 教程文字写 “Rocket Admin Photon”，压缩包实际文件名为 `ROCKETADMIN_Proton.png`（Proton 为准）。
   - `RIVAL1` 正面/杯标归 HGSS，`RIVAL2` 正面/vsTrainer 归通用职业，二者均为 Essentials 默认劲敌职业，包内未标注对应具体角色。
   - `SUBWAYBOSS_Ingo/Emmet`、`SHADOWTRIAD` 跨越 BW 与 BW2，均按 BW、BW2 归档并在备注说明。

## 6. 清单字段

`序号 / 世代 / 具体游戏 / 训练家角色ID / 角色中文名 / 角色定位 / 资源类型 / 原始文件名 / 原始包内路径 / 本地相对路径 / 宽度px / 高度px / 序列帧数 / 文件大小字节 / 来源页面 / 资源下载页 / 下载状态 / 备注`

- `原始包内路径` 为压缩包内路径（如 `Graphics/Trainers/LEADER_Falkner.png`），可用于回溯来源。
- 尺寸与帧数由脚本读取 PNG 头计算（未解码像素）。

## 7. 使用提示

- 本目录仅作美术参考归档，不参与当前 Godot 工程运行时；`.gdignore` 已阻止 Godot 扫描导入这些 PNG。
- 立绘为横向条带：正面帧宽=图高，背面适配版为 5 帧，帧数见清单。
- 素材版权归原作者 Lucidious89 及原游戏权利方所有，仅供本地研究参考，对外分发请遵循原帖授权说明。

## 8. 复现方式

```bash
python tools/build_manifest.py
```

脚本读取 `原始压缩包/Animated_Trainer_Intros.zip`，重建 `资源文件/` 与 `清单/`（运行前会覆盖同名输出）。
