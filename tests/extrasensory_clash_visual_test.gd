extends SceneTree

const Battle = preload("res://scenes/playtest/battle.tscn")
const Roster = preload("res://scripts/playtest/roster.gd")
const ClashArt = preload("res://scenes/playtest/ranged_clash_effect.gd")
var failures := 0
var checks := 0
var captures := ""
var graphical := false

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL: ", label)

func run() -> void:
	var args := OS.get_cmdline_user_args()
	graphical = DisplayServer.get_name() != "headless"
	if graphical:
		root.size = Vector2i(896, 640)
		if not args.is_empty():
			captures = args[0]
			DirAccess.make_dir_recursive_absolute(captures)
	check(ClashArt._is_sustained(Roster.get_move("extrasensory")), "Extrasensory is a sustained clash participant")
	check(not ClashArt._is_sustained(Roster.get_move("water_gun")), "Water Gun remains a discrete projectile")
	await fight("win", 658, 370, "water_gun")
	await fight("lose", 370, 658, "hydro_pump")
	await fight("tie", 481, 481, "extrasensory")
	await create_timer(0.25).timeout
	print("EXTRASENSORY CLASH: ", checks, " checks, failures=", failures, ", graphical=", graphical)
	quit(int(failures > 0))

func equip(f, key: String, slot: int = 0) -> void:
	var move: Dictionary = Roster.get_move(key).duplicate()
	f.moves[slot] = move
	f.pp_left[slot] = int(move.pp)
	f.pp_max[slot] = int(move.pp)

func fight(mode: String, player_id: int, enemy_id: int, rival_move: String) -> void:
	var b := Battle.instantiate()
	b.get_node("Arena").dusk = true
	root.add_child(b)
	b.set_physics_process(false)
	b.setup(player_id, enemy_id)
	b.finish_entrance()
	var f = b.player
	var e = b.enemy
	if f == null or e == null:
		check(false, mode + ": initialized real battle")
		b.free()
		return
	f.ability_id = 0
	e.ability_id = 0
	f.position = Vector2(330, 405)
	e.position = Vector2(1430, 740)
	var extra = e if mode == "lose" else f
	var rival = f if mode == "lose" else e
	equip(extra, "extrasensory")
	equip(rival, rival_move)
	for seed_value in range(100):
		b.hit_rng.seed = seed_value
		if b.hit_rng.randi_range(1, 100) < 70:
			b.hit_rng.seed = seed_value
			break
	b.condition_rng.seed = 0
	var f_hp: int = f.hp
	var e_hp: int = e.hp
	var extra_pp: int = extra.pp_left[0]
	var rival_pp: int = rival.pp_left[0]
	var held := 0
	var holds_hp := true
	var saw_prison := false
	var winner_ok := false
	var captured_release := false
	var captured_after := false
	var caught_before_result := false
	var ending_sources := 0
	for tick in range(330):
		b.advance(Vector2.ZERO, false, [0] if tick == 2 else [], Vector2.ZERO, [0] if tick == 2 else [])
		if not b.ranged_clashes.is_empty():
			held += 1
			holds_hp = holds_hp and f.hp == f_hp and e.hp == e_hp
			caught_before_result = caught_before_result or not b._six_catches.is_empty()
			var c: Dictionary = b.ranged_clashes[0]
			var psy_index := 0 if c.first.source == extra else 1
			winner_ok = int(c.winner) == (-1 if mode == "tie" else psy_index if mode == "win" else 1 - psy_index)
			if graphical and held in [4, 55, 112, 149]:
				await process_frame
				await RenderingServer.frame_post_draw
				var image := root.get_texture().get_image()
				var mouth: Vector2 = b._six_muzzle(extra, c.position)
				var center: Vector2 = b.world_view.screen_point(c.position, float(c.height) + 35.0)
				var connected := beam_samples(image, mouth, center)
				print(mode, " clash age=", held - 1, " pink span samples=", connected, "/5")
				check(connected >= 4, mode + ": pink beam occupies source-to-clash span at age %d" % (held - 1))
				if not captures.is_empty():
					image.save_png(captures.path_join("%s_clash_%03d.png" % [mode, held - 1]))
		elif held == 0 and graphical and not captured_release:
			for shot: Dictionary in b.projectiles:
				if shot.source != extra or Vector2(shot.position).distance_to(extra.position) < 260.0:
					continue
				await process_frame
				await RenderingServer.frame_post_draw
				var image := root.get_texture().get_image()
				if not captures.is_empty():
					image.save_png(captures.path_join(mode + "_flight.png"))
				captured_release = true
				break
		for burst: Dictionary in b.bursts:
			if burst.kind in ["ranged_clash_tie", "ranged_clash_break"] and burst.left == burst.max:
				ending_sources = burst.get("extrasensory_endings", []).size()
		if not b._six_catches.is_empty():
			saw_prison = true
			if graphical and not captures.is_empty() and not captured_after and b._six_catch_profile(b._six_catches.values()[0]).x > 35.0:
				await process_frame
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_png(captures.path_join(mode + "_prison.png"))
				captured_after = true
		while b.impact_beat.step(): pass
	check(held == b.RANGED_CLASH_FRAMES, mode + ": normal 150-frame clash")
	check(winner_ok, mode + ": original clash winner")
	check(holds_hp and not caught_before_result, mode + ": no body hit or victim prison during clash")
	check(extra.pp_left[0] == extra_pp - 1 and rival.pp_left[0] == rival_pp - 1, mode + ": one PP each")
	check(saw_prison == (mode == "win"), mode + ": prison only on winning actual Extrasensory hit")
	check(ending_sources == (0 if mode == "win" else 1 if mode == "lose" else 2),
		mode + ": only defeated Extrasensory beams get cosmetic retraction")
	check(b.ranged_clashes.is_empty() and b.projectiles.is_empty() and b._six_catches.is_empty(), mode + ": no orphaned visual or attack")
	print(mode, " held=", held, " winner_ok=", winner_ok, " caught=", saw_prison, " HP ", f_hp - f.hp, " / ", e_hp - e.hp, " endings=", ending_sources)
	b.free()
	await process_frame

func beam_samples(image: Image, mouth: Vector2, center: Vector2) -> int:
	# Probe five stations along the span, well away from the shared pressure flash and sprites.
	var n := 0
	for t in [0.18, 0.30, 0.42, 0.54, 0.66]:
		var p: Vector2i = Vector2i(mouth.lerp(center, t))
		var pink := 0
		for y in range(maxi(0,p.y-9), mini(image.get_height(), p.y+10)):
			for x in range(maxi(0,p.x-9), mini(image.get_width(), p.x+10)):
				var color := image.get_pixel(x,y)
				pink += int(color.r > 0.60 and color.r - color.g > 0.15 and color.b > 0.26 and color.g < 0.78)
		n += int(pink >= 3)
	return n

