extends RefCounted
## Showdown 招式类别图标：原生 32 × 14 像素，显示副本与 77 × 20 的属性徽章等大、同圆角。
## 来源：https://play.pokemonshowdown.com/sprites/categories/

const NATIVE_SIZE := Vector2(32.0, 14.0)
const ICON_SIZE := Vector2(77.0, 20.0)
const ICONS := {
	"physical": preload("res://assets/pokemon/move_categories/physical_rounded.png"),
	"special": preload("res://assets/pokemon/move_categories/special_rounded.png"),
	"status": preload("res://assets/pokemon/move_categories/status_rounded.png"),
}


static func icon(category: String) -> Texture2D:
	return ICONS.get(category, ICONS["status"])
