# 选人页中央精灵动画替换 Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 将当前阵容中可用的 234 个中央动画换成 Pokémon Showdown Gen 5 风格动图，并让 12 个缺少该动画的条目继续使用现有动图。

**Architecture:** 新增一次性素材导入脚本，读取 `roster_plan.json` 中的 `spriteid` 与 `dir`，下载并转换 GIF 为项目已有的图集和元数据格式。选人页继续读取原有资源路径，因此不改运行时代码；最后更新来源文档。

**Tech Stack:** Python 3、Pillow、Godot 4 的 PNG 图集和 `dex_sprites.gd` 元数据。

**Spec:** `docs/superpowers/specs/2026-12-10-primarina-selection-sprite-design.md`

## Global Constraints

- 选人页当前有 246 个阵容条目，其中 234 个替换为动态 Gen 5 风格素材，12 个缺项保留现有图集与元数据。
- 普通素材取自 `gen5ani`；异色君主蛇取自 `gen5ani-shiny`。
- 原始帧不重绘、不缩放；保留帧序和帧时长。
- 右侧列表小图、其他界面、战斗素材、选人布局和动画播放规则保持不变。
- 用户确认当前阵容所需素材均已获授权。

## Review Focus

- `roster_plan.json` 的 `playtest_id`、`spriteid`、`dir` 映射正确；导入摘要应为 234 个成功、12 个按清单保留。
- 异色君主蛇使用 `gen5ani-shiny/serperior.gif`，而不是普通色动画。
- GIF 透明度和帧 disposal 解码为完整帧，不留下前帧残影。
- 去重只合并像素完全相同的帧；`seq` 和每帧 `ms` 保留动画顺序与时序。
- 动画帧统一按整段动画的可见边界裁切，帧在图集中的画布尺寸一致，角色不会随播放跳动。

---

### Task 1: 导入 Gen 5 中央动画并更新素材索引

**Files:**
- Create: `scripts/tools/import_showdown_selection_sprites.py`
- Modify: `assets/ui/showdown/ani/<playtest_id>.png`（234 个已有阵容条目）
- Modify: `assets/ui/showdown/dex_sprites.gd`（对应 234 条元数据）
- Modify: `assets/ui/showdown/SOURCE.md`
- Keep: 以下 12 个现有 `ani/<playtest_id>.png` 与对应元数据不变：`657`, `65802`, `650`, `655`, `723`, `724`, `726`, `812`, `815`, `865`, `900`, `979`。

**Interfaces:**
- Consumes: `roster_plan.json` 数组记录，字段 `playtest_id: int`、`spriteid: str`、`dir: str`。
- Produces: 每张图集为 `assets/ui/showdown/ani/<playtest_id>.png`；对应元数据包含 `w`、`h`、`cols`、`unique`、`seq`、`ms`，由选人页现有 `DEX` 读取。

- [x] **Step 1: 实现 `load_roster_entries(path: Path) -> list[dict]`**

读取项目根目录 `roster_plan.json`，按 `dir == "-shiny"` 选择 `gen5ani-shiny`，其余选择 `gen5ani`；仅对非缺项清单中的 234 个条目执行导入。其余条目必须保持当前图集和元数据。

- [x] **Step 2: 实现 `decode_gif(url: str) -> tuple[list[Image.Image], list[int]]`**

使用 Pillow 按动画顺序读取完整 RGBA 帧与各帧时长，处理 GIF 帧 disposal 和透明背景；以整组帧的并集可见区域裁掉透明边，保留每帧一致画布，不更改可见像素。

- [x] **Step 3: 实现 `pack_atlas(frames: list[Image.Image], durations: list[int]) -> tuple[Image.Image, dict]`**

只合并 RGBA 像素完全相同的帧，按最多 10 列打包唯一帧；生成 `seq` 与 `ms`，确保它们逐帧对应原 GIF 时序。

- [x] **Step 4: 将导入器接入资源输出**

为可用条目从 Showdown 下载对应 GIF，先在临时目录生成全部 234 份图集和待更新元数据；全部成功后再替换现有图集与 `dex_sprites.gd` 中对应的 234 个键。下载失败或缺少帧数据时终止并保留现有资源。输出摘要列出导入数和按缺项清单保留数。

- [x] **Step 5: 更新 `assets/ui/showdown/SOURCE.md`**

增加 `gen5ani` 与 `gen5ani-shiny` 地址，说明 `roster_plan.json` 映射、234 个导入条目和 12 个无动态素材的保留项，并保留原有小图标来源记录。

- [x] **Step 6: 运行一次素材导入并核对变更范围**

运行：`python scripts/tools/import_showdown_selection_sprites.py`

预期：导入摘要为 234 个新图集、12 个保留项；只改动中央动画图集、对应 `dex_sprites.gd` 条目、来源文档和新导入脚本，不改 `selection.gd`、`icon/` 或其他界面资源。

---
