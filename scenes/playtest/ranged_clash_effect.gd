extends RefCounted

const FieldArt = preload("res://scenes/playtest/followup_move_art.gd")
const FrenzyArt = preload("res://scenes/playtest/frenzy_enclosure_art.gd")
const UltimateArt = preload("res://scenes/playtest/starter_ultimate_art.gd")
const TenArt=preload("res://scenes/playtest/ten_move_art.gd")
const KineticArt = preload("res://scenes/playtest/kinetic_six_move_art.gd")
const VVSArt = preload("res://scenes/playtest/voice_vacuum_speed_art.gd")
const SignatureArt = preload("res://scenes/playtest/starter_signature_art.gd")

const SixMoveArt = preload("res://scenes/playtest/six_move_art.gd")
const LensBeam = preload("res://scenes/playtest/lens_beam_art.gd")
const Legendary = preload("res://scenes/playtest/legendary_effect.gd")
const FiveRanged = preload("res://scenes/playtest/five_ranged_effect.gd")
const Volley = preload("res://scenes/playtest/volley_effect.gd")
const ChargeBeam = preload("res://scenes/playtest/charge_beam_effect.gd")
const Electric = preload("res://scenes/playtest/electric_effect.gd")
const Arena = preload("res://scenes/playtest/arena_perspective.gd")
const Gleam = preload("res://scenes/playtest/dazzling_gleam_effect.gd")
const EnergyBallEffect = preload("res://scenes/playtest/energy_ball_effect.gd")
const AuraSphereEffect = preload("res://scenes/playtest/aura_sphere_effect.gd")
const GoldenShurikenEffect = preload("res://scenes/playtest/golden_shuriken_effect.gd")
const IceBeamEffect = preload("res://scenes/playtest/ice_beam_effect.gd")
const HydroPumpEffect = preload("res://scenes/playtest/hydro_pump_effect.gd")
const FireBlastEffect = preload("res://scenes/playtest/fire_blast_effect.gd")
const WaterGunEffect = preload("res://scenes/playtest/water_gun_effect.gd")
const SeedBombEffect = preload("res://scenes/playtest/seed_bomb_effect.gd")
const LeafStormEffect = preload("res://scenes/playtest/leaf_storm_effect.gd")
const BlizzardEffect = preload("res://scenes/playtest/blizzard_effect.gd")
const PowerWhipEffect = preload("res://scenes/playtest/power_whip_effect.gd")
const PsyshockEffect = preload("res://scenes/playtest/psyshock_effect.gd")
const MagicalLeafEffect = preload("res://scenes/playtest/magical_leaf_effect.gd")
const RockSlideEffect = preload("res://scenes/playtest/rock_slide_effect.gd")
const SurfEffect = preload("res://scenes/playtest/surf_effect.gd")
const AirCutterEffect = preload("res://scenes/playtest/air_cutter_effect.gd")
const LIFT := 35.0
const FLAME_FRAME_SIZE := Vector2(1792, 144)
const REBOUND_FRAMES := 26.0
const EXTRASENSORY_RETRACT_FRAMES := 10


static func draw_hold(canvas: CanvasItem, view: Arena, clash: Dictionary, age: int, duration: int, storms_only := false) -> void:
	var ground: Vector2 = clash.position
	var lift := LIFT + float(clash.height)
	var scale := view.screen_scale(ground)
	var center := view.screen_point(ground, lift)
	var axis := center.direction_to(view.screen_point(ground + Vector2(clash.axis) * 64.0, lift))
	if axis.is_zero_approx():
		axis = Vector2.RIGHT
	var first: Dictionary = clash.first
	var second: Dictionary = clash.second
	if clash.has("frenzy_ring"):
		if storms_only:return
		# This is an actual fixed tree boundary contact; never sway the center
		# through the wall or resurrect the former linear Frenzy Plant shot.
		_draw_participant(canvas,view,first,center,-axis,scale,age,0.0,ground,int(clash.start)+age)
		var source=first.source
		var muzzle:Vector2=view.screen_point(source.position,source.height+LIFT)
		FrenzyArt.draw_fx(canvas,338,"clash",muzzle,center,scale,age,clampf(float(age)/duration,0,1),muzzle.direction_to(center))
		_draw_pressure_face(canvas,center,-axis,scale,float(age),0.65,_energy_color(first))
		return
	var first_sustained := _is_sustained(first.move)
	var second_sustained := _is_sustained(second.move)
	var sustained := first_sustained or second_sustained
	var time := float(age)
	var progress := clampf(time / duration, 0.0, 1.0)
	var pressure := smoothstep(0.48, 0.91, progress)
	var settle := 1.0 - smoothstep(0.91, 1.0, progress)
	var gain := 0.0 if int(clash.winner) < 0 else (1.0 if int(clash.winner) == 0 else -1.0)
	var sway := sin(time * 0.16) * (22.0 if sustained else 5.0) + sin(time * 0.43) * 4.0
	center += axis * (sway + gain * 38.0 * pressure) * scale * settle

	if storms_only:
		if first.move.get("volley_fx") in Volley.VOLUMES:
			_draw_participant(canvas,view,first,center,-axis,scale,age,pressure*gain)
		if second.move.get("volley_fx") in Volley.VOLUMES:
			_draw_participant(canvas,view,second,center,axis,scale,age,-pressure*gain)
		return
	_draw_participant(canvas, view, first, center, -axis, scale, age, pressure * gain, ground, int(clash.start) + age)
	_draw_participant(canvas, view, second, center, axis, scale, age, -pressure * gain, ground, int(clash.start) + age)
	if _is_hot(first.move) and _is_cool(second.move) and sustained:
		HydroPumpEffect.draw_steam(canvas, center, -axis, scale, age)
	elif _is_hot(second.move) and _is_cool(first.move) and sustained:
		HydroPumpEffect.draw_steam(canvas, center, axis, scale, age)

	var first_color := _energy_color(first)
	var second_color := _energy_color(second)
	if first_sustained:
		_draw_pressure_face(canvas, center, -axis, scale, time, pressure, first_color)
	if second_sustained:
		_draw_pressure_face(canvas, center, axis, scale, time + 7.0, pressure, second_color)
	var strike := 1.0 - smoothstep(0.0, 10.0 if sustained else 7.0,
		time if sustained else fposmod(time, REBOUND_FRAMES))
	if strike > 0.0:
		_draw_shock_ring(canvas, center, axis, scale, 1.0 - strike, first_color.lerp(second_color, 0.5), sustained)
	if _uses_shared_debris(first.move):
		_draw_debris(canvas, center, -axis, scale, time, first_color, sustained, strike)
	if _uses_shared_debris(second.move):
		_draw_debris(canvas, center, axis, scale, time, second_color, sustained, strike)


static func _uses_shared_debris(move: Dictionary) -> bool:
	return (not move.has("seed_bomb_frames") and not move.has("leaf_storm_frames")
		and not move.get("power_whip_effect", false))


static func is_extrasensory(move: Dictionary) -> bool:
	return move.get("six_ranged", false) and int(move.get("official_move_id", 0)) == 326


static func _is_sustained(move: Dictionary) -> bool:
	return (move.get("ultimate_stream",false) or is_extrasensory(move) or move.has("legendary_fx") or move.has("five_style") or move.get("volley_fx") in ["heat_wave","bubble_beam","hurricane","icy_wind","flash_cannon","power_gem"] or move.get("charged_fx") == "charge_beam" or move.has("flame_frames") or move.get("ice_trail", false) or move.get("hydro_pump", false)
		or move.has("pulse_frames") or move.has("wave_speed") or move.get("psyshock_effect", false))


static func _is_hot(move: Dictionary) -> bool:
	return move.get("volley_fx") in ["ember","heat_wave"] or move.has("flame_frames") or move.has("fire_blast_frames")


static func _is_cool(move: Dictionary) -> bool:
	return move.get("volley_fx")=="icy_wind" or move.get("ice_trail", false) or move.get("hydro_pump", false) or move.type == "water"


static func _energy_color(shot: Dictionary) -> Color:
	if shot.move.has("star_frames"):
		return Color("#ffdf8a")
	return shot.move.get("pulse_color", shot.color)


static func _draw_participant(canvas: CanvasItem, view: Arena, shot: Dictionary, center: Vector2,
		outward: Vector2, scale: float, age: int, advantage: float, ground := Vector2.ZERO, visual_frame := 0) -> void:
	var move: Dictionary = shot.move
	var time := float(age)
	if move.get("starter_ultimate",false):
		var source=shot.source
		var id:=int(move.official_move_id)
		if not is_instance_valid(source) or not source.visible or source.hp<=0:return
		var from:Vector2=view.screen_point(source.position,source.height+(31.0 if id==308 else 1.0))
		UltimateArt.draw_fx(canvas,id,"clash",from,center,scale,visual_frame-int(shot.release_frame),0.65,from.direction_to(center))
		return
	if move.get("ten_move",false) and int(move.official_move_id)==420:
		TenArt.draw_fx(canvas,420,"clash",center+outward*85.0*scale,center,scale,age,0.65,-outward)
		return
	if move.get("kinetic_six",false):
		KineticArt.draw_fx(canvas,315,"clash",center+outward*85.0*scale,center,scale,age,0.65,-outward)
		return
	if move.get("voice_vacuum_speed",false):
		VVSArt.draw_fx(canvas,410,"clash",center+outward*75.0*scale,center,scale,age,0.65,-outward)
		return
	if move.get("followup_field",false):
		FieldArt.draw_fx(canvas,int(move.official_move_id),"clash",center + outward*95.0*scale,center,scale,age,0.65,-outward)
		return
	if move.get("starter_signature",false):
		SignatureArt.draw_fx(canvas, int(move.official_move_id), "clash", center + outward * 85.0 * scale,
			center, scale, age, 0.6, -outward)
		return
	if is_extrasensory(move):
		# Held shots no longer live in the flight array. Keep their original
		# beam attached to the caster and the same animated center used by the rival.
		var source = shot.source
		if is_instance_valid(source) and source.visible and source.hp > 0:
			SixMoveArt.draw_fx(canvas as Node2D, 326, &"flight", SixMoveArt.muzzle(view, source, ground), center,
				float(visual_frame - int(shot.release_frame)) / 60.0, 0.0, scale)
		return
	if move.has("legendary_fx"):
		Legendary.flight(canvas, view, shot, int(shot.release_frame) + shot.path.points.size() + age,
			null, [], {}, center)
		return
	if move.has("five_style") and not move.has("wave_speed"):
		FiveRanged.stream(canvas, view, shot, int(shot.release_frame) + shot.path.points.size() + age, 1.0, center)
		return
	if move.has("lens_beam_fx"):
		LensBeam.held(canvas, view, shot, center, -outward, scale, age)
		return
	if move.get("volley_fx") in Volley.Arcane.KEYS:
		Volley.Arcane.held(canvas,view,shot,center,-outward,scale,age)
		return
	if move.get("volley_fx") == "psybeam" and shot.has("psybeam_origin"):
		Volley.paint_showcase(canvas, Volley.showcase_psybeam(view, shot, center - outward * 3.0 * scale, age))
		return
	if move.has("volley_fx"):
		Volley.body(canvas,center,-outward,scale,move.volley_fx,age,true,shot.get("volley_weather",""))
		return
	if move.has("charged_fx"):
		ChargeBeam.beam(canvas, Electric.body(view, shot.source), center, scale, age)
		return
	if move.has("electric_fx"):
		Electric.flight(canvas, view, shot, age, true, center)
		return
	if shot.has("gleam_radius"):
		Gleam.draw_ring(canvas, view, shot.gleam_origin, shot.gleam_radius, shot.height, age)
		return
	if move.has("leaf_storm_frames"):
		LeafStormEffect.draw_clash(canvas, move.leaf_storm_frames, center, -outward, scale, age)
		return
	if move.get("blizzard_effect", false):
		BlizzardEffect.draw_clash(canvas, center, outward, scale, age)
		return
	if move.get("power_whip_effect", false):
		PowerWhipEffect.draw_hold(canvas, view, shot, center, -outward, scale, age)
		return
	if move.get("psyshock_effect", false):
		PsyshockEffect.draw_clash(canvas, view, shot, center, scale, age)
		return
	if not _is_sustained(move):
		var phase := fposmod(time, REBOUND_FRAMES) / REBOUND_FRAMES
		var recoil := sin(phase * PI) ** 1.6
		var size := 0.88 + 0.13 * recoil + 0.08 * advantage
		var distance := (34.0 + 45.0 * recoil - 7.0 * advantage) * scale
		var slip := sin(time * 0.32) * (7.0 + recoil * 12.0) * scale
		var point := center + outward * distance + outward.orthogonal() * slip
		var axis := center.direction_to(point)
		var color := _energy_color(shot)
		canvas.draw_line(point, point + axis * 29.0 * scale * recoil, Color(color, 0.43 * recoil),
			(2.0 + recoil * 3.0) * scale, true)
		_draw_held_projectile(canvas, shot, point, scale * size, age, sin(time * 0.33) * 0.67, -axis)
		return

	var finish := center + outward * (4.0 - 3.0 * advantage) * scale
	if move.has("wave_speed"):
		SurfEffect.draw_clash(canvas, finish, outward, scale, time, move.get("five_style") == "muddy_water")
		return
	var source = shot.source
	if move.get("hydro_pump", false):
		var mouth := HydroPumpEffect.muzzle(source, source.facing)
		var start := view.screen_point(Vector2(mouth.x, mouth.y), mouth.z)
		HydroPumpEffect.draw_clash_stream(canvas, start, finish, scale * (1.0 + 0.14 * advantage), age)
		return
	var is_fire := move.has("flame_frames")
	var is_pulse := move.has("pulse_frames")
	var muzzle: Vector2 = source.visual_socket("flame_muzzle", Vector2(12, -20)) if is_fire else (
		Vector2(19, -27) * source.sprite_scale if is_pulse else source.visual_socket("ice_muzzle", Vector2(16, -27)))
	var position: Vector2 = source.position + source.facing * muzzle.x
	var start := view.screen_point(position, source.height - muzzle.y)
	if is_fire:
		_draw_fire(canvas, move.flame_frames, start, finish, scale * (1.0 + 0.13 * advantage), age)
	elif is_pulse:
		_draw_pulse_train(canvas, start, finish, scale, time, _energy_color(shot), advantage)
	else:
		IceBeamEffect.draw_clash_beam(canvas, start, finish, scale * (1.36 + 0.17 * advantage), age)


static func _draw_fire(canvas: CanvasItem, texture: Texture2D, start: Vector2, finish: Vector2,
		scale: float, age: int) -> void:
	var velocity := finish - start
	var frame := posmod(age, 8)
	var frame_origin := Vector2(frame % 2, floori(float(frame) / 2.0)) * FLAME_FRAME_SIZE
	var width := (108.0 + 16.0 * sin(float(age) * 0.30)) * scale
	canvas.draw_set_transform(start, velocity.angle())
	canvas.draw_texture_rect_region(texture, Rect2(0.0, -width * 0.5, velocity.length(), width),
		Rect2(frame_origin, Vector2(915.0, FLAME_FRAME_SIZE.y)))
	canvas.draw_set_transform(Vector2.ZERO)


static func _draw_pulse_train(canvas: CanvasItem, start: Vector2, finish: Vector2, scale: float,
		time: float, color: Color, advantage: float) -> void:
	var distance := start.distance_to(finish) / maxf(scale, 0.01)
	if distance < 1.0:
		return
	var axis := start.direction_to(finish)
	canvas.draw_line(start, finish, Color(color, 0.18), 15.0 * scale, true)
	var spacing := 49.0
	for ring in range(ceili(distance / spacing)):
		var from_front := float(ring) * spacing + fposmod(-time * 8.0, spacing)
		if from_front >= distance:
			break
		var along := 1.0 - from_front / distance
		var radius := (25.0 + 11.0 * along + 7.0 * advantage) * scale
		var compressed := lerpf(0.47, 0.17, smoothstep(0.55, 1.0, along))
		var point := start.lerp(finish, along) + axis.orthogonal() * sin(time * 0.33 + ring * 0.67) * 4.5 * scale
		var opacity := smoothstep(0.0, 0.18, along) * 0.94
		_draw_ellipse(canvas, point, axis, Vector2(radius * compressed, radius),
			Color(color, opacity * 0.29), 10.0 * scale)
		_draw_ellipse(canvas, point, axis, Vector2(radius * compressed, radius),
			Color(color.lerp(Color.WHITE, 0.45), opacity), 3.0 * scale)


static func _draw_pressure_face(canvas: CanvasItem, center: Vector2, outward: Vector2, scale: float,
		time: float, pressure: float, color: Color) -> void:
	var across := outward.orthogonal()
	var span := (56.0 + 10.0 * sin(time * 0.21) + 9.0 * pressure) * scale
	var previous_front := Vector2.ZERO
	var previous_back := Vector2.ZERO
	var previous_light := Color.TRANSPARENT
	var previous_body := Color.TRANSPARENT
	for index in range(21):
		var t := lerpf(-1.0, 1.0, float(index) / 20.0)
		var taper := maxf(0.0, cos(t * PI * 0.5))
		var swell := sin(time * 0.36 - absf(t) * 10.0) * 0.5 + 0.5
		var curl := 24.0 * t * t - 10.0 * taper
		var front := center + across * t * span + outward * (curl + 7.0 * swell * taper) * scale
		var thickness := (2.0 + taper * (26.0 + 15.0 * swell + 11.0 * pressure)) * scale
		var back := front + outward * thickness
		var light := Color(color.lerp(Color.WHITE, 0.43 + 0.47 * taper), taper * (0.81 + 0.14 * swell))
		var body := Color(color, taper * (0.10 + 0.18 * swell))
		if index > 0:
			canvas.draw_polygon(PackedVector2Array([previous_front, front, back, previous_back]),
				PackedColorArray([previous_light, light, body, previous_body]))
		previous_front = front
		previous_back = back
		previous_light = light
		previous_body = body

	for side: float in [-1.0, 1.0]:
		var phase := fposmod(time * 0.065 + (0.47 if side > 0.0 else 0.0), 1.0)
		_draw_pressure_spill(canvas, center, outward, across * side, scale, phase, color)


static func _draw_pressure_spill(canvas: CanvasItem, center: Vector2, outward: Vector2, across: Vector2,
		scale: float, phase: float, color: Color) -> void:
	var opacity := sin(phase * PI)
	var reach := (52.0 + 65.0 * phase) * scale
	var root := center + across * 15.0 * scale
	var previous_inner := Vector2.ZERO
	var previous_outer := Vector2.ZERO
	var previous_tint := Color.TRANSPARENT
	for index in range(11):
		var t := float(index) / 10.0
		var curl := t * t * (19.0 + phase * 42.0) * scale
		var point := root + across * reach * t + outward * curl
		var thickness := (1.0 + sin(t * PI) * (17.0 - phase * 7.0)) * scale
		var inner := point - outward * thickness * 0.35
		var outer := point + outward * thickness * 0.65
		var tint := Color(color.lerp(Color.WHITE, 0.67 - 0.36 * t), opacity * sin(t * PI) * 0.81)
		if index > 0:
			canvas.draw_polygon(PackedVector2Array([previous_inner, inner, outer, previous_outer]),
				PackedColorArray([previous_tint, tint, Color(tint, tint.a * 0.19), Color(previous_tint, previous_tint.a * 0.19)]))
		previous_inner = inner
		previous_outer = outer
		previous_tint = tint

static func _draw_held_projectile(canvas: CanvasItem, shot: Dictionary, center: Vector2,
		scale: float, age: int, rotation: float, incoming: Vector2) -> void:
	var move: Dictionary = shot.move
	if move.has("star_frames"):
		_draw_atlas_frame(canvas, move.star_frames, Vector2(64, 64), floori(float(age) / 2.0) % 8,
			center, Vector2.ONE * 93.0 * scale, rotation, Color.WHITE)
	elif move.has("projectile_frames"):
		_draw_atlas_frame(canvas, move.projectile_frames, Vector2(72, 72), age % 12,
			center, Vector2.ONE * 105.0 * scale, rotation, Color("#a5e6ff"))
	elif move.has("air_cutter_frames"):
		AirCutterEffect.draw_held(canvas, move.air_cutter_frames, center, scale, age, incoming.angle())
	elif move.has("water_gun_frames"):
		WaterGunEffect.draw_held(canvas, move.water_gun_frames, center, scale, age, incoming.angle())
	elif move.has("seed_bomb_frames"):
		SeedBombEffect.draw_held(canvas, move.seed_bomb_frames, center, scale, age, incoming)
	elif move.get("rock_slide_effect", false):
		RockSlideEffect.draw_held(canvas, center, scale, float(age), incoming)
	elif move.has("fire_blast_frames"):
		_draw_atlas_frame(canvas, move.fire_blast_frames, FireBlastEffect.CELL, FireBlastEffect.FIREBALL_CEL,
			center, Vector2.ONE * 258.0 * scale, rotation * 0.40, Color.WHITE)
	elif move.get("gold_shuriken", false):
		GoldenShurikenEffect.draw_held(canvas, center, scale, float(age) * 0.31)
	elif move.get("energy_ball_effect", false):
		EnergyBallEffect.draw_held(canvas, center, scale, float(age))
	elif move.get("magical_leaf_effect", false):
		MagicalLeafEffect.draw_held(canvas, center, incoming, scale, age)
	elif move.get("aura_sphere_effect", false):
		AuraSphereEffect.draw_held(canvas, center, scale, float(age))
	else:
		canvas.draw_circle(center, 19.0 * scale, Color(shot.color, 0.36), true, -1.0, true)
		canvas.draw_circle(center, 11.0 * scale, shot.color, true, -1.0, true)
		canvas.draw_circle(center, 5.0 * scale, Color("#ffffec"), true, -1.0, true)


static func _draw_debris(canvas: CanvasItem, center: Vector2, outward: Vector2, scale: float,
		time: float, color: Color, sustained: bool, strike: float) -> void:
	for index in range(14 if sustained else 10):
		var seed := fposmod(float(index) * 0.618, 1.0)
		var phase := fposmod(time * lerpf(0.048, 0.083, seed) + seed, 1.0)
		var side := -1.0 if index % 2 == 0 else 1.0
		var ray := (outward * lerpf(-0.51, 0.71, seed) + outward.orthogonal() * side).normalized()
		var travel := (15.0 + phase * lerpf(44.0, 129.0, seed)) * scale
		var point := center + ray * travel + Vector2.DOWN * phase * phase * 22.0 * scale
		var alpha := (1.0 - phase) * (0.97 if sustained else 0.50 + 0.50 * strike)
		var tint := Color(color.lerp(Color.WHITE, 0.30 + 0.47 * seed), alpha)
		var length := (7.0 + 13.0 * seed) * (1.0 - phase) * scale
		if length < 0.5:
			continue
		if sustained:
			canvas.draw_line(point - ray * length, point + ray * length * 0.32, tint, 2.8 * scale, true)
		else:
			var cross := ray.orthogonal() * (2.0 + 2.0 * seed) * scale
			canvas.draw_colored_polygon(PackedVector2Array([point - ray * length, point + cross,
				point + ray * length * 0.35, point - cross]), tint)


static func _draw_shock_ring(canvas: CanvasItem, center: Vector2, axis: Vector2, scale: float,
		progress: float, color: Color, compressed: bool) -> void:
	var radius := lerpf(18.0, 85.0, progress) * scale
	var shape := Vector2(radius * (0.46 if compressed else 1.0), radius)
	var tint := Color(color.lerp(Color.WHITE, 0.65), (1.0 - progress) * 0.75)
	_draw_ellipse(canvas, center, axis, shape, tint, (2.0 + 2.7 * (1.0 - progress)) * scale)
	if progress < 0.38:
		var flare := (1.0 - progress / 0.38)
		canvas.draw_line(center - axis.orthogonal() * radius * flare, center + axis.orthogonal() * radius * flare,
			Color(Color.WHITE, flare * 0.88), 3.5 * scale, true)


static func _draw_ellipse(canvas: CanvasItem, center: Vector2, axis: Vector2, radii: Vector2,
		tint: Color, width: float) -> void:
	var points := PackedVector2Array()
	for index in range(25):
		var angle := TAU * float(index) / 24.0
		points.append(center + axis * cos(angle) * radii.x + axis.orthogonal() * sin(angle) * radii.y)
	canvas.draw_polyline(points, tint, width, true)


static func _draw_atlas_frame(canvas: CanvasItem, texture: Texture2D, frame_size: Vector2, index: int,
		center: Vector2, size: Vector2, angle: float, tint: Color) -> void:
	var origin := Vector2(index % 4, floori(float(index) / 4.0)) * frame_size
	canvas.draw_set_transform(center, angle)
	canvas.draw_texture_rect_region(texture, Rect2(-size * 0.5, size), Rect2(origin, frame_size), tint)
	canvas.draw_set_transform(Vector2.ZERO)


static func draw_finish(canvas: CanvasItem, view: Arena, burst: Dictionary) -> void:
	var ground: Vector2 = burst.position
	var lift := LIFT + float(burst.span)
	var center := view.screen_point(ground, lift)
	var axis := center.direction_to(view.screen_point(ground + Vector2(burst.direction) * 64.0, lift))
	if axis.is_zero_approx():
		axis = Vector2.RIGHT
	var scale := view.screen_scale(ground)
	var tie: bool = burst.kind == "ranged_clash_tie"
	var fade_age := int(burst.max) - int(burst.left)
	if fade_age < EXTRASENSORY_RETRACT_FRAMES:
		for ending: Dictionary in burst.get("extrasensory_endings", []):
			var source = ending.source
			if is_instance_valid(source) and source.visible and source.hp > 0:
				SixMoveArt.draw_fx(canvas as Node2D, 326, &"clash_end", SixMoveArt.muzzle(view, source, ground), center,
					float(int(ending.age) + fade_age) / 60.0, float(fade_age) / EXTRASENSORY_RETRACT_FRAMES, scale)
	var progress := 1.0 - float(burst.left) / float(burst.max)
	var swell := 1.0 - (1.0 - progress) ** 2.5
	var alpha := 1.0 - smoothstep(0.13, 1.0, progress)
	var radius := lerpf(25.0, 228.0 if tie else 144.0, swell) * scale
	var color: Color = burst.color
	var ring := Color(color.lerp(Color.WHITE, 0.52), alpha * 0.76)
	_draw_ellipse(canvas, center, axis, Vector2(radius * (1.0 if tie else 0.61), radius), ring, 3.2 * scale * alpha)
	_draw_ellipse(canvas, center, axis, Vector2(radius * 0.54, radius * 0.78),
		Color(color, alpha * 0.40), 9.0 * scale * alpha)
	for index in range(18 if tie else 12):
		var ray := Vector2.from_angle(float(index) * 2.399)
		var spread := radius * lerpf(0.47, 1.12, fposmod(float(index) * 0.373, 1.0))
		var point := center + ray * spread
		canvas.draw_line(point, point + ray * 24.0 * scale * alpha,
			Color(color.lerp(Color.WHITE, 0.64), alpha), 3.2 * scale, true)

