extends SceneTree

const Rush = preload("res://scenes/playtest/directional_rush_art.gd")

func _initialize() -> void:
	var polygons := 0
	var failed := false
	for key: String in Rush.TINT:
		if key not in Rush.CLOSE_FINISH:
			var art := load(Rush.ART_ROOT % key) as Texture2D
			if art == null or art.get_size()!=Vector2(1024,128):
				failed=true
		for i in 8:
			var d := Vector2.from_angle(TAU*i/8.0)
			for j in 12:
				var t := j/12.0
				var ops := Rush.wake(key,Vector2.ZERO,d*12.0,.8,t,j*8.0)
				var pose := Rush.pose(key,Vector2.ZERO,d,.8,t,j*9.0)
				var impact := Rush.impact(key,Vector2.ZERO,d,.8,j,false)
				if key in Rush.CLOSE_FINISH and (ops.is_empty() or pose.is_empty() or not impact.is_empty()):
					failed=true
				ops.append_array(pose)
				ops.append_array(impact)
				for op in ops:
					if op.kind!="poly" or op.points.size()<3: continue
					polygons += 1
					if Geometry2D.triangulate_polygon(op.points).is_empty():
						printerr("Degenerate polygon ",key," direction ",i)
						failed=true
	print("RUSH GEOMETRY 8 directions, ",polygons," polygons, ",not failed)
	quit(int(failed))
