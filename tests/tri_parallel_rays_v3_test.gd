extends SceneTree
const ArtScript = preload("res://scenes/playtest/five_onslaught_art.gd")

var checked := 0
var failed := 0

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, name: String) -> void:
	checked += 1
	if not ok:
		failed += 1
		printerr("FAIL: ", name)

func run() -> void:
	var render: Script = ArtScript
	var ready := render.has_method("tri_rails")
	check(ready,"Tri Attack has a rigid three-rail geometry function")
	if ready:
		for angle in [0.0,PI/7.0,PI/2.0,PI,1.2*PI,-PI/2.0,-PI/6.0]:
			for scale in [.38,.76,1.45]:
				var a := Vector2(97.5,207.0)
				var d := Vector2.from_angle(angle)
				var b: Vector2 = a + d*(255.0+scale*27.0)
				var rails: Array = render.call("tri_rails",a,b,scale)
				check(rails.size() == 3,"three independent lines")
				if rails.size() != 3: continue
				for i in range(3):
					var ray: PackedVector2Array = rails[i]
					check(ray.size() == 2,"each ray is straight without bending")
					check((ray[1]-ray[0]).is_equal_approx(b-a),"each ray preserves same vector and length")
					check((ray[0]-a).distance_to(ray[1]-b) < .0001,"ray tips and emitters keep the same offset")
				var s0: Vector2 = rails[0][0]
				var s1: Vector2 = rails[1][0]
				var s2: Vector2 = rails[2][0]
				var t0: Vector2 = rails[0][1]
				var t1: Vector2 = rails[1][1]
				var t2: Vector2 = rails[2][1]
				var begin_area := absf((s1-s0).cross(s2-s0))
				var end_area := absf((t1-t0).cross(t2-t0))
				check(begin_area > 650.0*scale*scale and absf(begin_area-end_area) < .015,
					"both ends have the same recognizably large triangle")
				for pair in [[s0,s1],[s1,s2],[s0,s2]]:
					check(absf(Vector2(pair[0]-pair[1]).dot(d.orthogonal())) > 15.0*scale,
						"the rails remain visibly distinct in projection")
	print("TRI PARALLEL GEOMETRY: ", checked, " checks; failures=", failed)
	quit(int(failed > 0))
