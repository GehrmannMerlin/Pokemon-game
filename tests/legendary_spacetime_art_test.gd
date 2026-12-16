extends SceneTree
## Verify the real projected primitive stream without needing the 3D arena.
const ART := "res://scenes/playtest/legendary_spacetime_art.gd"
const WARP := "res://scenes/playtest/legendary_spacetime_warp.gd"


class Recorder:
	var count := 0
	var valid := true
	var extent := Rect2()
	var connected := false
	var expected := Vector2.INF

	func check(points: PackedVector2Array, color: Color, w: float) -> void:
		valid = valid and w > 0 and color.a > 0 and color.a <= 1
		if count == 0:
			extent = Rect2(points[0], Vector2.ZERO)
		for pt in points:
			valid = valid and pt.is_finite()
			if pt.distance_to(expected) < .01:
				connected = true
			extent = extent.expand(pt)
		count += 1

	func draw_polyline(points: PackedVector2Array, color: Color, w: float, _aa := false) -> void:
		valid = valid and points.size() >= 2
		check(points, color, w)

	func draw_line(a: Vector2, b: Vector2, color: Color, w: float, _aa := false) -> void:
		check(PackedVector2Array([a, b]), color, w)

	func draw_circle(p: Vector2, r: float, color: Color, _filled := true, _w := -1.0, _aa := false) -> void:
		check(PackedVector2Array([p - Vector2.ONE*r, p + Vector2.ONE*r]), color, r)

	func draw_colored_polygon(points: PackedVector2Array, color: Color) -> void:
		valid = valid and not Geometry2D.triangulate_polygon(points).is_empty()
		check(points, color, 1)


var failures := 0
var samples := 0
var max_count := 0
var art: GDScript


func _initialize() -> void:
	if not ResourceLoader.exists(ART) or not ResourceLoader.exists(WARP):
		printerr("Missing legendary time-space art or its screen pass")
		quit(1)
		return
	art = load(ART)
	var warp_script: GDScript = load(WARP)
	if not art.can_instantiate() or not warp_script.can_instantiate():
		quit(1)
		return
	var warp = warp_script.new()
	for key: String in ["roar_of_time", "spacial_rend"]:
		for k: float in [.30, .455, .72, 1.9]:
			for i in 8:
				_case(key, k, Vector2.from_angle(i * TAU / 8), warp)
	warp.free()
	print("Legendary time/space: ", samples, " samples, peak ", max_count, ", failures=", failures)
	quit(int(failures > 0))


func _check(ok: bool, msg: String) -> void:
	if not ok:
		if failures < 8: printerr(msg)
		failures += 1


func _draw(fx: Dictionary) -> Recorder:
	var recorder := Recorder.new()
	recorder.expected = fx.path[1]
	art.draw_fx(recorder, fx)
	_check(recorder.valid and recorder.count < 390, "%s/%s bad primitive or budget: %d, t=%s" % [fx.key, fx.phase, recorder.count, fx.t])
	max_count = maxi(max_count, recorder.count)
	samples += 1
	return recorder


func _case(key: String, k: float, d: Vector2, warp) -> void:
	var p := Vector2(240, 314)
	var head := p + 700 * k * d
	var elbow := p + (340 * d + 60 * d.orthogonal()) * k
	var path := PackedVector2Array([p, elbow, elbow, head])
	var fx := {"key":key, "phase":"windup", "origin":p, "head":head, "dir":d,
		"age":0, "t":0.0, "scale":k, "alpha":1.0, "bounds":Rect2(0,0,896,640), "path":path,
		"guards":PackedVector2Array([p, head]), "warp":warp}
	for state: String in ["windup", "flight", "hit", "miss", "clash"]:
		fx.phase = state
		for i in 12:
			warp.clear_frame()
			_check(not warp.visible, "warp visible after reset")
			fx.age = i * 2
			fx.t = i / 12.0
			var r := _draw(fx)
			if i == 4:
				_check(r.count > 0, key + " missing " + state)
				if state == "flight" and key == "roar_of_time":
					_check(r.connected, "lost curved path")
				if state == "hit" or state == "flight":
					_check(warp.visible, "no active distortion")
				if state == "hit":
					_check(r.extent.size.length() > 375.0, key + " too little visual coverage")
					fx.critical = true
					_check((_draw(fx).count > r.count) == (key == "spacial_rend"), "false critical")
					fx.critical = false
				if state == "miss":
					_check(not warp.visible, "miss should not split scene")
	_check(path == PackedVector2Array([p, elbow, elbow, head]), "mutated path")
	fx.alpha = 0.0
	warp.clear_frame()
	_check(_draw(fx).count == 0 and not warp.visible, "stale alpha")
	fx.alpha = 1.0
	fx.phase = "flight"
	fx.dir = Vector2.ZERO
	fx.head = p
	fx.path = PackedVector2Array([p,p])
	_draw(fx)
