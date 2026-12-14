extends RefCounted

const Arena = preload("res://scenes/playtest/arena_perspective.gd")
const Fighter = preload("res://scenes/playtest/fighter.gd")
const CELL := Vector2(128, 128)
const COLUMNS := 4
const FLIGHT_LIFT := 30.0
const FIREBALL_CEL := 3
const IMPACT_FRAMES := 27
const IMPACT_CELS := [4, 5, 6, 7, 12, 13, 14, 15]
const IMPACT_CEL_END_TICKS := [1, 2, 4, 11, 13, 16, 21, IMPACT_FRAMES]


static func muzzle_offset(fighter: Fighter) -> Vector3:
	var muzzle: Vector2 = fighter.species.get("flame_muzzle", Vector2(12.0, -20.0))
	var horizontal: Vector2 = fighter.facing * muzzle.x * fighter.sprite_scale
	return Vector3(horizontal.x, horizontal.y, -muzzle.y * fighter.sprite_scale)


static func draw_charge(canvas: CanvasItem, view: Arena, fighter: Fighter, elapsed: int) -> void:
	var move: Dictionary = fighter.moves[fighter.action_slot]
	var progress := float(elapsed) / maxf(1.0, elapsed + fighter.windup_left)
	var index := mini(3, floori(progress * 4.0))
	var mouth := muzzle_offset(fighter)
	var point: Vector2 = fighter.position + Vector2(mouth.x, mouth.y)
	_draw_cel(canvas, view, move.fire_blast_frames, index, point, fighter.height + mouth.z, 130.0)


static func draw_flight(canvas: CanvasItem, view: Arena, effect: Dictionary, age: int) -> void:
	var growth := smoothstep(0.0, 4.0, float(age))
	var offset: Vector3 = effect.fire_blast_launch_offset * (1.0 - growth)
	var point: Vector2 = effect.position + Vector2(offset.x, offset.y)
	var lift := float(effect.height) + FLIGHT_LIFT + offset.z
	var diameter := lerpf(130.0, 258.0 + 11.0 * sin(float(age) * 0.62), growth)
	_draw_cel(canvas, view, effect.move.fire_blast_frames, FIREBALL_CEL, point, lift, diameter)


static func draw_impact(canvas: CanvasItem, view: Arena, burst: Dictionary) -> void:
	var age := int(burst.max) - int(burst.left)
	var index: int = IMPACT_CELS[IMPACT_CEL_END_TICKS.bsearch(age, false)]
	var diameter := lerpf(174.0, 202.0, smoothstep(0.0, 4.0, float(age)))
	_draw_cel(canvas, view, burst.texture, index, burst.position, float(burst.height) + FLIGHT_LIFT, diameter)


static func _draw_cel(canvas: CanvasItem, view: Arena, atlas: Texture2D, index: int,
		point: Vector2, lift: float, diameter: float) -> void:
	var position := view.screen_point(point, lift).round()
	var size := Vector2.ONE * diameter * view.screen_scale(point)
	var origin := Vector2(index % COLUMNS, floori(float(index) / COLUMNS)) * CELL
	canvas.draw_texture_rect_region(atlas, Rect2(position - size * 0.5, size),
		Rect2(origin, CELL), Color.WHITE, false, true)
