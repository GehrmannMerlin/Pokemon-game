extends RefCounted

const Pixel = preload("res://scenes/playtest/punch_effect.gd")
const TEETH := [
	"........oooooooooooo........",
	".....oooYYYYYYYYYYYYooo.....",
	"...ooYYWWWWWWWWWWWWWWYYoo...",
	"..oYYWyyyyyyyyyyyyyyyyWYYo..",
	".oYWWyaooooooyyooooooayWWYo.",
	"oYWWYoYWWYoYoYYoYWWYoYoYWWYo",
	".oWWYoYWWYoWooooWWYYoYoYWWo.",
	".oWWYo.WYo.Wo..oWWYo..oYWWo.",
	"..oWYo.oYo.o....oYo...oYWo..",
	"..oWYo..o........o....oYWo..",
	"...oWo................oWo...",
	"....Wo................oW....",
	".....o................o.....",
]
const HEAVY := [
	"......oooooooooooooooo......",
	"...oooaaaayyyyyyyyaaaaooo...",
	".ooaayYYYWWWWWWWWWWYYYyaaoo.",
	"oayWWYyaaaaaaaaaaaaaayYWWYao",
	"oyWWWYooYYYYooooYYYYooYWWWyo",
	"oYWWWYoYWWYYoYYoYYWWYoYWWWYo",
	"oYWWYYoYWWYoYWWYoYWWYoYYWWYo",
	".oWWWYo.YWYoYWWYoYWY.oYWWWo.",
	".oWWWYo.oYo.oYYo.oYo.oYWWWo.",
	"..oWWYo..o...oo...o..oYWWo..",
	"..oWWYo..............oYWWo..",
	"...oWWo..............oWWo...",
	"....oWo..............oWo....",
	".....oo..............oo.....",
]
static var jaws := {}


static func draw(c: CanvasItem, p: Vector2, axis: Vector2, size: float, gap: float, opacity: float, style := "electric") -> void:
	if not jaws.has(style):
		jaws[style] = Pixel.texture(HEAVY if style == "crunch" else TEETH, Pixel.palette(style))
	var angle := atan2(axis.y * signf(axis.x), absf(axis.x) + 0.3) * 0.32
	for side in [-1, 1]:
		c.draw_set_transform(p.round(), angle, Vector2(1, -side))
		var extent := Vector2(size, size * 0.46)
		c.draw_texture_rect(jaws[style], Rect2(Vector2(-size * 0.5, -extent.y - gap), extent),
			false, Color(Color.WHITE, opacity))
	c.draw_set_transform(Vector2.ZERO)
