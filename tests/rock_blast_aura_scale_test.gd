extends SceneTree
## Compare projectiles with the same viewing scale, counting opaque cores only.
const Art = preload("res://scenes/playtest/five_onslaught_art.gd")
const Aura = preload("res://scenes/playtest/aura_sphere_effect.gd")
const CENTER := Vector2(180.0, 123.0)
const SCALES := [0.315, 0.53, 0.82, 1.15]

func _initialize() -> void:
	_check.call_deferred()

func _extent(img: Image) -> Rect2i:
	var lo := img.get_size()
	var hi := Vector2i(-1, -1)
	for y in range(img.get_height()):
		for x in range(img.get_width()):
			if img.get_pixel(x, y).a < 0.9:
				continue
			lo = lo.min(Vector2i(x,y))
			hi = hi.max(Vector2i(x,y))
	return Rect2i(lo, hi-lo+Vector2i.ONE)

# Compare the opaque footprint to a matched ellipse. Exclude a one-pixel
# antialiasing ring from the surface-contrast measurement.
func _shape_detail(img: Image, bounds: Rect2i) -> Vector3:
	var r := Vector2(bounds.size) * 0.5
	var center := Vector2(bounds.position) + r
	var different := 0
	var whole := 0
	var tone := PackedFloat32Array()
	for y in range(bounds.position.y, bounds.end.y):
		for x in range(bounds.position.x, bounds.end.x):
			var point := Vector2i(x, y)
			var normalized := (Vector2(point) + Vector2(0.5,0.5) - center) / r
			var ellipse := normalized.length_squared() <= 1.0
			var actual := img.get_pixelv(point).a >= .9
			if ellipse or actual:
				whole += 1
			if ellipse != actual:
				different += 1
			if actual and x >= bounds.position.x+2 and y >= bounds.position.y+2 and x < bounds.end.x-2 and y < bounds.end.y-2:
				const OFFSETS := [Vector2i(2,0),Vector2i(0,2),Vector2i(-2,0),Vector2i(0,-2)]
				var interior := true
				for off in OFFSETS:
					interior = interior and img.get_pixelv(point+off).a >= .9
				if interior:
					tone.append(img.get_pixelv(point).get_luminance())
	tone.sort()
	var contrast := tone[floori((tone.size()-1)*.90)]-tone[floori((tone.size()-1)*.10)] if tone.size()>1 else 0.0
	return Vector3(float(different)/maxi(whole,1),contrast,float(bounds.size.x)/maxi(bounds.size.y,1))


func _check() -> void:
	var viewport := SubViewport.new()
	viewport.size = Vector2i(288,246)
	viewport.transparent_bg = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)
	var canvas := Node2D.new()
	canvas.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	viewport.add_child(canvas)
	var settings = {"index": -1, "scale": 0.0, "time": 0.0}
	canvas.draw.connect(func() -> void:
		var s: float = settings.scale
		if settings.index < 0:
			Aura._draw_orb(canvas, CENTER, Aura.flight_radius(8.0) * s, 1.2)
		else:
			Art.draw_fx(canvas, "rock_blast", "flight", CENTER-Vector2(132.0,0), CENTER, settings.time, .3, s,
				PackedVector2Array(), {"variant": settings.index}))
	var fails := 0
	var out := Image.create(840, 492, false, Image.FORMAT_RGBA8)
	out.fill(Color("#59785c"))
	for s: float in SCALES:
		settings.scale = s
		settings.index = -1
		canvas.queue_redraw()
		await process_frame
		await RenderingServer.frame_post_draw
		var reference := viewport.get_texture().get_image()
		var aura_bounds := _extent(reference)
		if is_equal_approx(s, SCALES[0]) or is_equal_approx(s, SCALES[2]):
			var row := 0 if is_equal_approx(s, SCALES[0]) else 246
			out.blend_rect(reference, Rect2i(Vector2i(65,0), Vector2i(210,246)), Vector2i(0,row))
		for variant in range(3):
			settings.index = variant
			# At game scale sample the hand-shaped profile without in-plane rotation;
			# larger views check the tumbling silhouette at other angles.
			settings.time = (TAU * 2.0 - float(variant) * 1.71) / (.155 + float(variant) * .035) \
				if is_equal_approx(s, SCALES[0]) else variant * 3.0 + 4.0
			canvas.queue_redraw()
			await process_frame
			await RenderingServer.frame_post_draw
			var frame := viewport.get_texture().get_image()
			var rock_bounds := _extent(frame)
			var ratio := Vector2(rock_bounds.size) / Vector2(aura_bounds.size)
			# A flat rock may have one shorter side, but not shrink the overall body.
			var footprint := sqrt(ratio.x * ratio.y)
			var good := footprint >= .86 and footprint <= 1.13 and minf(ratio.x, ratio.y) >= .69 and maxf(ratio.x, ratio.y) <= 1.24
			if not good:
				fails += 1
				push_error("Rock %d at %s core scale is not comparable to Aura Sphere: %s" % [variant, s, ratio])
			if is_equal_approx(s, SCALES[0]) or is_equal_approx(s, SCALES[2]):
				var row := 0 if is_equal_approx(s, SCALES[0]) else 246
				out.blend_rect(frame, Rect2i(Vector2i(65,0), Vector2i(210,246)), Vector2i(210*(variant+1),row))
			if is_equal_approx(s, SCALES[0]):
				var detail := _shape_detail(frame, rock_bounds)
				var meets := detail.x >= .102 and detail.y >= .205 and (variant != 2 or detail.z >= 1.19)
				if not meets:
					fails += 1
					push_error("Rock %d native figure too round, too flatly shaded or missing the slate profile: %s" % [variant, detail])
				print("native rock %d: ellipse difference %.3f, facet contrast %.3f, aspect %.3f" % [variant, detail.x, detail.y, detail.z])
			print("rock %d @ %.2f: %dx%d, Aura %dx%d" % [variant,s,rock_bounds.size.x,rock_bounds.size.y,aura_bounds.size.x,aura_bounds.size.y])
	if "--save" in OS.get_cmdline_user_args():
		out.save_png("/tmp/rock-blast-aura-scale.png")
	print("Rock Blast visual scale/detail: %d/15" % (15-fails))
	quit(int(fails > 0))
