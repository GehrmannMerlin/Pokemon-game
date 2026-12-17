extends SceneTree
## Real renderer sampling: use graphical Godot, not --headless.
const ART = preload("res://scenes/playtest/five_onslaught_art.gd")
const SIZE := Vector2i(640,340)
const CASES := [
	["tri_attack","flight",Vector2(80,171),Vector2(550,171),0.38],
	["tri_attack","sustain",Vector2(80,171),Vector2(550,171),0.34],
	["tri_attack","miss",Vector2(490,171),Vector2(550,171),0.24],
	["zap_cannon","cast",Vector2(320,167),Vector2(530,171),0.22],
	["zap_cannon","cast",Vector2(320,167),Vector2(530,171),0.95],
	["zap_cannon","impact",Vector2(320,170),Vector2(540,171),0.35],
	["tri_attack","flight",Vector2(114,253),Vector2(486,76),0.31],
]

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var viewport := SubViewport.new()
	viewport.size = SIZE
	viewport.transparent_bg = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)
	var surface := Node2D.new()
	viewport.add_child(surface)
	var n := [0]
	surface.draw.connect(func() -> void:
		var data: Array = CASES[n[0]]
		var p: float = data[4]
		ART.draw_fx(surface, data[0], data[1], data[2], data[3], p * 22.0, p, 1.0)
	)
	var grid := Image.create(SIZE.x * 2, SIZE.y * ceili(float(CASES.size())/2.0), false, Image.FORMAT_RGBA8)
	grid.fill(Color("#304054"))
	var frames: Array[Image] = []
	for i in CASES.size():
		n[0] = i
		surface.queue_redraw()
		await process_frame
		await RenderingServer.frame_post_draw
		var img := viewport.get_texture().get_image()
		frames.append(img)
		grid.blend_rect(img,Rect2i(Vector2i.ZERO,SIZE),Vector2i(i%2, floori(float(i)/2.0))*SIZE)
	if "--save" in OS.get_cmdline_user_args():
		grid.save_png("/tmp/tri-zap-v3-art-samples.png")
	var ok := true
	for case in [0, 1, 6]:
		var frame: Image = frames[case]
		var g: Array = CASES[case]
		var rails := ART.tri_rails(g[2],g[3],1.0)
		var dir: Vector2 = Vector2(g[2]).direction_to(g[3])
		for i in range(3):
			for j in range(1,21):
				var k := float(j)/21.0
				var point := rails[i][0].lerp(rails[i][1],k)
				var lit := false
				for m in range(-5,6):
					var xy := Vector2i((point + dir.orthogonal()*m).round())
					var pix := frame.get_pixel(xy.x,xy.y)
					lit = lit or (pix.a > .72 and _lane(pix,i))
				ok = ok and lit
			for point in rails[i]:
				var xy := Vector2i(point.round())
				ok = ok and frame.get_pixel(xy.x,xy.y).a > .62
	var miss_clear := true
	for x in range(110,430,10):
		miss_clear = miss_clear and frames[2].get_pixel(x,171).a <= .02
	var advanced_charge_shell := _power_area(frames[4],Vector2(338,167),65.0)
	var early_charge_shell := _power_area(frames[3],Vector2(338,167),65.0)
	var impact_branches := _power_area(frames[5],Vector2(320,170),85.0)
	ok = ok and miss_clear and advanced_charge_shell > early_charge_shell * 1.40 and impact_branches > 3700
	print("TRI/ZAP ART V2: three parallel colored rails through 3 actual endcaps, miss clean=", miss_clear,
		", exterior charge pixels ", early_charge_shell,"→",advanced_charge_shell,
		", exterior discharge pixels ",impact_branches,"; success=",ok)
	quit(int(not ok))

func _power_area(img: Image, center: Vector2, radius: float) -> int:
	var result := 0
	for y in img.get_height():
		for x in img.get_width():
			if Vector2(x,y).distance_squared_to(center) >= radius*radius and img.get_pixel(x,y).a > .42:
				result += 1
	return result

func _lane(pixel: Color, i: int) -> bool:
	match i:
		0: return pixel.r > .86 and pixel.g < .76 and pixel.b < .62
		1: return pixel.b > .87 and pixel.r < .75
		_: return pixel.r > .87 and pixel.g > .73 and pixel.b < .70
