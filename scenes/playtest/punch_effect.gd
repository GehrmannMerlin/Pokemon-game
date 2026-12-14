extends RefCounted

# Side-view clenched fist, knuckles pointing right. One texel per pixel.
const PIXELS := [
	".........ooooooo....",
	".......ooWWWWWWWo...",
	"......oWWYYyyyyWWo..",
	".....oWYyyaaaoooo...",
	"....oWYyyooWWWWWWo..",
	"ooooWYyyyyoYYYyyYWo.",
	"oWWYYyyyyyoaaaayyo..",
	"oYYyyyyyyyooooooo...",
	"oyyyyyooyoWWWWWYYo..",
	"oyyyyoWWooYYyyyyao..",
	"oyyyoWYYWooaaaaoo...",
	"oaayoWyyYooooooo....",
	"oaayoYyyyYoWWYYYo...",
	"oooooayyyyoYYYyao...",
	".....oaaaaoaaaao....",
	"......ooooooooo.....",
]
const PALETTE := {"o":Color("#b65a0b"), "a":Color("#f89008"), "y":Color("#ffcb16"),
	"Y":Color("#fff571"), "W":Color("#ffffec")}
const COLORS := {
	"drain_punch": ["#174346","#169964","#4ddb89","#ffe783","#f3fff6"],
	"mach_punch": ["#143759","#279eca","#79edff","#c4faff","#ffffff"],
	"fire": ["#8a2026","#e63715","#ff7521","#ffcd34","#fffbd9"],
	"ice": ["#2155a7","#3c99db","#74dbff","#bdfaff","#ffffff"],
	"bite": ["#35134f","#894294","#d8b8d6","#ffedcd","#ffffff"],
	"crunch": ["#180b32","#601a82","#c84bba","#d9ceff","#ffffff"],
}
static var fists := {}


static func palette(style: String) -> Dictionary:
	if not COLORS.has(style):
		return PALETTE
	var result := {}
	for i in 5:
		result["oayYW"[i]] = Color(COLORS[style][i])
	return result


static func texture(rows: Array, palette: Dictionary) -> Texture2D:
	var art := Image.create(rows[0].length(), rows.size(), false, Image.FORMAT_RGBA8)
	for y in rows.size():
		for x in rows[y].length():
			var ink: String = rows[y][x]
			if palette.has(ink):
				art.set_pixel(x, y, palette[ink])
	return ImageTexture.create_from_image(art)


static func draw(c: CanvasItem, p: Vector2, axis: Vector2, size: float, opacity: float, style := "electric") -> void:
	if not fists.has(style):
		fists[style] = texture(PIXELS, palette(style))
	var up := -1.0 if axis.x < 0 else 1.0
	c.draw_set_transform(p.round(), axis.angle(), Vector2(1, up))
	var extent := Vector2(size, size * 0.8)
	c.draw_texture_rect(fists[style], Rect2(-extent * 0.5, extent), false, Color(Color.WHITE, opacity))
	c.draw_set_transform(Vector2.ZERO)
