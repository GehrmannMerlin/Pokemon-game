extends SceneTree
## Draw through the public API. This artist must not infer hits or status.
const ART := "res://scenes/playtest/body_slam_art.gd"
const FLOOR := preload("res://scenes/playtest/arena_art.gd").FLOOR
var polygons := 0
var cels := 0


class Canvas:
	var shapes := []
	var images := []
	func draw_colored_polygon(points: PackedVector2Array, color: Color) -> void:
		shapes.append({"points": points, "color": color})
	func draw_texture_rect_region(texture, dst: Rect2, src: Rect2, color: Color) -> void:
		images.append({"texture": texture, "dst": dst, "src": src, "color": color})


class View:
	var k: float
	func screen_scale(_p: Vector2) -> float:
		return k
	func screen_point(p: Vector2, h := 0.0) -> Vector2:
		return Vector2(p.x, p.y * .72 - h) * k


func _initialize() -> void:
	if not ResourceLoader.exists(ART):
		printerr("Body Slam is missing a dedicated leap/landing artist")
		quit(1)
		return
	var art := load(ART) as GDScript
	var ok := art != null and art.can_instantiate() and _footprint(art) and _screen(art)
	print("Body Slam: ", cels, " cels, ", polygons, " polygons, OK=", ok)
	quit(int(not ok))


func _valid(canvas: Canvas) -> bool:
	cels += 1
	for shape in canvas.shapes:
		polygons += 1
		if shape.color.a <= 0 or shape.color.a > 1: return false
		if Geometry2D.triangulate_polygon(shape.points).is_empty():
			printerr("Bad polygon: ", shape.points)
			return false
		for p: Vector2 in shape.points:
			if not p.is_finite(): return false
	return true


func _flight(center: Vector2, r: float, tick: int) -> Dictionary:
	return {"elapsed": tick, "takeoff": 6, "apex": 24, "landing": 42, "origin": FLOOR.get_center(),
		"center": center, "radius": r, "committed": tick >= 24}


func _footprint(art: GDScript) -> bool:
	for center: Vector2 in [FLOOR.get_center(), FLOOR.position, FLOOR.end, Vector2(124, 456),
			Vector2(1641, 234), Vector2(920, 142), Vector2(462, 480), Vector2(133.75, 924.5)]:
		var radius := 340.0 if FLOOR.grow(-339).has_point(center) else 680.0
		var warning := []
		for tick in [6, 15, 24, 41, 42, 43, 48, 57, 65, 66]:
			var canvas := Canvas.new()
			var state := _flight(center, radius, tick)
			state.max = 24
			state.left = 66 - tick
			art.draw_footprint(canvas, state, tick >= 42)
			if not _valid(canvas): return false
			var edge := []
			for shape in canvas.shapes:
				for p: Vector2 in shape.points:
					if not FLOOR.grow(.01).has_point(p) or p.distance_to(center) > radius + .01:
						printerr("Spill: ", [center, radius, tick, p])
						return false
					if absf(p.distance_to(center) - radius) < .01 and not p in edge: edge.append(p)
			if tick == 41: warning = edge
			if tick == 42 and (warning.size() < 16 or not warning.all(func(p): return p in edge)): return false
			if tick == 66 and not canvas.shapes.is_empty(): return false
	return true


func _screen(art: GDScript) -> bool:
	var view := View.new()
	var center := FLOOR.get_center()
	var f := {"ANCHOR": Vector2(64, 83), "position": center, "height": 170.0, "visible": true,
		"visual": {"visible": true, "scale": Vector2.ONE, "flip_h": false},
		"frame": {"atlas": null, "region": Rect2(0,0,128,128)}}
	for i in 8:
		var d := Vector2.from_angle(TAU * i / 8)
		f.visual.flip_h = i % 2 == 1
		f.frame.atlas = GradientTexture2D.new()
		f.frame.region.position = Vector2(128*i, 128*(7-i))
		f.position = center - d * 90
		for k: float in [.25, .64, 1.85]:
			view.k = k
			for size: float in [.7, 1.35, 1.85]:
				f.visual.scale = Vector2(size, .87*size)
				var shadow := Canvas.new()
				art.draw_footprint(shadow, _flight(center, 340, 24), false, f)
				if shadow.images.size() != 1: return false
				var rising := Canvas.new()
				art.draw_footprint(rising, _flight(center, 0, 14), false, f)
				if rising.images.size() != 1 or not rising.shapes.is_empty(): return false
				var image: Dictionary = shadow.images.front()
				if image.texture != f.frame.atlas or image.src != f.frame.region: return false
				if (image.dst.size.x < 0) != f.visual.flip_h: return false
				for tick in [6, 10, 18, 24, 31, 40, 41]:
					var cloud := Canvas.new()
					art.draw_flight(cloud, view, f, _flight(center, 340, tick))
					if not _valid(cloud) or (tick == 40 and cloud.shapes.is_empty()): return false
				for left in 25:
					var impact := Canvas.new()
					var burst := {"source": f, "center": center, "radius": 340.0, "direction": d,
						"left": left, "max": 24, "hit": false}
					art.draw_landing(impact, view, burst)
					if not _valid(impact) or (left == 24 and impact.shapes.is_empty()): return false
					if left == 0 and not impact.shapes.is_empty(): return false
					# All foreground polygons stay entirely outside the current sprite, even
					# for wide poses. Secondary status/hit flashes belong to combat events.
					for shape in impact.shapes:
						var side := signf(shape.points[0].x - view.screen_point(center).x)
						for p: Vector2 in shape.points:
							var delta := (p - view.screen_point(center))/k
							if delta.x * side < 64 * size - .01 or delta.length() > 430: return false
					var hit := Canvas.new()
					burst.hit = true
					art.draw_landing(hit, view, burst)
					if impact.shapes != hit.shapes or not impact.images.is_empty(): return false
	return true
