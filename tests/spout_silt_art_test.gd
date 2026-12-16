extends SceneTree
## Geometry and timing guards. The battle suite checks the single contact and
## release snapshot; this test sends those snapshots to the same draw calls.

const ART := "res://scenes/playtest/water_spout_art.gd"
const SURF := "res://scenes/playtest/surf_effect.gd"

class Probe:
	var valid := true
	var calls := 0
	var box := Rect2()
	var paths: Array[PackedVector2Array] = []

	func _put(p: Vector2, color: Color, w := 1.0) -> void:
		valid = valid and p.is_finite() and color.a >= 0.0 and color.a <= 1.0 and w > 0.0
		if calls == 0: box = Rect2(p, Vector2.ZERO)
		box = box.expand(p)

	func draw_circle(p: Vector2, r: float, color: Color, _fill := true, _w := -1.0, _aa := false) -> void:
		_put(p, color, r)
		calls += 1

	func draw_polyline(points: PackedVector2Array, color: Color, width: float, _aa := false) -> void:
		paths.append(points)
		for p in points: _put(p, color, width)
		calls += 1

	func draw_line(a: Vector2, b: Vector2, color: Color, width: float, _aa := false) -> void:
		_put(a, color, width)
		_put(b, color, width)
		calls += 1

	func draw_polygon(points: PackedVector2Array, colors: PackedColorArray) -> void:
		valid = valid and not Geometry2D.triangulate_polygon(points).is_empty()
		for p in points: _put(p, colors[0])
		calls += 1

	func draw_colored_polygon(points: PackedVector2Array, color: Color) -> void:
		draw_polygon(points, PackedColorArray([color]))

	func good() -> bool:
		return valid and calls > 0 and calls < 510


func _initialize() -> void:
	var surf := load(SURF) as GDScript
	if not ResourceLoader.exists(ART) or not surf.get_script_constant_map().has("SILT"):
		printerr("Missing spout art / silt palette")
		quit(1)
		return
	var art := load(ART) as GDScript
	var ok: bool = art.can_instantiate() and surf.SILT.size() == surf.PROFILE.size()
	for i in surf.PROFILE.size():
		var c: Color = surf.SILT[i]
		ok = ok and c.r > c.b and c.g > c.b and surf.COLORS[i].b > surf.COLORS[i].r
	var samples := 0
	for k: float in [.26,.48,1.0,1.77]:
		for i in 8:
			var heading := Vector2.from_angle(i * TAU / 8.0)
			for hp: float in [.01,.50,1]:
				var body := Vector2(325.0, 340.0)
				var tip := body + heading * 710.0 * k
				for age: int in [0,1,6,11,15,22]:
					var t := age / 24.0
					var charge := Probe.new()
					var hit := Probe.new()
					var flow := Probe.new()
					art.draw_charge(charge, body, tip, k, t, age, hp)
					art.draw_hit(hit, tip, heading, k, t, age, hp)
					var head := body.lerp(tip, t)
					art.draw_stream(flow, body, head, k, age, age + 44, 1.0, hp)
					if not (charge.good() and flow.good() and hit.good() and flow.box.grow(k * 20).has_point(head)):
						printerr("Bad water geometry ",[k,i,hp,age,charge.calls,flow.calls,hit.calls])
						ok = false
					samples += 3
				var off := Probe.new()
				art.draw_stream(off, body, tip, k, 19, 63, 0.0, hp)
				art.draw_hit(off, tip, heading, k, 1.0, 80, hp)
				ok = ok and off.calls == 0
		# Full and depleted HP differ in rise as well as spray radius.
		var prev := 0.0
		for hp: float in [.01,.50,1]:
			var p := Probe.new()
			art.draw_stream(p, Vector2.ZERO, Vector2.RIGHT * 610 * k, k, 16, 55, 1.0, hp)
			var rise := -p.box.position.y / k
			ok = ok and rise > prev + 19 and rise < 380
			prev = rise
	print("Water Spout / Muddy Water: ",samples," draw samples ", "PASS" if ok else "FAIL")
	quit(int(not ok))
