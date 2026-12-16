extends SceneTree
## No combat simulation here. Exercise every drawn phase independently in all eight facings.
const Rush := preload("res://scenes/playtest/directional_rush_art.gd")
const Close := preload("res://scenes/playtest/close_technique_effect.gd")
const Fighter := preload("res://scenes/playtest/fighter.gd")
const KEYS := ["ice_fang", "zen_headbutt", "head_smash"]
var cels := 0
var polys := 0


# Separate projection from combat so the displaced anchors can be measured.
class View:
	func screen_point(p: Vector2, lift := 0.0) -> Vector2:
		return p + Vector2.UP * lift
	func screen_scale(_p: Vector2) -> float:
		return 1.0


func _initialize() -> void:
	var ok := _anchors()
	if not ok: printerr("Unexpected world attachment")
	for style: String in KEYS:
		if not _inspect(style):
			printerr("Invalid or missing rush artist: ", style)
			ok = false
	print("Fang and hammers: ", cels, " cels, ", polys, " polygons, OK=", ok)
	quit(int(not ok))


func _anchors() -> bool:
	var view := View.new()
	var f := Fighter.new()
	f.add_child(f.visual) # configure() normally owns this; no combat loadout in the projection test.
	f.hp = 5
	f.position = Vector2(40,50)
	var old := f.position
	var bite := Close.event("ice_fang","hit",f,Vector2.RIGHT)
	var frost := Close.event("ice_fang","status",f,Vector2.RIGHT)
	var zen := Close.event("zen_headbutt","hit",f,Vector2.RIGHT)
	var smash := Close.event("head_smash","hit",f,Vector2.RIGHT)
	var recoil := Close.event("head_smash","recoil",f,Vector2.RIGHT)
	var art := Close.artist("ice_fang")
	f.position += Vector2(122,7)
	f.height = 19
	var ok: bool = Close.project(view,bite).ground == f.position
	ok = ok and is_equal_approx(Close.project(view,bite).target.y, f.position.y - f.height - 24*f.sprite_scale)
	ok = ok and Close.project(view,zen).ground == old and Close.project(view,smash).ground == old
	ok = ok and art.geometry(Close.project(view,frost)).is_empty()
	frost["marker"] = "冰冻"
	ok = ok and not art.geometry(Close.project(view,frost)).is_empty()
	f.hp = 0
	ok = ok and Close.project(view,frost).is_empty() and Close.project(view,recoil).ground == f.position
	f.visible = false
	ok = ok and Close.project(view,bite).is_empty() and Close.project(view,recoil).is_empty()
	f.free()
	return ok


func _inspect(style: String) -> bool:
	if not Rush.ARTISTS.has(style) or not Close.LIFE.has(style): return false
	var artist := Close.artist(style)
	if not artist or not Rush.impact(style,Vector2.ZERO,Vector2.RIGHT,1,1,false).is_empty(): return false
	if not Rush.wake(style, Vector2.ZERO, Vector2.ZERO, 1, 0, 12).is_empty(): return false
	var p := Vector2(326, 216)
	for i in 8:
		var d := Vector2.from_angle(TAU * i / 8)
		for k: float in [.28, .55, 1.0, 1.8]:
			var target := p + d * 550 * k
			var fx := {"style":style, "origin":p, "ground":p + Vector2.DOWN*32*k,
				"target":target, "forward":d, "scale":k}
			for j in 25:
				var t := j / 24.0
				var wake := Rush.wake(style, p, p+d*34*k, k, t, 34*j, 34)
				if not _valid(wake, p, k, 120, j == 24):
					printerr("Bad wake ", [style, i, k, j])
					return false
				for phase in ["windup", "rush", "cast", "hit", "status", "recoil", "miss"]:
					fx.progress = t
					fx.close = t
					fx.phase = phase
					fx.marker = "冰冻" if style == "ice_fang" else "畏缩"
					var ops: Array = artist.geometry(fx)
					var center := target if phase in ["hit", "status"] else p
					var empty: bool = phase == "miss" or j == 24 and phase != "windup"
					empty = empty or (phase == "recoil" and style != "head_smash")
					empty = empty or (phase == "status" and style == "head_smash")
					if not _valid(ops, center, k, 175, empty):
						printerr("Bad cel ", [style, phase, i, k, j])
						return false
					if style == "ice_fang" and phase == "status" and not empty:
						fx.marker = "畏缩"
						var flinch: Array = artist.geometry(fx)
						if flinch == ops or not _valid(flinch, target, k, 92, false): return false
	return true


func _valid(ops: Array, center: Vector2, k: float, limit: float, empty: bool) -> bool:
	cels += 1
	if ops.is_empty() != empty: return false
	for op in ops:
		if op.color.a <= 0 or op.color.a > 1: return false
		var points: PackedVector2Array
		if op.kind == "poly":
			polys += 1
			points = op.points
			if Geometry2D.triangulate_polygon(points).is_empty():
				printerr("Invalid polygon: ", points)
				return false
		elif op.kind == "line" and op.width > 0 and op.a != op.b:
			points = PackedVector2Array([op.a, op.b])
		else:
			return false
		for v in points:
			if not v.is_finite() or (v-center).length() > limit*k:
				printerr("Outside cel: ", (v-center)/k)
				return false
	return true
