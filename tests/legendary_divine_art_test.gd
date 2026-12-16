extends SceneTree
## Real drawing API contract, including non-square play areas, zero-length casts,
## stationary Judgment lock, projected ellipse and distinct, separated pulse lanes.
const ART := "res://scenes/playtest/legendary_divine_art.gd"


class Probe:
	var valid := true
	var count := 0
	var runs: Array[PackedVector2Array] = []
	var extent := Rect2()
	var max_w := 0.0
	var sheet_faces := 0
	var colors: Array[Color] = []
	var run_colors: Array[Color] = []

	func record(points: PackedVector2Array, color: Color) -> void:
		if count == 0:
			extent = Rect2(points[0], Vector2.ZERO)
		for p in points:
			valid = valid and p.is_finite()
			extent = extent.expand(p)
		colors.append(color)
		valid = valid and color.a > 0 and color.a <= 1
		count += 1

	func draw_polygon(points: PackedVector2Array, colors_in: PackedColorArray) -> void:
		if points.size() == 3: sheet_faces += 1
		valid = valid and points.size() == colors_in.size()
		for c in colors_in:
			valid = valid and c.a >= 0 and c.a <= 1
		valid = valid and not Geometry2D.triangulate_polygon(points).is_empty()
		record(points, colors_in[0] if colors_in[0].a > 0 else colors_in[-1])

	func draw_colored_polygon(points: PackedVector2Array, c: Color) -> void:
		valid = valid and not Geometry2D.triangulate_polygon(points).is_empty()
		record(points, c)

	func draw_polyline(points: PackedVector2Array, c: Color, width: float, _aa := false) -> void:
		valid = valid and points.size() >= 2 and width > 0
		runs.append(points)
		run_colors.append(c)
		max_w = maxf(max_w, width)
		record(points, c)

	func draw_circle(p: Vector2, r: float, c: Color, _fill := true, _w := -1.0, _aa := false) -> void:
		valid = valid and r > 0
		record(PackedVector2Array([p]), c)

	func draw_texture_rect(texture: Texture2D, rect: Rect2, _tile: bool, c: Color) -> void:
		valid = valid and texture != null and rect.has_area()
		record(PackedVector2Array([rect.position, rect.end]), c)


var art: GDScript
var draws := 0
var peak := 0
var failures := 0


func _initialize() -> void:
	if not ResourceLoader.exists(ART):
		printerr("Missing paired legendaries renderer")
		quit(1)
		return
	art = load(ART)
	if not art.can_instantiate():
		quit(1)
		return
	for key: String in ["judgment", "origin_pulse"]:
		for area: Vector2 in [Vector2(504,436), Vector2(896,640), Vector2(1440,696)]:
			for scale: float in [.27, .46, .95]:
				for i in 8:
					_case(key, Rect2(Vector2(7,62),area), scale, Vector2.from_angle(i*TAU/8))
	print("Legendary divine art: ", draws, " draws, peak=", peak, ", failures=", failures)
	quit(int(failures > 0))


func _check(ok: bool, reason: String) -> void:
	if ok: return
	if failures < 9: printerr(reason)
	failures += 1


func _render(fx: Dictionary) -> Probe:
	var probe := Probe.new()
	art.draw_fx(probe, fx)
	peak = maxi(peak,probe.count)
	draws += 1
	_check(probe.valid and probe.count <= 470, "%s/%s invalid or over budget: %s" % [fx.key,fx.phase,probe.count])
	return probe


func _case(key: String, bounds: Rect2, k: float, d: Vector2) -> void:
	var p := bounds.get_center() - d*210*k
	var q := p + d*420*k
	var shape := PackedVector2Array()
	var front := PackedVector2Array()
	for i in 48:
		shape.append(q + Vector2.from_angle(TAU*i/48)*Vector2(122,88)*k)
	for i in 7:
		front.append(q + d.orthogonal()*(i-3)*47*k)
	var fx := {"key":key, "origin":p, "head":q, "target_center":q - Vector2.DOWN*22*k,
		"t":0.0, "age":0, "scale":k, "dir":d, "bounds":bounds, "color":Color("ed3768"),
		"alpha":1.0, "shape":shape if key == "judgment" else PackedVector2Array(),
		"front":front, "path":PackedVector2Array([p, p, (p+q)*.5+d.orthogonal()*42*k, q])}
	fx["pulse_focus"] = q
	fx["pulse_ground"] = q+Vector2.DOWN*12*k
	fx["convergence"] = .2
	var saved := fx.duplicate(true)
	for phase: String in ["windup", "flight", "clash", "hit", "miss"]:
		fx.phase = phase
		for age in [0, 3, 11, 18, 23]:
			fx.t = age/23.0
			fx.age = age
			var r := _render(fx)
			if age != 11: continue
			_check(r.count > 0, key+" empty "+phase)
			if phase == "flight" or phase == "windup":
				_check(r.extent.size.x >= .82*bounds.size.x, key+" lost full screen treatment")
			if key == "origin_pulse" and phase == "flight":
				var starts := {}
				var tips := {}
				var early_span := _beam_span(r,d,q,starts,tips)
				_check(starts.size() == 7 and tips.size() == 7 and early_span > 16, "Seven distinct launch arcs")
				fx.convergence = .91
				var close := _render(fx)
				var close_span := _beam_span(close,d,q,{}, {})
				_check(close_span > 0 and close_span < early_span*.25, "Travel does not progressively converge")
				fx.convergence = saved.convergence
			if key == "origin_pulse" and phase == "clash":
				var tips := {}
				var starts := {}
				_beam_span(r,d,q,starts,tips)
				_check(starts.size() == 7 and tips.size() == 1 and tips.has(q), "Clash must converge at projectile seam, not target")

			if phase == "flight" and key == "judgment":
				var ring := false
				for run in r.runs:
					if run.size() == shape.size()+1 and run[0] == shape[0] and run[-1] == shape[0] and run[25] == shape[25]:
						ring = true
				_check(ring, "No closed fixed projected Judgment footprint")
				fx.color = Color("157aff")
				_check(_render(fx).colors != r.colors, "No plate response")
				fx.color = Color("#eff4e5")
				var normal := _render(fx).colors
				fx.color = Color("#bccbdc")
				_check(_render(fx).colors != normal, "Steel Plate indistinguishable from neutral")
				fx.color = saved.color
	_check(fx.front == saved.front and fx.shape == saved.shape and fx.path == saved.path, "mutated live arrays")
	fx.phase = "hit"
	fx.t = .18
	var hit := _render(fx)
	if key == "origin_pulse":
		var starts := {}
		var tips := {}
		_beam_span(hit,d,fx.target_center,starts,tips)
		_check(starts.size() == 7 and tips.size() == 1 and tips.has(fx.target_center), "All beams must end at one actual contact point: %s %s" % [starts.size(),tips.keys()])
		_check(hit.sheet_faces >= 52, "Impact is not a cohesive translucent water crown")
	fx.phase = "miss"
	var miss := _render(fx)
	_check(hit.count > miss.count and miss.sheet_faces == 0, "miss must not create a hit")
	fx.phase = "flight"
	fx.head = p
	fx.dir = Vector2.ZERO
	fx.path = PackedVector2Array()
	fx.shape = PackedVector2Array()
	fx.front = PackedVector2Array()
	_render(fx)
	fx.alpha = 0.0
	_check(_render(fx).count == 0, "expired FX")


# Main narrow white caps only; layered glows and foam don't count as beams.
func _beam_span(r: Probe, d: Vector2, center: Vector2, starts: Dictionary, tips: Dictionary) -> float:
	var span := 0.0
	for i in r.runs.size():
		var run := r.runs[i]
		if run.size() < 18 or run.size() > 25 or run[0].distance_to(run[-1]) < 60: continue
		if not Color(r.run_colors[i],1).is_equal_approx(Color("#e8ffff")): continue
		if run[0].direction_to(run[-1]).dot(d) < .62: continue
		# Secondary foam shares a start with its parent. Its tip can be equal;
		# it must not contribute a separate target.
		starts[run[0]] = true
		tips[run[-1]] = true
		span = maxf(span, absf((run[-1]-center).dot(d.orthogonal())))
	return span
