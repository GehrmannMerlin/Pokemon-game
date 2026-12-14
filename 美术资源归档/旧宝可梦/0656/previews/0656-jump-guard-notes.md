# 0656 呱呱泡蛙跳跃与防守帧制作记录

## 参考与约束

- 角色识别以用户提供的像素立绘和已确认三视图为准；像素粒度、色彩和占格比例对照 `assets/pokemon/sprites/0656-walk-8dir.png`。
- 帧规格遵守 `像素动画制作与验收.md` 第 5–8 节：单帧 128 × 128 RGBA，共用脚底／地面锚点 `(64, 83)`；跳跃为 3 × 3、朝右下；防守、破防和起身为 4 × 3、朝左下；逐行读取。
- 四足动作按低重心、前肢支撑、头颈收紧设计；不使用双足交叉臂姿势。静止全身帧 `0656-idle.png` 先于两个动作 GIF 播放。
- 任天堂《Pokémon X・Y》全身资料与 Scarlet / Violet 游戏动画帧归档只用于确认呱呱泡蛙造型和身体比例。它们不是官方像素跳跃／防守图集；本记录中的动作是按项目像素规格制作的帧，不标称为官方帧。

## 跳跃图集

- `assets/pokemon/sprites/0656-jump-se.png`：384 × 384，3 × 3、9 帧，固定右下朝向。
- 帧序：收步、屈膝、深蓄力、蹬地、升空、顶点收腿、伸腿下落、落地缓冲、回稳。
- 九格角色均以地面参考点 `(64, 83)` 对齐；GIF 在独立预览层把角色抬高，峰值约 34 px，并绘制地面影子。高度没有烘焙进图集，便于游戏场景按战斗高度状态驱动。
- `previews/0656-jump-preview.gif`：先停留静止全身帧 500 ms，再播放跳跃动作；循环预览共 10 帧，384 × 384。
- `previews/0656-jump-review.png`：九格放大审阅图，编号仅用于检查。

## 防守、破防与起身图集

- `assets/pokemon/sprites/0656-guard-break-sw.png`：512 × 384，4 × 3、12 帧，固定左下朝向。
- 帧序：低位架势、收紧支撑、后撤、侧向失衡、降低肩胯、侧卧、完全贴地、翻回腹部、前肢撑身、半蹲睁眼、抬髋起身、站稳。
- 睁闭眼按规范安排：第 7–9 帧闭眼，第 10 帧开始睁眼，第 11–12 帧睁眼。四肢按青蛙结构折叠和依次承重。
- 为维持全图集左下朝向，第 1 帧采用现有左下行走图集中的低位支撑姿势作为架势起始帧；第 2–12 帧接入同向防守与恢复动作。
- `previews/0656-guard-break-preview.gif`：先停留静止全身帧 500 ms，再播放 12 帧动作；完全倒地帧停留 550 ms，站稳帧停留 480 ms；画布 384 × 384。
- `previews/0656-guard-break-review.png`：12 格放大审阅图，编号仅用于检查。

## 来源

- 任天堂香港《Pokémon X・Y》资料页：https://www.nintendo.com/hk/pressrelease/3ds_20130702_3.html
- Froakie 游戏帧归档页（社区归档，含游戏提取的动画帧）：https://pokestats.gg/sprites/froakie
- Scarlet / Violet 角色动画帧文件：https://assets.pokestats.gg/pokeapi/orig/pokemon/versions/generation-ix/scarlet-violet/656.webp
- 项目已有造型和比例参考：`assets/pokemon/sprites/0656-walk-8dir.png`、`previews/0656-walk-notes.md`。
