extends SceneTree
## Run headless for resource-load smoke; on X11 add -- --shot=/tmp/seven-attacks.png.

const ART = preload("res://scenes/playtest/seven_attack_art.gd")
const DEMOS := [
	[225,[&"flight",&"hit",&"paralysis"]],
	[284,[&"plume",&"plume",&"hit"]],
	[264,[&"charge",&"interrupt",&"hit"]],
	[525,[&"trail",&"hit",&"switch"]],
	[577,[&"flight",&"hit",&"drain"]],
	[309,[&"trail",&"hit",&"boost"]],
	[595,[&"flight",&"hit",&"debuff"]],
]
const SWEEP := {
	225:[&"flight",&"sustain",&"hit",&"paralysis"],
	284:[&"charge",&"plume",&"flight",&"hit"],
	264:[&"charge",&"trail",&"hit",&"interrupt",&"whiff"],
	525:[&"trail",&"hit",&"switch",&"whiff"],
	577:[&"flight",&"hit",&"drain",&"heal"],
	309:[&"trail",&"hit",&"boost",&"whiff"],
	595:[&"flight",&"sustain",&"hit",&"debuff"],
}

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var image_path := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shot="):
			image_path = arg.substr(7)
	var viewport := SubViewport.new()
	viewport.size = Vector2i(990,896)
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)
	var canvas := Node2D.new()
	viewport.add_child(canvas)
	canvas.draw.connect(func():
		canvas.draw_rect(Rect2(0,0,990,896),Color("#243238"))
		for row in range(DEMO_ROWS()):
			for col in range(3):
				var off := Vector2(col*330,row*128)
				var phase: StringName = DEMOS[row][1][col]
				var a := off+Vector2(162,74)
				var b := off+Vector2(58,70)
				var trail := PackedVector2Array([off+Vector2(32,77), off+Vector2(54,73),off+Vector2(78,56),off+Vector2(110,52),off+Vector2(135,61),a])
				canvas.draw_rect(Rect2(off+Vector2(3,3),Vector2(324,122)),Color("#455b62"),false,1.0)
				if phase in [&"flight",&"drain",&"boost"]:
					a = off+Vector2(40,77)
					b = off+Vector2(282,62)
				if phase == &"plume":
					a = off+Vector2(161,108)
					b = off+Vector2(280,63)
				ART.draw_fx(canvas,DEMOS[row][0],phase,a,b,0.29+float(col)*0.07,0.35+float(col)*0.06,0.63,trail,
					{"hp_ratio":0.16 if row==1 and col==1 else 1.0})
				canvas.draw_string(ThemeDB.fallback_font,off+Vector2(10,120),"%d / %s" % [DEMOS[row][0],phase],HORIZONTAL_ALIGNMENT_LEFT,-1,12,Color("#adc2c5"))
	)
	await process_frame
	await process_frame
	if not image_path.is_empty():
		await RenderingServer.frame_post_draw
		var image := viewport.get_texture().get_image()
		var seen := 0
		for j in range(DEMO_ROWS()):
			for i in range(3):
				var found := false
				for y in range(j*128+7,j*128+112,2):
					for x in range(i*330+9,i*330+321,2):
						var k := image.get_pixel(x,y)
						if maxf(k.r,maxf(k.g,k.b))>0.54:
							found = true
							break
					if found:
						break
				if found:
					seen += 1
		print("Seven-attack hero phases visible: ",seen,"/21")
		if seen!=21 or image.save_png(image_path)!=OK:
			quit(1)
			return
	if DisplayServer.get_name() != "headless":
		await _sweep(viewport)
	else:
		print("Seven-attack art resources and script load")
	quit()

func DEMO_ROWS() -> int:
	return DEMOS.size()

func _sweep(viewport: SubViewport) -> void:
	var canvas := Node2D.new()
	viewport.add_child(canvas)
	var batch := [0,0]
	var keys := SWEEP.keys()
	canvas.draw.connect(func():
		var id: int = keys[batch[0]]
		for phase in SWEEP[id]:
			for i in range(3):
				var age := (float(batch[1])+i*0.41)*0.17
				var s := 0.25+0.71*float((batch[1]+i)%7)/6.0
				var p := float((batch[1]+i*2)%10)/9.0
				var a := Vector2(414+i*12,228+batch[1]*8)
				var b := a+Vector2(85.0+14.0*batch[1],-21.0*i)
				ART.draw_fx(canvas,id,phase,a,b,age,p,s,PackedVector2Array([a-Vector2(39,35),a-Vector2(14,17),a]),{"hp_ratio":p})
	)
	for j in range(keys.size()):
		batch[0] = j
		for i in range(10):
			batch[1] = i
			canvas.queue_redraw()
			await RenderingServer.frame_post_draw
	print("Seven-attack graphical sweep: 870 lifetime/orientation samples")
