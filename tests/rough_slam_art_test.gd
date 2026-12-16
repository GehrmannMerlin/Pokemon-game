extends SceneTree
## Screen-space regression for both close artists. Doesn't trigger or simulate any hits.
const ART := "res://scenes/playtest/rough_slam_art.gd"
var cels := 0
var polygons := 0


func _initialize() -> void:
	if not ResourceLoader.exists(ART):
		printerr("Play Rough / Body Slam artist is missing")
		quit(1)
		return
	var art := load(ART) as GDScript
	var ok := art != null and art.can_instantiate() and _motion(art) and _inspect(art)
	print("Rough / Slam: ", cels, " cels, ", polygons, " polygons, OK=", ok)
	quit(int(not ok))


func _motion(art: GDScript) -> bool:
	# Two opposite feints and a single return to the floor at contact.
	if not (art.feint(.2) > 10 and art.feint(.6) < -10 and art.feint(1.0) == 0): return false
	if art.slam_lift(0) != 0 or art.slam_lift(1) != 0: return false
	var peak: float = art.slam_lift(.58)
	if peak < 60 or peak > 87: return false
	var h := 0.0
	for i in 13:
		var next: float = art.slam_lift(i / 12.0)
		if next < 0 or (i <= 7 and next < h) or (i >= 8 and next >= h): return false
		h = next
	return peak - art.slam_lift(.75) < art.slam_lift(.75) - art.slam_lift(1.0)


func _inspect(art: GDScript) -> bool:
	var p := Vector2(716, 421)
	for style in ["play_rough", "body_slam"]:
		if not art.wake(style, p, p, 1, 0, 12, 0).is_empty(): return false
		for i in 8:
			var d := Vector2.from_angle(TAU * i / 8)
			for k: float in [.28, .64, 1., 1.85]:
				var target := p + d * 450 * k
				var fx := {"style":style, "origin":p, "ground":p + Vector2.DOWN*28*k,
					"target":target, "forward":d, "scale":k}
				for j in 25:
					var t := j / 24.0
					var wake: Array = art.wake(style, p, p+d*34*k, k, t, 29*j, 34)
					if not _valid(wake, p, k, 99, j == 24):
						printerr("Bad wake ", [style, i, k, j])
						return false
					for phase in ["windup", "rush", "cast", "hit", "status", "miss"]:
						fx.progress = t
						fx.close = t
						fx.phase = phase
						var ops: Array = art.geometry(fx)
						# A whiff never paints anything at the target. Explicit status
						# events alone can carry the paralysis/attack-drop palette.
						var center := target if phase in ["hit", "status"] else p
						var radius := 68 if phase == "status" else 168
						var empty: bool = phase == "miss" or j == 24 and phase != "windup"
						if not _valid(ops, center, k, radius, empty):
							printerr("Bad cel ", [style, phase, i, k, j])
							return false
						var proc_color: Color = art.VIOLET if style == "play_rough" else art.VOLT
						var proc := false
						for op in ops:
							if Color(op.color, 1.0) == proc_color: proc = true
						if proc != (phase == "status" and not empty): return false
	return true


func _valid(ops: Array, p: Vector2, k: float, radius: float, empty: bool) -> bool:
	cels += 1
	if ops.is_empty() != empty: return false
	for op in ops:
		if op.color.a <= 0 or op.color.a > 1: return false
		var points: PackedVector2Array
		if op.kind == "poly":
			polygons += 1
			points = op.points
			if Geometry2D.triangulate_polygon(points).is_empty():
				printerr("Invalid polygon ", points)
				return false
		elif op.kind == "line" and op.width > 0 and op.a != op.b:
			points = PackedVector2Array([op.a, op.b])
		else:
			return false
		for v in points:
			if not v.is_finite() or (v-p).length() > radius*k:
				printerr("Outside cel ", (v-p)/k)
				return false
	return true
