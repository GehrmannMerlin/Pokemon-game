extends Node2D

const WaterColumn = preload("res://scenes/playtest/mega_evolution.gd")
const TRAINER = preload("res://assets/pokemon/cinematics/0658-bond-trainer.png")
const GRENINJA = preload("res://assets/pokemon/cinematics/0658-bond-front.png")
const ASH_GRENINJA = preload("res://assets/pokemon/cinematics/0658-ash-bond-front.png")
const GRENINJA_PORTRAIT = preload("res://assets/pokemon/portraits/0658.png")
const PIXEL_FONT = preload("res://assets/fonts/fusion-pixel/fusion-pixel-12px-proportional-zh_hans.ttf")
const TRAINER_FACE := Rect2(72, 102, 233, 140)
const GRENINJA_FACE := Rect2(1, 7, 37, 25)
const TRAINER_LINE := "甲贺忍蛙，让他们见识一下我们的羁绊吧！"
const INK := Color("#091727")
const FRAME := Color("#28455e")
const ICE := Color("#b9edff")
const WHITE := Color("#f5fbff")
const APPROACH_FRAMES := 42
const SYNC_FRAMES := 56
const RETURN_FRAMES := 32

enum Stage { APPROACH, DIALOGUE, SYNC, WATER, RETURN, FINISHED }

var stage := Stage.APPROACH
var tick := 0
var _feet := Vector2.ZERO
var _water := WaterColumn.new()
var _font: FontFile


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_font = PIXEL_FONT.duplicate() as FontFile
	_font.antialiasing = TextServer.FONT_ANTIALIASING_NONE
	add_child(_water)
	_water.hide()


func advance() -> void:
	if stage == Stage.DIALOGUE:
		return
	tick += 1
	match stage:
		Stage.APPROACH:
			if tick >= APPROACH_FRAMES:
				_enter(Stage.DIALOGUE)
		Stage.SYNC:
			if tick >= SYNC_FRAMES:
				_enter(Stage.WATER)
		Stage.WATER:
			if tick >= WaterColumn.DURATION:
				_enter(Stage.RETURN)
		Stage.RETURN:
			if tick >= RETURN_FRAMES:
				_enter(Stage.FINISHED)


func continue_dialogue() -> void:
	if stage == Stage.DIALOGUE:
		_enter(Stage.SYNC)


func _enter(next: Stage) -> void:
	stage = next
	tick = 0


func trainer_shot() -> bool:
	return stage <= Stage.SYNC


func camera_weight() -> float:
	match stage:
		Stage.APPROACH:
			return smoothstep(0.0, float(APPROACH_FRAMES), float(tick))
		Stage.RETURN:
			return 1.0 - smoothstep(0.0, float(RETURN_FRAMES), float(tick))
	return 1.0


func trainer_art_opacity() -> float:
	if stage == Stage.APPROACH:
		return smoothstep(20.0, 36.0, float(tick))
	return 1.0 if trainer_shot() else 0.0


func fighter_art_opacity() -> float:
	match stage:
		Stage.WATER:
			if tick < WaterColumn.SWITCH_FRAME:
				return 1.0 - smoothstep(53.0, 67.0, float(tick))
			return smoothstep(83.0, 104.0, float(tick))
		Stage.RETURN:
			return 1.0 - smoothstep(0.0, 19.0, float(tick))
	return 0.0


func present(feet: Vector2) -> void:
	_feet = feet
	_water.visible = stage == Stage.WATER
	if _water.visible:
		var unit := get_viewport_rect().size.y / 640.0
		_water.position = _feet
		_water.scale = Vector2(2.15, 1.65) * unit
		_water.play_frame(tick)
	queue_redraw()


func _draw() -> void:
	var screen := get_viewport_rect().size
	var unit := screen.y / 640.0
	var weight := camera_weight()
	draw_rect(Rect2(Vector2.ZERO, screen), Color(INK, 0.12 * weight))
	var bar := roundf(24.0 * unit * weight)
	draw_rect(Rect2(0.0, 0.0, screen.x, bar), INK)
	draw_rect(Rect2(0.0, screen.y - bar, screen.x, bar), INK)
	if trainer_shot():
		var opacity := trainer_art_opacity()
		var art_size := TRAINER.get_size() * (screen.y * 0.56 / TRAINER.get_height())
		var feet := _feet
		feet.y = minf(feet.y, screen.y - 94.0 * unit)
		draw_texture_rect(TRAINER, Rect2((feet - Vector2(art_size.x * 0.5, art_size.y)).round(),
			art_size.round()), false, Color(WHITE, opacity))
		if stage == Stage.APPROACH or stage == Stage.DIALOGUE:
			_draw_dialogue(screen, unit)
		if stage == Stage.SYNC:
			_draw_sync(screen, unit)
	else:
		var texture := GRENINJA if stage == Stage.WATER and tick < WaterColumn.SWITCH_FRAME else ASH_GRENINJA
		var scale_factor := 4.0 * unit * (0.52 + 0.48 * weight)
		var art_size := texture.get_size() * scale_factor
		draw_texture_rect(texture, Rect2((_feet - Vector2(64, 83) * scale_factor).round(), art_size.round()),
			false, Color(WHITE, fighter_art_opacity()))
		if stage == Stage.WATER:
			var shade := 1.0 - smoothstep(0.0, 12.0, float(tick))
			draw_rect(Rect2(Vector2.ZERO, screen), Color(INK, shade))


func _draw_dialogue(screen: Vector2, unit: float) -> void:
	var enter := 1.0 if stage == Stage.DIALOGUE else smoothstep(29.0, 40.0, float(tick))
	if enter <= 0.0:
		return
	var margin := 42.0 * unit
	var box := Rect2(margin, screen.y - (112.0 - 24.0 * (1.0 - enter)) * unit,
		screen.x - 2.0 * margin, 76.0 * unit)
	_draw_frame(box, unit, enter, Color("#edf5fa"), ICE)
	var font_size := roundi(24.0 * unit)
	draw_string(_font, box.position + Vector2(23, 44) * unit, TRAINER_LINE, HORIZONTAL_ALIGNMENT_LEFT,
		-1, font_size, Color(INK, enter))
	if stage == Stage.DIALOGUE:
		var hint := Rect2(box.end - Vector2(45, 36) * unit, Vector2(29, 27) * unit)
		draw_rect(hint, FRAME)
		draw_string(_font, hint.position + Vector2(8, 21) * unit, "E", HORIZONTAL_ALIGNMENT_LEFT,
			-1, font_size, WHITE)


func _draw_sync(screen: Vector2, unit: float) -> void:
	var age := float(tick)
	var arrived := smoothstep(0.0, 17.0, age)
	var dip := smoothstep(42.0, float(SYNC_FRAMES - 1), age)
	draw_rect(Rect2(Vector2.ZERO, screen), Color(INK, 0.62 * arrived))
	var middle := screen * Vector2(0.5, 0.47)
	var panel_size := Vector2(minf(301.0 * unit, screen.x * 0.40), 178.0 * unit)
	var gap := lerpf(190.0, 3.0, arrived) * unit
	var left := Rect2(middle - Vector2(panel_size.x + gap, panel_size.y * 0.5), panel_size)
	var right := Rect2(middle + Vector2(gap, -panel_size.y * 0.5), panel_size)
	_draw_frame(left, unit, arrived, Color("#4b393c"), Color("#ffcfac"))
	_draw_frame(right, unit, arrived, Color("#173a50"), ICE)
	draw_texture_rect_region(TRAINER, left.grow(-8.0 * unit), TRAINER_FACE, Color(WHITE, arrived), false, true)
	draw_texture_rect_region(GRENINJA_PORTRAIT, right.grow(-8.0 * unit), GRENINJA_FACE,
		Color(WHITE, arrived), false, true)
	var pulse := smoothstep(15.0, 22.0, age) * (1.0 - smoothstep(25.0, 39.0, age))
	draw_rect(Rect2(middle.x - unit, left.position.y + 9.0 * unit, 2.0 * unit,
		panel_size.y - 18.0 * unit), Color(ICE, pulse))
	draw_rect(Rect2(Vector2.ZERO, screen), Color(ICE, 0.19 * pulse))
	draw_rect(Rect2(Vector2.ZERO, screen), Color(INK, dip))


func _draw_frame(box: Rect2, unit: float, opacity: float, fill: Color, edge: Color) -> void:
	var bounds := Rect2(box.position.round(), box.size.round())
	draw_rect(Rect2(bounds.position + Vector2(4, 5) * unit, bounds.size), Color(INK, opacity * 0.70))
	draw_rect(bounds, Color(INK, opacity))
	draw_rect(bounds.grow(-2.0 * unit), Color(edge, opacity))
	draw_rect(bounds.grow(-4.0 * unit), Color(FRAME, opacity))
	draw_rect(bounds.grow(-7.0 * unit), Color(fill, opacity))
