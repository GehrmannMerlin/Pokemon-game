extends SceneTree

const Battle = preload("res://scenes/playtest/battle.tscn")
const Fighter = preload("res://scenes/playtest/fighter.gd")
const Roster = preload("res://scripts/playtest/roster.gd")
const Layout = preload("res://scenes/playtest/arena_art.gd")
const Technique = preload("res://scenes/playtest/close_technique_effect.gd")

var failures := 0


func _initialize() -> void:
	run.call_deferred()


func run() -> void:
	for config in [
		["poison_jab", 15, "hit", 0],
		["poison_jab", 15, "poison", 6],
		["poison_jab", 15, "immune_poison", 6],
		["poison_jab", 15, "chase", 6],
		["poison_jab", 15, "dodge", 6],
		["aqua_tail", 160, "hit", 0],
		["aqua_tail", 160, "miss", 0],
		["aqua_tail", 160, "chase", 0],
		["aqua_tail", 160, "dodge", 0],
		["aqua_tail", 160, "substitute", 0],
		["bulldoze", 34, "hit", 0],
		["bulldoze", 34, "range", 0],
		["bulldoze", 34, "quarter", 0],
		["bulldoze", 34, "corner", 0],
		["bulldoze", 34, "air", 0],
		["bulldoze", 34, "floor", 0],
		["bulldoze", 34, "cancel", 0],
	]:
		await run_case(config[0], config[1], config[2], config[3])
	await test_tail_attachment()
	print("close_technique: ", failures, " failed")
	quit(int(failures > 0))


func run_case(id: String, species: int, mode: String, condition_seed: int) -> void:
	var b := Battle.instantiate()
	root.add_child(b)
	b.set_physics_process(false)
	b.setup(species, 252)
	b.finish_entrance()
	var p: Fighter = b.player
	var e: Fighter = b.enemy
	var slot: int = p.species.moves.find(id)
	assert(slot >= 0, str([id, p.species.moves]))
	var move: Dictionary = Roster.get_move(id)
	p.position = Vector2(840, 580)
	p.facing = Vector2.RIGHT
	e.position = p.position + Vector2.RIGHT * 42.0
	if mode == "range":
		e.position = Layout.FLOOR.end
	elif mode == "quarter":
		p.position = Layout.FLOOR.get_center()
		e.position = p.position + Vector2.RIGHT * 325.0
	elif mode == "corner":
		p.position = Layout.FLOOR.position
		e.position = p.position + Vector2(360, 360)
	elif mode in ["chase", "dodge"]:
		p.position = Vector2(235, 375)
		e.position = Vector2(1460, 375)
		e.facing = Vector2.DOWN
	p.ability_id = 0
	e.ability_id = 0
	if mode == "immune_poison": e.ability_id = 17
	if mode == "floor": e.stages.speed = -Fighter.ATTACK_STAGE_LIMIT
	if mode == "miss": p.moves[slot] = move.duplicate()
	if mode == "miss": p.moves[slot].accuracy = 0.001
	if mode == "substitute": e.substitute_hp = e.hp
	b.hit_rng.seed = 0
	b.condition_rng.seed = condition_seed
	var hp := e.hp
	var pp := int(p.pp_left[slot])
	var cast_frame := -1
	var close_tick := -1
	var curved := false
	var counts := {"cast": 0, "hit": 0, "status": 0}
	var draw_calls := [0, 0]
	b.ground_effects.draw.connect(func(): draw_calls[0] += 1)
	b.orb_effects.draw.connect(func(): draw_calls[1] += 1)
	for i in (112 if mode in ["chase", "dodge"] else 62):
		if mode == "cancel" and i == 8: b._cancel(p)
		if mode == "air" and i == 3:
			# Starts early enough to be airborne when the real stomp resolves.
			b.advance(Vector2.ZERO, false, [], Vector2.ZERO, [], true)
		else:
			var dodge := mode == "dodge" and close_tick >= 0 and i == close_tick + 8
			var pursuing := mode == "chase" and p.lock_dash_pose == Fighter.LockDashPose.DASH
			b.advance(Vector2.ZERO, false, [slot] if i == 2 else [],
				Vector2.DOWN if pursuing or dodge else Vector2.ZERO, [], false, false, dodge)
		if p.lock_dash_pose == Fighter.LockDashPose.CLOSE and close_tick < 0:
			close_tick = i
		curved = curved or p.position.y > 390.0
		if cast_frame < 0 and p.last_move == move.name:
			cast_frame = i
		for burst in b.bursts:
			if burst.kind == "close_technique" and burst.get("style") == id and burst.left == burst.max:
				counts[burst.phase] += 1
		# Execute the production draw signals during windup and with live cast/hit/status bursts.
		if i == 5 or (cast_frame >= 0 and i in [cast_frame, cast_frame + 4, cast_frame + 12]):
			b.ground_effects.queue_redraw()
			b.orb_effects.queue_redraw()
			await process_frame
			RenderingServer.force_draw()
		while b.impact_beat.step(): pass
	var damage := hp - e.hp
	var status := e.major == "中毒" or (id == "bulldoze" and mode != "floor" and int(e.stages.speed) < 0)
	var should_hit := mode in ["hit", "floor", "poison", "immune_poison", "chase", "quarter", "corner"]
	var should_status := mode == "poison" or (mode == "chase" and id == "poison_jab") or (id == "bulldoze" and mode in ["hit", "quarter", "corner"])
	var should_cast := mode != "cancel"
	var audio := MoveSfx.stream_for(move)
	var expected_damage: int = {"poison_jab":93, "aqua_tail":29, "bulldoze":19}[id] if should_hit else 0
	var game_ok := damage == expected_damage and status == should_status and (cast_frame >= 0) == should_cast
	if id == "bulldoze" and should_cast: game_ok = game_ok and cast_frame == 16
	if mode in ["chase", "dodge"]:
		game_ok = game_ok and close_tick >= 0 and cast_frame - close_tick == 12
	if mode == "chase": game_ok = game_ok and curved
	game_ok = game_ok and (pp - int(p.pp_left[slot])) == int(should_cast)
	var fx_ok: bool = counts.cast == int(should_cast) and counts.hit == int(should_hit) and counts.status == int(should_status)
	var draw_ok: bool = mini(draw_calls[0], draw_calls[1]) >= (3 if should_cast else 1)
	var ok := game_ok and fx_ok and draw_ok and audio != null and audio.resource_path.ends_with("/" + id + ".wav")
	print(id, "/", mode, " ok=", ok, " damage=", damage, " cast_tick=", cast_frame,
		" status=", status, " events=", counts, " draw_callbacks=", draw_calls, " audio=", audio.resource_path if audio else "-")
	if not ok: failures += 1
	b.free()


func test_tail_attachment() -> void:
	var b := Battle.instantiate()
	root.add_child(b)
	b.set_physics_process(false)
	b.setup(160, 252)
	b.finish_entrance()
	var p: Fighter = b.player
	p.position = Vector2(840, 580)
	var cast := Technique.event("aqua_tail", "cast", p, Vector2.RIGHT, 65.0)
	var first: Vector2 = Technique.project(b.world_view, cast).origin
	p.position += Vector2(48, 0)
	var attached: Vector2 = Technique.project(b.world_view, cast).origin
	cast["left"] = 2
	var released: Vector2 = Technique.project(b.world_view, cast).origin
	var ok := first.distance_to(attached) > 10.0 and first.is_equal_approx(released)
	print("aqua_tail/attachment ok=", ok)
	if not ok: failures += 1
	b.free()
	await process_frame
