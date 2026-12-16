extends RefCounted
## Bridge real battle coordinates to the projected art. Only a real sweep can
## create a hit; the stream left on screen after collision is never simulated.
const Celestial = preload("res://scenes/playtest/celestial_beam_art.gd")
const Spout = preload("res://scenes/playtest/water_spout_art.gd")
const Surf = preload("res://scenes/playtest/surf_effect.gd")
const Path = preload("res://scenes/playtest/projectile_path.gd")
const LIFT := 28.0


static func windup(canvas, view, fighter, target, frame: int) -> void:
	var stored: bool = fighter.action_slot < 0
	var slot: int = fighter.solar_charge.slot if stored else fighter.action_slot
	var key: String = fighter.move_at(slot).five_style
	if key == "muddy_water": return  # Ground pass uses the existing Surf geometry.
	var age := frame - int(fighter.action_started)
	var scale: float = view.screen_scale(fighter.position)
	var origin: Vector2 = view.screen_point(fighter.position, fighter.height + LIFT * fighter.sprite_scale)
	var tip: Vector2 = view.screen_point(target.position, target.height + LIFT * target.sprite_scale)
	var progress := clampf((age + 1.0) / maxf(1,age + fighter.windup_left),0,1)
	if key == "water_spout":
		Spout.draw_charge(canvas, origin, tip, scale, progress, frame, float(fighter.hp)/fighter.panel[0])
		return
	var phase := "charge" if fighter.pending_cast.get("solar_phase") == "charge" else "windup"
	Celestial.draw(canvas, {"key":key, "phase":"stored" if stored else phase, "origin":origin,
		"head":tip, "dir":origin.direction_to(tip), "scale":scale, "age":age, "t":progress,
		"rise":LIFT * fighter.sprite_scale * scale, "ready":stored and fighter.cooldowns[slot] <= 0})


static func stream(canvas, view, shot: Dictionary, frame: int, opacity := 1.0, seam := Vector2.INF) -> void:
	var path: Path = shot.path
	var point := path.points[0]
	var k: float = view.screen_scale(point)
	var rise: float = LIFT * shot.five_scale
	var origin: Vector2 = view.screen_point(point, path.heights[0] + rise)
	var tip: Vector2 = view.screen_point(shot.position, shot.height + LIFT) if seam == Vector2.INF else seam
	var age := maxi(0, frame - int(shot.release_frame))
	if shot.move.five_style == "water_spout":
		Spout.draw_stream(canvas, origin, tip, k, age, frame, opacity, shot.cast.spout_ratio)
		return
	var trace := PackedVector2Array([origin])
	# Trim the last path segment to the moving clash seam instead of overshooting it.
	for i in range(1, path.points.size() - 1):
		var sample: Vector2 = view.screen_point(path.points[i],path.heights[i] + LIFT)
		if seam == Vector2.INF or (tip - sample).dot(tip - origin) > 0.0:
			trace.append(sample)
	trace.append(tip)
	Celestial.draw(canvas, {"key":shot.move.five_style, "phase":"beam", "origin":origin,
		"head":tip, "path":trace, "dir":origin.direction_to(tip), "scale":k, "age":age,
		"alpha":opacity, "rise":rise*k, "reduced":shot.five_reduced})


static func event(canvas, view, burst: Dictionary, frame: int) -> void:
	if burst.kind == "five_stream_end":
		var opacity := smoothstep(0.0, minf(10.0, float(burst.max)), float(burst.left))
		stream(canvas, view, burst.shot, frame, opacity)
		return
	var center: Vector2 = view.screen_point(burst.position, burst.height)
	var scale: float = view.screen_scale(burst.position)
	var axis := center.direction_to(view.screen_point(burst.position + burst.direction*24, burst.height))
	var t := 1.0 - float(burst.left)/float(burst.max)
	match burst.style:
		"water_spout":
			Spout.draw_hit(canvas, center, axis, scale, t, frame, burst.spout_ratio)
		"muddy_water":
			Surf.draw_muddy_hit(canvas, center, axis, scale, t, frame)
		_:
			Celestial.draw(canvas, {"key":burst.style,"phase":"hit","head":center,"dir":axis,
				"age":burst.max-burst.left,"scale":scale,"t":t,"stat_down":burst.get("stat_down",false)})
