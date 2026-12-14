# 小智版甲贺忍蛙行走图集修订实施计划

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 提升小智版甲贺忍蛙行走与待机图集的像素细节，并维持游戏所用的帧布局与走停比例。

**Architecture:** 对照当前低密度运行时图集与归档中的旧版高细节图集。恢复对应的行走与待机图集到原运行时路径，保持帧布局、锚点和战斗读取方式。

**Tech Stack:** Pillow（仅用于读取图像元数据）；项目已有 RGBA PNG 图集。

**Spec:** `docs/superpowers/specs/2026-12-11-ash-greninja-walk-sprite-design.md`

## Global Constraints

- 图集保持 4 列 × 8 行、32 帧，整张为 512 × 1024 RGBA。
- 每格保持 128 × 128，角色脚底锚点为 `(64, 83)`。
- 角色本身的可见高度目标约 70 像素。
- 维持小智版甲贺忍蛙的现有识别特征、朝向和行走动作顺序。
- 输出只有透明背景上的角色，不加入文字、网格、投影、特效或新道具。
- 保持运行时资源路径 `assets/pokemon/sprites/0658-ash-walk-8dir.png`。

## Review Focus

- 行走 4 × 8 分格和行顺序；检查每格是否恰有一个完整角色。
- 待机 8 × 8 分格和行顺序；检查每格是否恰有一个完整角色。
- 透明通道；检查画布无底色、透明噪点和杂边。
- 主体边界；检查头尖、手脚、舌巾和背部配件没有被裁掉。
- 地面支撑；检查各帧脚底都能对齐 `(64, 83)`。
- 动作和朝向；检查八个方向清楚可辨，连续帧保持同一角色结构和像素风格。
- 走停比例；检查行走帧与待机帧可见尺寸一致，进入和离开待机不发生明显缩放跳变。

---

### Task 1: 恢复小智版高细节行走与待机图集

**Files:**
- Read: `assets/pokemon/sprites/0658-ash-walk-8dir.png`
- Read: `assets/pokemon/sprites/0658-ash-idle-8dir.png`
- Read: `美术资源归档/旧宝可梦/0658/sprites/0658-ash-walk-8dir.png`
- Read: `美术资源归档/旧宝可梦/0658/sprites/0658-ash-idle-8dir.png`
- Modify: `assets/pokemon/sprites/0658-ash-walk-8dir.png`
- Modify: `assets/pokemon/sprites/0658-ash-idle-8dir.png`

- [x] 对照当前行走与待机图集和归档中的高细节版本；独立审阅发现恢复行走单图会造成约 60% 的走停尺寸跳变。
- [x] 将归档中的行走与待机图集复制到原运行时路径，保持两套帧布局和锚点一致。
- [x] 查看最终两张图集并读取尺寸、颜色模式与透明通道，逐格确认分格、完整度、角色尺寸和锚点。
