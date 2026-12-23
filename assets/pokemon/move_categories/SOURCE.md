# 招式类别图标来源（Pokémon Showdown）

获取日期：2026-12-23。
来源目录：[Pokémon Showdown `sprites/categories/`](https://play.pokemonshowdown.com/sprites/categories/)。

本目录的 3 张原始 PNG 均为站点原文件，原样保存，文件本身未缩放、未调色、未重绘。原生尺寸 32 × 14 像素；游戏内显示为与属性徽章相同的 77 × 20 像素，使用最近邻绘制，用于配招页招式行与右侧详情中属性徽章旁的招式类别标识。

| 本地文件 | 原始文件与地址 | 大小 | SHA-256 |
| --- | --- | --- | --- |
| `physical.png` | [Physical.png](https://play.pokemonshowdown.com/sprites/categories/Physical.png) | 189 B | `c300a5085ab61273ece79709e9ed85d7ffcb233ff6d1a4a5284098ad4d8b8df5` |
| `special.png` | [Special.png](https://play.pokemonshowdown.com/sprites/categories/Special.png) | 190 B | `be6f56ab9d0c9c1815b098c91bf4f40fc99ab2f525cee6980161b598190f9dce` |
| `status.png` | [Status.png](https://play.pokemonshowdown.com/sprites/categories/Status.png) | 187 B | `246f11d05458fc36ef9098a53e750aa4190e42916c4960bbfaa595a04261b1f4` |

## 圆角显示副本

`physical_rounded.png`、`special_rounded.png`、`status_rounded.png` 是由上面 3 张原图生成的显示副本，尺寸 77 × 20 像素，与属性徽章完全等大、同圆角。制作方式：裁去原图两侧的 2 像素透明边，将 28 × 14 的不透明内容最近邻放大到 40 × 20；在保持中央图案不变的前提下，用原图的纯背景列向两侧延展徽章底到 77 像素宽；最后套用现有 `assets/pokemon/types/fire.png` 的完整透明轮廓，使尺寸和圆角都一致。未改动原图的内部像素颜色或图案。

| 本地文件 | 来源 | 大小 | SHA-256 |
| --- | --- | --- | --- |
| `physical_rounded.png` | `physical.png` | 512 B | `0ab4f7e610a52244adf2afd90dec36fdcb6c576afbab60bfbda204a860f2f517` |
| `special_rounded.png` | `special.png` | 528 B | `7228e135f0d6f4f270b1722113312fd3aa86d254a49ea33452b29bef0685978c` |
| `status_rounded.png` | `status.png` | 486 B | `f40fc6f28805b96a1c55c8fe565ab105b24ef270d345835013eaddb389e1e64f` |

## 许可是什么

这三个图标从 Pokémon Showdown 公开素材目录直接获取。Pokémon Showdown 的客户端代码采用 AGPLv3，服务端源码采用 MIT；两者是源码许可，不自动等同于这些图片素材的授权。来源目录没有为这 3 个类别图标单独标注许可。这里只记录实际来源与文件哈希，不把源码许可误写为图片许可；后续如要对外分发，应按项目素材清单继续保留来源并在必要时替换为可再分发的同类图标。
