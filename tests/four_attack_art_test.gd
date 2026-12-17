extends SceneTree
## Godot drawing fixture; -- --shot=/tmp/four-attack-art.png to save 16 native renders.

const ART = preload("res://scenes/playtest/four_attack_art.gd")
const DEMOS := [
	[304,[&"flight",&"ground",&"hit",&"immune"]],
	[534,[&"charge",&"trail",&"hit",&"defense"]],
	[143,[&"charge",&"trail",&"hit",&"flinch"]],
	[528,[&"charge",&"trail",&"hit",&"recoil"]],
]
const EXTRA := {534:[&"whiff"],143:[&"ready",&"whiff",&"interrupt"],528:[&"whiff"]}

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var output_path := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shot="):
			output_path = arg.substr(7)
	var viewport := SubViewport.new()
	viewport.size = Vector2i(1152,660)
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)
	var canvas := Node2D.new()
	viewport.add_child(canvas)
	canvas.draw.connect(func():
		canvas.draw_rect(Rect2(0,0,1152,660),Color("#263c44"))
		for j in range(4):
			for i in range(4):
				var off := Vector2(i*288,j*165)
				var phase: StringName = DEMOS[j][1][i]
				var a := off+Vector2(159,85)
				var b := off+Vector2(76,79)
				var path := PackedVector2Array([off+Vector2(24,91),off+Vector2(65,103),off+Vector2(88,82),off+Vector2(119,69),off+Vector2(148,76),a])
				if phase in [&"ground",&"flight"]:
					a = off+Vector2(21,83)
					b = off+Vector2(238,79)
				canvas.draw_rect(Rect2(off+Vector2(3,3),Vector2(282,159)),Color("#465d69"),false,1.0)
				ART.draw_fx(canvas,DEMOS[j][0],phase,a,b,0.50+float(i)*0.035,0.63 if phase==&"charge" else (0.22+float(i)*0.06),0.59,path,{"half_width":88.0,"rig_active":true})
				canvas.draw_string(ThemeDB.fallback_font,off+Vector2(13,155),"%d / %s" % [DEMOS[j][0],phase],HORIZONTAL_ALIGNMENT_LEFT,-1,13,Color("#afc6d1"))
	)
	await process_frame
	await process_frame
	if DisplayServer.get_name()=="headless":
		print("Four original attack art textures and drawing script load")
		quit(0)
		return
	await RenderingServer.frame_post_draw
	var frame := viewport.get_texture().get_image()
	var count := 0
	for j in range(4):
		for i in range(4):
			var ink := 0
			for y in range(j*165+9,j*165+140,2):
				for x in range(i*288+10,i*288+278,2):
					var p := frame.get_pixel(x,y)
					if maxf(p.r,maxf(p.g,p.b))>0.44:
						ink += 1
			if ink >= 3:
				count += 1
			else:
				print("Sparse hero phase ",DEMOS[j][1][i]," of ",DEMOS[j][0],": ",ink)
	print("Visible hero phases: ",count,"/16")
	var saved := OK if output_path.is_empty() else frame.save_png(output_path)
	if count!=16 or saved!=OK:
		quit(1)
		return
	await _sweep(viewport)
	quit()

func _sweep(viewport:SubViewport) -> void:
	var canvas := Node2D.new()
	viewport.add_child(canvas)
	var sample := [0,0]
	canvas.draw.connect(func():
		var id: int = DEMOS[sample[0]][0]
		var phases: Array = DEMOS[sample[0]][1] + EXTRA.get(id,[])
		for phase in phases:
			for i in range(3):
				var seed := int(sample[1])+i*3
				var age := float(seed)*0.093
				var p := float(seed%13)/12.0
				var s := 0.20+0.90*float(seed%9)/8.0
				var a := Vector2(488+seed*1.46,252+seed*3.3)
				var b := a+Vector2(81.0+5.0*seed,75.0*sin(seed*2.1))
				var trace := PackedVector2Array([a-Vector2(62,-11),a-Vector2(33,17),a-Vector2(9,5),a])
				ART.draw_fx(canvas,id,phase,a,b,age,p,s,trace,{"half_width":18.0+74.0*p,"axis":Vector2.from_angle(0.8*sin(float(seed))),"ground_trail":trace,"critical":seed%2==0})
	)
	for j in range(4):
		sample[0]=j
		for i in range(10):
			sample[1]=i
			canvas.queue_redraw()
			await RenderingServer.frame_post_draw
	print("Graphical phase sweep: 630 variable lifecycle/geometry samples")
