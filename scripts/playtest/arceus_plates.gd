extends RefCounted
## Scarlet/Violet's 17 holdable Plates. The free-battle inventory stores
## localized item names, never menu indices or modified species/move templates.
## Source and exact playtest scope: docs/制裁光砾与石板.md
const ARCEUS := 493
const MULTITYPE := 121
const JUDGMENT := 449
const TYPES := {
	"火球石板": "fire", "水滴石板": "water", "雷电石板": "electric",
	"碧绿石板": "grass", "冰柱石板": "ice", "拳头石板": "fighting",
	"剧毒石板": "poison", "大地石板": "ground", "蓝天石板": "flying",
	"神奇石板": "psychic", "玉虫石板": "bug", "岩石石板": "rock",
	"妖怪石板": "ghost", "龙之石板": "dragon", "恶颜石板": "dark",
	"钢铁石板": "steel", "妖精石板": "fairy",
}


static func element(item: String) -> String:
	return TYPES.get(item, "normal")
