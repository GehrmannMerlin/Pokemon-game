extends SceneTree
## Test only the visual contract: never simulate a second combat/target query here.
const ART_PATH := "res://scenes/playtest/discharge_art.gd"
const FLOOR := preload("res://scenes/playtest/arena_art.gd").FLOOR
const RADIUS := 300.0
var samples := 0
var shapes := 0

class Canvas:
	var polys := []
	var lines := []
	func draw_colored_polygon(points: PackedVector2Array, color: Color) -> void:
		polys.append([points, color])
	func draw_polyline(points: PackedVector2Array, color: Color, width: float) -> void:
		lines.append([points, color, width])


class View:
	var k: float
	func screen_scale(_pos: Vector2) -> float:
		return k
	func screen_point(pt: Vector2, height := 0.0) -> Vector2:
		return Vector2(pt.x, pt.y * .72 - height) * k


func _initialize() -> void:
	if not ResourceLoader.exists(ART_PATH):
		printerr("Discharge missing its dedicated radial artist")
		quit(1)
		return
	var art := load(ART_PATH) as GDScript
	var ok := art != null and art.can_instantiate() and _footprint(art) and _screen(art)
	print("Discharge artist samples=", samples, " shapes=", shapes, " OK=", ok)
	quit(int(not ok))


func _valid(output: Canvas) -> bool:
	samples += 1
	for shape in output.polys + output.lines:
		shapes += 1
		var points: PackedVector2Array = shape[0]
		var color: Color = shape[1]
		if color.a <= 0 or color.a > 1: return false
		for p in points:
			if not p.is_finite(): return false
		if shape.size() == 2 and Geometry2D.triangulate_polygon(points).is_empty():
			printerr("Untriangulable: ", points)
			return false
		if shape.size() == 3 and (points.size() < 2 or shape[2] <= 0): return false
	return true


func _event(center: Vector2, phase: String, progress: float) -> Dictionary:
	return {"ground_point":center, "radius":RADIUS, "phase":phase, "sprite_scale":1.0,
		"lift":0.0, "progress":progress, "left":roundi((1-progress)*22), "max":22}


func _footprint(art: GDScript) -> bool:
	for p: Vector2 in [FLOOR.get_center(), FLOOR.position, FLOOR.end, Vector2(132.5,144.8),
			Vector2(792.2,1023.0), Vector2(1458,430), Vector2(1614,869), Vector2(422,440)]:
		var edge := []
		for phase in ["windup", "cast"]:
			for frame in [0, 1, 5, 12, 17, 21, 22]:
				var canvas := Canvas.new()
				art.draw_ground(canvas, _event(p, phase, float(frame) / 22))
				if not _valid(canvas): return false
				if phase == "cast" and frame == 22 and not canvas.polys.is_empty(): return false
				var rim := []
				for shape in canvas.polys + canvas.lines:
					for v: Vector2 in shape[0]:
						if not FLOOR.grow(.01).has_point(v) or p.distance_to(v) > RADIUS + .01:
							printerr("Discharge spill: ", v, " from ", p)
							return false
						if absf(p.distance_to(v)-RADIUS) < .01 and not rim.has(v): rim.append(v)
				if phase == "windup" and frame == 21: edge = rim
				if phase == "cast" and frame == 0:
					if edge.size() < 18 or not edge.all(func(v): return rim.has(v)):
						printerr("Discharge damage and warning radii differ")
						return false
	return true


func _screen(art: GDScript) -> bool:
	var view := View.new()
	for k: float in [.26, .6, 1.42]:
		view.k = k
		for p: Vector2 in [FLOOR.get_center(), FLOOR.position, FLOOR.end, Vector2(490,960)]:
			for h: float in [0.0, 147.0]:
				for phase in ["windup", "cast", "hit", "status"]:
					var duration: int = art.LIFE.get(phase, 14)
					var peak := 0
					for age in duration + 1:
						var f := {"position": p, "height": h, "sprite_scale":1.2, "visible":true, "major":"麻痹", "hp":3}
						var event := _event(p, phase, float(age)/duration)
						event.merge({"left":duration-age, "max":duration, "lift":h, "target_height":147.0-h,
							"target_point":p.move_toward(FLOOR.get_center()+Vector2(0,160),240.0),
							"target_scale":1.1, "fighter":f}, true)
						var canvas := Canvas.new()
						art.draw_event(canvas, view, event)
						if not _valid(canvas): return false
						if age == 0 and phase == "cast":
							peak = canvas.lines.size()
							if peak < 8: return false
							var repeat := Canvas.new()
							art.draw_event(repeat, view, event)
							if repeat.lines != canvas.lines or repeat.polys != canvas.polys: return false
						if age == duration and phase != "windup" and not (canvas.lines + canvas.polys).is_empty(): return false
						if phase == "cast" and age == duration - 1 and canvas.lines.size() >= peak: return false
						if age == 3 and phase == "status":
							if canvas.lines.is_empty(): return false
							f.major = ""
							var cleared := Canvas.new()
							art.draw_event(cleared, view, event)
							if not (cleared.lines + cleared.polys).is_empty(): return false
	return true
