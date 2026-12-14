extends RefCounted

# Source: the supplied 18-type badge sheet. Type identifiers match roster data.
const BADGE_SIZE := Vector2(77, 20)
const TYPES := {
	"normal": [Color("#9fa19f"),
		preload("res://assets/pokemon/types/normal.png"),
		preload("res://assets/pokemon/types/icons/normal.png")],
	"fire": [Color("#e62829"),
		preload("res://assets/pokemon/types/fire.png"),
		preload("res://assets/pokemon/types/icons/fire.png")],
	"water": [Color("#2980ef"),
		preload("res://assets/pokemon/types/water.png"),
		preload("res://assets/pokemon/types/icons/water.png")],
	"electric": [Color("#fac000"),
		preload("res://assets/pokemon/types/electric.png"),
		preload("res://assets/pokemon/types/icons/electric.png")],
	"grass": [Color("#3fa129"),
		preload("res://assets/pokemon/types/grass.png"),
		preload("res://assets/pokemon/types/icons/grass.png")],
	"ice": [Color("#3fd8ff"),
		preload("res://assets/pokemon/types/ice.png"),
		preload("res://assets/pokemon/types/icons/ice.png")],
	"fighting": [Color("#ff8000"),
		preload("res://assets/pokemon/types/fighting.png"),
		preload("res://assets/pokemon/types/icons/fighting.png")],
	"poison": [Color("#9141cb"),
		preload("res://assets/pokemon/types/poison.png"),
		preload("res://assets/pokemon/types/icons/poison.png")],
	"ground": [Color("#915121"),
		preload("res://assets/pokemon/types/ground.png"),
		preload("res://assets/pokemon/types/icons/ground.png")],
	"flying": [Color("#81b9ef"),
		preload("res://assets/pokemon/types/flying.png"),
		preload("res://assets/pokemon/types/icons/flying.png")],
	"psychic": [Color("#ef4179"),
		preload("res://assets/pokemon/types/psychic.png"),
		preload("res://assets/pokemon/types/icons/psychic.png")],
	"bug": [Color("#91a119"),
		preload("res://assets/pokemon/types/bug.png"),
		preload("res://assets/pokemon/types/icons/bug.png")],
	"rock": [Color("#afa981"),
		preload("res://assets/pokemon/types/rock.png"),
		preload("res://assets/pokemon/types/icons/rock.png")],
	"ghost": [Color("#704170"),
		preload("res://assets/pokemon/types/ghost.png"),
		preload("res://assets/pokemon/types/icons/ghost.png")],
	"dragon": [Color("#5060e1"),
		preload("res://assets/pokemon/types/dragon.png"),
		preload("res://assets/pokemon/types/icons/dragon.png")],
	"dark": [Color("#50413f"),
		preload("res://assets/pokemon/types/dark.png"),
		preload("res://assets/pokemon/types/icons/dark.png")],
	"steel": [Color("#60a1b8"),
		preload("res://assets/pokemon/types/steel.png"),
		preload("res://assets/pokemon/types/icons/steel.png")],
	"fairy": [Color("#ef70ef"),
		preload("res://assets/pokemon/types/fairy.png"),
		preload("res://assets/pokemon/types/icons/fairy.png")],
}


static func color(type: String) -> Color:
	return TYPES.get(type, TYPES["normal"])[0]


static func badge(type: String) -> Texture2D:
	return TYPES.get(type, TYPES["normal"])[1]


static func icon(type: String) -> Texture2D:
	return TYPES.get(type, TYPES["normal"])[2]


static func badge_size(height: float) -> Vector2:
	return BADGE_SIZE * (height / BADGE_SIZE.y)
