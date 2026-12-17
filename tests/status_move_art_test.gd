extends SceneTree

const Art = preload("res://scenes/playtest/status_move_art.gd")
const Arena = preload("res://scenes/playtest/arena_art.gd")
var failures := 0
var draws := 0

func _initialize() -> void:
	var layer := Node2D.new()
	root.add_child.call_deferred(layer)
	layer.draw.connect(func(): _draw_all(layer))
	call_deferred("_verify")

func _verify() -> void:
	var center := Arena.FLOOR.get_center()
	var pulse := Art.wave_geometry(center, 337.52, 0.43)
	_check(pulse.size() == 3, "three visible colour ripples")
	_check(Art.wave_geometry(center, 337.52, 2.0).is_empty(), "healing waves expire")
	for p in [center, Arena.FLOOR.position, Arena.FLOOR.end, Vector2(Arena.FLOOR.position.x, center.y)]:
		for t in [0.11, 0.34, 0.5, 0.65]:
			for ring in Art.wave_geometry(p, 675.0, t):
				var dest: Rect2 = ring.dest
				var src: Rect2 = ring.src
				_check(Arena.FLOOR.encloses(dest), "ring texture is clipped to playable bounds")
				_check(Rect2(0, 0, 768, 768).grow(0.001).encloses(src), "source UV rectangle stays in texture")
				_check(absf(src.size.aspect() - dest.size.aspect()) < 0.001, "clip preserves aspect ratio")
	await process_frame
	# Headless Godot import is sufficient for clipping and texture preloads; GPU draw dispatch
	# is additionally checked when this script is run with a rendering display.
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		_check(draws > 0, "all move drawing entry points reached")
	print("StatusMoveArt: ", failures, " failures")
	quit(failures)

func _check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error(label)

func _draw_all(layer: CanvasItem) -> void:
	var p := Arena.FLOOR.get_center()
	Art.draw_heal_wave(layer, p, 337.52, 0.41)
	Art.draw_heal_received(layer, p, 0.16)
	Art.draw_aqua(layer, p, 1.0, 0.7, false)
	Art.draw_aqua(layer, p, 1.0, 0.7, true)
	Art.draw_aqua_received(layer, p, 0.14)
	Art.draw_roost_landing(layer, p, 0.3)
	Art.draw_roost(layer, p, 0.45, false)
	Art.draw_roost(layer, p, 0.1, true)
	Art.draw_light_screen(layer, p, Vector2.RIGHT, 1.0, 0.13)
	Art.draw_light_screen(layer, p, Vector2.RIGHT, 1.0, 0.10, true)
	Art.draw_protect(layer, p, 1.0, 0.14)
	draws += 1
