extends SceneTree

const Battle = preload("res://scenes/playtest/battle.tscn")
const Fighter = preload("res://scenes/playtest/fighter.gd")
const CAST := 4

var failed := false


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	for mode in ["chase", "near", "dodge", "cancel", "switch", "cpu", "other"]:
		await _run_case(mode)
	await create_timer(0.2, true, false, true).timeout
	quit(int(failed))


func _run_case(mode: String) -> void:
	OS.delay_msec(MoveSfx.RETRIGGER_MS + 10)
	var b := Battle.instantiate()
	root.add_child(b)
	b.set_physics_process(false)
	if mode == "switch":
		var allies: Array[int] = [147]
		var foes: Array[int] = [252, 258]
		b.setup_teams(allies, foes)
	elif mode == "cpu":
		b.setup(252, 206)
	else:
		b.setup(86 if mode == "other" else 147, 252)
	b.finish_entrance()
	b.hit_rng.seed = 42
	b.condition_rng.seed = 42
	var f: Fighter = b.enemy if mode == "cpu" else b.player
	var e: Fighter = b.player if mode == "cpu" else b.enemy
	f.ability_id = 0
	e.ability_id = 0
	var origin: Vector2 = b.FLOOR.end if mode == "cpu" else Vector2(245, 435)
	f.position = origin
	e.position = b.FLOOR.position if mode == "cpu" else Vector2(296 if mode == "near" else 1510, 435)
	var slot := -1
	var style := "aqua_jet" if mode == "other" else "dragon_rush"
	for i in f.moves.size():
		if f.move_at(i).get("directional_rush_fx") == style: slot = i
	assert(slot >= 0)
	var start_hp := e.hp
	var initial_stamina := f.stamina
	var rise_tick := -1
	var launch_tick := -1
	var close_tick := -1
	var strike := -1
	var prev_lift := 0.0
	var peak := 0.0
	var dives := 0
	var hits := 0
	var hidden := false
	var crossfade := false
	var ok := true
	for tick in 118:
		if mode == "cancel" and launch_tick >= 0 and tick == launch_tick + 4: b._cancel(f)
		if mode == "switch" and launch_tick >= 0 and tick == launch_tick + 1: b._begin_swap(1, 1)
		var dodge := mode == "dodge" and close_tick >= 0 and tick == close_tick + 8
		var input := [slot] if tick == CAST else []
		if mode == "cpu":
			b.advance(Vector2.ZERO, false, [], Vector2.RIGHT if tick == CAST else Vector2.ZERO, input)
		else:
			var heading := Vector2.DOWN if (mode == "chase" and launch_tick >= 0) or dodge else Vector2.ZERO
			b.advance(Vector2.LEFT if tick == CAST else Vector2.ZERO, false, input, heading, [], false, false, dodge)
		var proxy: Sprite3D = b.world_view.sprite_for(f)
		var lift := f.dragon_rush_lift
		peak = maxf(peak, lift)
		if lift > 5.0 and rise_tick < 0: rise_tick = tick
		if f.lock_dash_pose == Fighter.LockDashPose.CLOSE and close_tick < 0: close_tick = tick
		if f.lock_dash_pose == Fighter.LockDashPose.STRIKE and strike < 0: strike = tick
		if f.lock_dash_pose == Fighter.LockDashPose.WINDUP:
			ok = ok and origin.is_equal_approx(f.position) and lift >= prev_lift
		if launch_tick < 0 and f.action_slot >= 0:
			ok = ok and is_equal_approx(f.stamina, initial_stamina - float(f.move_at(slot).stamina))
		# Presentation-only ascent: neither Shift's clock nor Space's altitude state is borrowed.
		ok = ok and f.grounded() and f.height == 0.0 and not f.height_action_active() and f.dodge_clock == -1
		if not proxy.visible: hidden = true
		if proxy.modulate.a > 0.02 and proxy.modulate.a < 0.98:
			crossfade = true
			ok = ok and proxy.alpha_cut == SpriteBase3D.ALPHA_CUT_DISABLED
		if lift > 6.0:
			var elevated: Vector2 = b.world_view.screen_point(f.position, lift)
			var screen: Vector2 = b.world_camera.unproject_position(proxy.global_position)
			ok = ok and absf(screen.y - elevated.y) < 12.0
			ok = ok and b.get_viewport_rect().has_point(elevated)
		for fx in b.bursts:
			if fx.left != fx.max: continue
			if fx.kind == "directional_rush_launch":
				launch_tick = tick
				if mode != "other": ok = ok and fx.height > 100.0 and rise_tick >= 0 and rise_tick < tick
			if fx.kind == "directional_rush_wake" and mode != "other":
				ok = ok and is_equal_approx(fx.height, prev_lift) and is_equal_approx(fx.end_height, lift)
				if close_tick >= 0 and tick > close_tick and lift < prev_lift:
					dives += 1
			if fx.kind == "directional_rush_hit": hits += 1
		if f.action_slot == -1:
			ok = ok and lift == 0.0 and proxy.visible and is_equal_approx(proxy.modulate.a, 1.0)
			ok = ok and proxy.alpha_cut == SpriteBase3D.ALPHA_CUT_DISCARD
		prev_lift = lift
		while b.impact_beat.step(): pass
	var hit := mode in ["chase", "near", "cpu", "other"]
	ok = ok and hits == int(hit) and (e.hp < start_hp) == hit and f.action_slot == -1
	if mode == "other":
		ok = ok and peak == 0 and not hidden and not crossfade
	else:
		ok = ok and peak >= 120.0 and hidden and crossfade
		if mode not in ["cancel", "switch"]:
			ok = ok and close_tick >= launch_tick and strike == close_tick + 12 and dives >= 10
		if mode == "switch":
			ok = ok and e != b.enemy and b.enemy.hp == b.enemy.panel[0]
	print("Dragon ",mode," ok=",ok," rise=",rise_tick," peak=",peak," launch=",launch_tick,
		" close=",close_tick," strike=",strike," dive_frames=",dives," real_hits=",hits)
	failed = failed or not ok
	b.queue_free()
	await process_frame
