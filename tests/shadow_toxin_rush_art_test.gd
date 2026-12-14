extends SceneTree
## Attack effects are local to their phase. A miss or failed ambush never paints
## on a remote enemy, and a bent trail follows travelled distance, not aiming.

const ART := "res://scenes/playtest/shadow_toxin_rush_art.gd"
const PHASES := {
	"sucker_punch": ["windup", "rush", "cast", "hit", "fail"],
	"cross_poison": ["windup", "rush", "cast", "hit", "status"],
}


func _initialize() -> void:
	if not ResourceLoader.exists(ART):
		printerr("Missing shadow/toxin rush art.")
		quit(1)
		return
	var art := load(ART) as Script
	if not art.can_instantiate() or not art.has_method("geometry") or not art.has_method("wake"):
		printerr("Missing art API.")
		quit(1)
		return
	var result := _check(art)
	print("SHADOW/TOXIN RUSH GEOMETRY: ", result)
	quit(int(result != "PASS"))


func _validate(ops: Array, center: Vector2, radius: float) -> String:
	for op in ops:
		var pts := PackedVector2Array()
		match op.kind:
			"poly":
				pts = op.points
				if Geometry2D.triangulate_polygon(pts).is_empty(): return "invalid polygon " + str(pts)
			"line":
				if op.width <= 0.0 or op.a == op.b: return "degenerate line"
				pts = PackedVector2Array([op.a, op.b])
			_: return "unexpected draw operation"
		if op.color.a <= 0.0 or op.color.a > 1.0: return "invalid opacity"
		for point: Vector2 in pts:
			if not point.is_finite() or point.distance_to(center) > radius+.01:
				return "escaped anchor " + str(point) + " " + str(center) + " " + str(radius)
	return ""


func _check(art: Script) -> String:
	var origin := Vector2(316,245)
	for style: String in PHASES:
		for k: float in [.42, 1.0, 1.83]:
			for index in 8:
				var d := Vector2.from_angle(PI*index/4.0)
				var target := origin+d*480
				for phase: String in PHASES[style]:
					var remote := phase in ["hit","status"]
					var anchor := target if remote else origin
					var limit := 72 if phase == "hit" else 58
					for i in 25:
						var fx := {"phase":phase, "style":style, "forward":d, "origin":origin,
							"ground":origin+Vector2.DOWN*24*k, "target":target, "critical":false,
							"scale":k, "progress":i/24.0, "run":i*17.2, "close":i/24.0}
						var ops: Array = art.geometry(fx)
						if i == 7 and ops.is_empty(): return style+" "+phase+" invisible"
						if i == 24 and phase == "rush" and ops.is_empty(): return "rush vanished during close"
						if i == 24 and phase not in ["windup", "rush"] and not ops.is_empty(): return phase+" outlives event"
						var issue := _validate(ops,anchor,k*limit)
						if issue: return style+" "+phase+": "+issue
						if i == 7:
							if remote: fx.origin -= d*200
							else: fx.target += d*200
							if art.geometry(fx) != ops: return phase+" follows unrelated anchor"
							if phase == "rush":
								fx.run += 32
								if art.geometry(fx) == ops: return "static rush attachment"
								fx.run = i*17.2
							fx.critical = true
							if phase != "hit" and art.geometry(fx) != ops: return phase+" leaks critical"
							if phase == "hit" and style == "cross_poison":
								if art.geometry(fx) == ops: return "missing critical glint"
								issue = _validate(art.geometry(fx),anchor,k*limit)
								if issue: return issue
				if not art.wake(style,origin,origin,k,.3,0,30).is_empty(): return "stationary wake"
				for span: float in [.01, 9.0, 36.0, 73.0]:
					var end := origin+d*span*k
					for i in 15:
						var wake: Array = art.wake(style,origin,end,k,i/14.0,83.5,span)
						if i == 14 and not wake.is_empty(): return "lingering wake"
						if i == 3 and (wake.is_empty() or wake == art.wake(style,origin,end,k,i/14.0,1.0,span)):
							return "missing travel-dependent details"
						var issue := _validate(wake,origin.lerp(end,.5),(span*.5+48)*k)
						if issue: return style+" wake: "+issue
	return "PASS"
