extends SceneTree
## X11 inspection: -- --shot=/tmp/six_move_art.png, -- --sweep for the animated vortex, or -- --silhouette for revised attack scale.

const CELLS := [
	[326, ["flight", "hold", "hit", "land"]],
	[566, ["enter", "exit", "whiff", "hit"]],
	[413, ["trail", "trail", "hit", "recoil"]],
	[223, ["trail", "hit", "hit", "whiff"]],
	[441, ["flight", "sustain", "hit", "poison"]],
	[463, ["flight", "hit", "bind", "tick"]],
]
const BACK := Color("#222d32")

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	var script := load("res://scenes/playtest/six_move_art.gd")
	if script == null:
		push_error("Missing six-move art")
		quit(1)
		return
	var visual := SubViewport.new()
	visual.size = Vector2i(992,690)
	visual.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(visual)
	var surface := Node2D.new()
	visual.add_child(surface)
	var shot := ""
	for arg in OS.get_cmdline_user_args():
		if arg == "--silhouette":
			await _silhouette(script, surface, visual)
			return
		if arg == "--sweep":
			await _sweep(script, surface)
			return
		if arg.begins_with("--shot="):
			shot = arg.substr(7)
	surface.draw.connect(func():
		surface.draw_rect(Rect2(0,0,992,690),BACK)
		for row in range(CELLS.size()):
			for col in range(4):
				var start := Vector2(col*248,row*115)
				var a := start+Vector2(127,61)
				var b := start+Vector2(38,57)
				var fx: StringName = CELLS[row][1][col]
				surface.draw_rect(Rect2(start+Vector2(2,2),Vector2(244,111)),Color("#404f58"),false,1)
				surface.draw_string(ThemeDB.fallback_font,start+Vector2(9,105),"%d / %s" % [CELLS[row][0],fx],HORIZONTAL_ALIGNMENT_LEFT,-1,12,Color("#9cbdc8"))
				if fx in [&"flight", &"hold", &"sustain"]:
					a = start+Vector2(27,73)
					b = start+Vector2(202,48)
				if fx == &"hold":
					surface.draw_circle(b,17,Color("#334045"))
				var trail := PackedVector2Array([start+Vector2(21,76),start+Vector2(38,70),start+Vector2(58,55),start+Vector2(83,59),start+Vector2(108,59),a])
				script.draw_fx(surface,CELLS[row][0],fx,a,b,0.12+float(col)*0.14,0.32+float(col)*0.06,1.0,trail)
				if shot.is_empty():
					for p in [0.0, 0.25, 0.5, 0.9, 1.0]:
						script.draw_fx(surface,CELLS[row][0],fx,a,b,2.2,p,1.0,trail)
	)
	await process_frame
	await process_frame
	if not shot.is_empty():
		await RenderingServer.frame_post_draw
		var image := visual.get_texture().get_image()
		var burst_cells := 0
		for row in range(6):
			for col in range(4):
				var hits := 0
				for y in range(row*115+9,row*115+90,2):
					for x in range(col*248+9,col*248+239,2):
						var pixel := image.get_pixel(x,y)
						if pixel.r > 0.29 or pixel.b > 0.34:
							hits += 1
				if hits >= 10:
					burst_cells += 1
		print("Visibly rendered cells: ",burst_cells," / 24")
		if burst_cells < 24 or image.save_png(shot) != OK:
			quit(1)
			return
	print("Six move rendering phases: 24 hero poses and ", 120 if shot.is_empty() else 0, " additional lifetime samples")
	quit()


func _sweep(script: Script, surface: Node2D) -> void:
	if DisplayServer.get_name() == "headless":
		push_error("Vortex sweep requires graphical mode")
		quit(1)
		return
	var batch := [0]
	surface.draw.connect(func():
		for i in range(batch[0],batch[0]+10):
			var age := i/53.0
			var scale := 0.18 + 2.1*float(i%13)/12.0
			var p := float(i%97)/97.0
			var a := Vector2(400,250)
			script.draw_fx(surface,463,&"bind",a,a,age,p,scale)
			script.draw_fx(surface,463,&"tick",a,a,age,p,scale)
	)
	for n in range(36):
		batch[0] = n*10
		surface.queue_redraw()
		await RenderingServer.frame_post_draw
	print("Vortex geometry: 720 varied age/scale samples")
	quit()


func _silhouette(script: Script, surface: Node2D, visual: SubViewport) -> void:
	if DisplayServer.get_name() == "headless":
		push_error("Silhouette checks require graphical mode")
		quit(1)
		return
	visual.size = Vector2i(418,238)
	var probe := [0]
	surface.draw.connect(func():
		surface.draw_rect(Rect2(0,0,418,238),Color("#23353f"))
		match probe[0]:
			0:
				script.draw_fx(surface,223,&"hit",Vector2(212,121),Vector2(86,108),0.19,0.36,0.68)
			1:
				script.draw_fx(surface,441,&"sustain",Vector2(32,124),Vector2(374,119),0.38,0.42,0.68)
			2:
				script.draw_fx(surface,463,&"bind",Vector2(211,179),Vector2(210,176),0.53,0.0,0.68)
			3:
				script.draw_fx(surface,463,&"bind",Vector2(211,179),Vector2(210,176),3.41,0.0,0.68)
	)
	var minimum := [Vector2i(110,60),Vector2i(305,30),Vector2i(46,99),Vector2i(29,64)]
	for sample in range(4):
		probe[0] = sample
		surface.queue_redraw()
		await RenderingServer.frame_post_draw
		var bounds := Rect2i()
		var pixels := 0
		var image := visual.get_texture().get_image()
		for y in range(238):
			for x in range(418):
				var pixel := image.get_pixel(x,y)
				var lit := pixel.r > 0.50 or (sample==1 and pixel.b>0.47)
				if lit:
					var cell := Rect2i(x,y,1,1)
					bounds = bounds.merge(cell) if pixels>0 else cell
					pixels += 1
		print("VFX volume sample ",sample,": ",bounds.size,"; bright area ",pixels)
		if bounds.size.x < minimum[sample].x or bounds.size.y < minimum[sample].y or pixels < 420:
			push_error("Revised VFX volume is too small at sample %d" % sample)
			quit(1)
			return
	quit()
