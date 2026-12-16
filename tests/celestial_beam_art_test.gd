extends SceneTree
## Inspect exactly the primitives submitted to the battle canvas. No battle RNG,
## camera dependence, or framebuffer is required to test the effect contract.

const ART := "res://scenes/playtest/celestial_beam_art.gd"


class Probe:
	var valid := true
	var count := 0
	var lines: Array[PackedVector2Array] = []
	var discs: Array[Vector2] = []
	var bounds := Rect2()
	var width := 0.0

	func check(points: PackedVector2Array, color: Color, w: float) -> void:
		valid = valid and w > 0 and color.a > 0 and color.a <= 1
		if count == 0:
			bounds = Rect2(points[0], Vector2.ZERO)
		for pt in points:
			valid = valid and pt.is_finite()
			bounds = bounds.expand(pt)
		count += 1

	func draw_polyline(points: PackedVector2Array, color: Color, w: float, _aa := false) -> void:
		valid = valid and points.size() >= 2
		lines.append(points)
		width = maxf(width, w)
		check(points, color, w)

	func draw_line(a: Vector2, b: Vector2, color: Color, w: float, _aa := false) -> void:
		check(PackedVector2Array([a, b]), color, w)

	func draw_circle(p: Vector2, r: float, color: Color, _fill := true, _w := -1.0, _aa := false) -> void:
		discs.append(p)
		check(PackedVector2Array([p - Vector2.ONE * r, p + Vector2.ONE * r]), color, r)

	func draw_colored_polygon(points: PackedVector2Array, color: Color) -> void:
		valid = valid and not Geometry2D.triangulate_polygon(points).is_empty()
		check(points, color, 1.0)


var art: GDScript
var batches := 0
var peak := 0
var failures := 0


func _initialize() -> void:
	if not ResourceLoader.exists(ART):
		printerr("Missing celestial beam renderer")
		quit(1)
		return
	art = load(ART)
	if not art.can_instantiate():
		quit(1)
		return
	for key: String in ["solar_beam", "aurora_beam", "moonblast"]:
		for k: float in [.28, .52, 1.0, 1.85]:
			for i in 8:
				_case(key, k, Vector2.from_angle(TAU * i / 8.0))
	print("Celestial beam art: 96 cases, ", batches, " draws, peak ", peak, " primitives, failures=", failures)
	quit(int(failures > 0))


func _check(ok: bool, label: String) -> void:
	if not ok:
		if failures < 12:
			printerr(label)
		failures += 1


func _render(fx: Dictionary) -> Probe:
	var probe := Probe.new()
	art.draw(probe, fx)
	batches += 1
	peak = maxi(peak, probe.count)
	_check(probe.valid and probe.count < 260, fx.key + " invalid geometry or over budget: " + str(probe.count))
	return probe


func _case(key: String, k: float, d: Vector2) -> void:
	var p := Vector2(433, 218)
	var head := p + d * 820 * k
	var bend := p + (d * 410 + d.orthogonal() * 102) * k
	var path := PackedVector2Array([p, p, bend, head])
	var fx := {"key":key, "phase":"windup", "origin":p, "dir":d, "head":head, "scale":k,
		"rise":38 * k, "t":0.0, "age":0, "alpha":1.0}
	for age in 12:
		fx.age = age
		fx.t = age / 11.0
		var cast := _render(fx)
		_check(cast.count > 0 and cast.bounds.size.length() < 415 * k, key + " telegraph")
	if key == "solar_beam":
		fx.phase = "charge"
		fx.t = .48
		var charge := _render(fx)
		_check(charge.count > 20 and charge.bounds.size.length() < 480 * k, key + " gathered at source")
		fx.phase = "stored"
		var stored := _render(fx)
		fx.ready = true
		var ready := _render(fx)
		_check(stored.count > 0 and stored.count < ready.count and ready.bounds.size.length() < 210 * k, key + " ready")
	fx.phase = "beam"
	fx.path = path
	for age in [0, 4, 12, 23, 42]:
		fx.age = age
		var beam := _render(fx)
		var connected := false
		for line in beam.lines:
			if line[-1].distance_to(head) > .01:
				continue
			if key == "moonblast":
				if line[0].y > p.y - 55 * k or not beam.discs.has(line[0]):
					continue
			elif line[0].distance_to(p) > .01:
				continue
			for pt in line:
				if pt.distance_to(bend) < .01:
					connected = true
		_check(connected and fx.path == PackedVector2Array([p, p, bend, head]), key + " continuous, immutable path")
		if key == "solar_beam":
			fx.reduced = true
			_check(_render(fx).width < beam.width, key + " weather")
			fx.reduced = false
	fx.alpha = 0.0
	_check(_render(fx).count == 0, key + " no stale stream")
	fx.alpha = 1.0
	fx.path = PackedVector2Array()
	fx.head = p
	_render(fx)
	fx.head = head
	fx.phase = "hit"
	for i in 12:
		fx.t = i / 12.0
		var hit := _render(fx)
		_check(hit.count > 0 and hit.bounds.size.length() < 435 * k and hit.bounds.grow(k * 20).has_point(head), key + " localized hit")
	fx.t = .65
	var basic := _render(fx)
	fx.stat_down = true
	var lowered := _render(fx)
	_check((lowered.count > basic.count) == (key != "solar_beam"), key + " stat feedback")

