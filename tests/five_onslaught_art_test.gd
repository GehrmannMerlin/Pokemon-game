extends SceneTree
## X11 transparency/sample test. Run with the graphical editor runtime.
const ART_SCRIPT := "res://scenes/playtest/five_onslaught_art.gd"
const CASES := [
	["stone_edge","seam",Vector2(37,85),Vector2(185,122)],
	["stone_edge","impact",Vector2(125,147),Vector2(210,147)],
	["tri_attack","cast",Vector2(105,95),Vector2(182,109)],
	["tri_attack","flight",Vector2(54,86),Vector2(215,111)],
	["tri_attack","impact",Vector2(125,120),Vector2(200,110)],
	["zap_cannon","cast",Vector2(108,98),Vector2(195,110)],
	["zap_cannon","flight",Vector2(64,95),Vector2(198,111)],
	["zap_cannon","impact",Vector2(122,125),Vector2(200,125)],
	["outrage","trail",Vector2(46,120),Vector2(210,109)],
	["outrage","impact",Vector2(124,123),Vector2(215,131)],
	["outrage","status",Vector2(125,125),Vector2(225,116)],
	["rock_blast","flight",Vector2(72,100),Vector2(205,117)],
	["rock_blast","impact",Vector2(123,114),Vector2(198,127)],
	["tri_attack","miss",Vector2(125,120),Vector2(200,110)],
	["rock_blast","miss",Vector2(123,114),Vector2(198,127)],
	["stone_edge","miss",Vector2(125,147),Vector2(210,147)],
	["outrage","miss",Vector2(124,123),Vector2(215,131)],
	["stone_edge","spines",Vector2(17,154),Vector2(237,80),.26],
	["stone_edge","spines",Vector2(17,154),Vector2(237,80),.75],
	["stone_edge","spines",Vector2(17,154),Vector2(237,80),1.0],
	["outrage","impact",Vector2(124,123),Vector2(215,131),.37,2,3],
]
const SZ := Vector2i(256,198)

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	if not ResourceLoader.exists(ART_SCRIPT):
		push_error("Missing five distinct move art renderer")
		quit(1)
		return
	var art := load(ART_SCRIPT)
	var viewport := SubViewport.new()
	viewport.size = SZ
	viewport.transparent_bg = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)
	var canvas := Node2D.new()
	viewport.add_child(canvas)
	var sample := [0]
	canvas.draw.connect(func() -> void:
		var data: Array = CASES[sample[0]]
		var p: Vector2 = data[2]
		var b: Vector2 = data[3]
		var trail := PackedVector2Array([p,p.lerp(b,.2)+Vector2(0,35),p.lerp(b,.4)+Vector2(0,22),p.lerp(b,.65)-Vector2(5,8),b])
		var progress: float = data[4] if data.size() > 4 else .37
		var params := {"critical":true,"round":3,"total":3,"status":"confusion","variant":2}
		if data.size() > 5:
			params["round"] = data[5]
			params["total"] = data[6]
		if data[1] == "spines":
			params["travel_frames"] = 22
			params["travel"] = progress
		art.draw_fx(canvas,data[0],data[1],p,b,progress*22.0,progress,.8,trail,params)
	)
	var seen := {}
	var opaque_counts: Array[int] = []
	var peaks: Array[int] = []
	var fails := 0
	var grid := Image.create(SZ.x * 3, SZ.y * ceili(float(CASES.size())/3.0), false, Image.FORMAT_RGBA8)
	grid.fill(Color("#3d5647"))
	for i in CASES.size():
		sample[0] = i
		canvas.queue_redraw()
		await process_frame
		await RenderingServer.frame_post_draw
		var frame := viewport.get_texture().get_image()
		var bounds := frame.get_used_rect()
		var sum := 0
		if not bounds.has_area():
			fails += 1
			push_error("Blank frame: %s %s" % [CASES[i][0],CASES[i][1]])
			continue
		for y in range(bounds.position.y,bounds.end.y):
			for x in range(bounds.position.x,bounds.end.x):
				if frame.get_pixel(x,y).a > .3:
					sum += 1
		opaque_counts.append(sum)
		peaks.append(bounds.end.x)
		var signature := hash(frame.get_data())
		if sum < 30 or seen.has(signature):
			fails += 1
			push_error("Sparse or duplicate frame: %s %s (%d)" % [CASES[i][0],CASES[i][1],sum])
		seen[signature] = true
		grid.blend_rect(frame, Rect2i(Vector2i.ZERO,SZ),Vector2i(i % 3, floori(float(i)/3.0))*SZ)
		print("%s/%s: %d opaque pixels; %s" % [CASES[i][0],CASES[i][1],sum,bounds])
	if opaque_counts.size() == CASES.size():
		if not (peaks[17] < peaks[18] and peaks[18] < peaks[19]):
			fails += 1
			push_error("Stone spine wave never advanced from its fixed origin")
		if opaque_counts[9] <= opaque_counts[20] * 1.25:
			fails += 1
			push_error("Outrage finishing burst must be visibly bigger than a normal hit")
	if "--save" in OS.get_cmdline_user_args():
		grid.save_png("/tmp/five-onslaught-art.png")
	print("Five move art samples: %d / %d" % [CASES.size()-fails,CASES.size()])
	quit(1 if fails else 0)
