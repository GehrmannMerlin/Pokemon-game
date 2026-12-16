extends SceneTree

const Battle = preload("res://scenes/playtest/battle.tscn")
const Roster = preload("res://scripts/playtest/roster.gd")

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var failed := false
	for key in ["tackle", "take_down", "double_edge", "giga_impact"]:
		var move := Roster.get_move(key)
		for mode: String in ["hit", "miss", "rock_head"]:
			var b := Battle.instantiate()
			root.size = Vector2i(896,640)
			root.add_child(b)
			b.set_physics_process(false)
			b.setup(57, 252)
			b.finish_entrance()
			var f = b.player
			var e = b.enemy
			f.moves = f.moves.duplicate()
			f.moves[0] = move
			f.ability_id = 69 if mode == "rock_head" else 0
			f.position = Vector2(650,600)
			e.position = f.position + Vector2(590, -180)
			b.hit_rng.seed = 42
			var hp: int = e.hp
			var own: int = f.hp
			var events := []
			for tick in 85:
				if mode == "miss" and f.lock_dash_strike_frame == b.frame_number + 1:
					e.dodge_clock = e.DODGE_INVULNERABLE_START
				b.advance(Vector2.LEFT if tick == 3 else Vector2.ZERO,false,[0] if tick == 3 else [],Vector2.ZERO,[])
				for fx in b.bursts:
					if fx.left == fx.max and fx.kind.begins_with("ram_"): events.append(fx.kind)
				if DisplayServer.get_name() != "headless" and mode == "hit" and tick < 65:
					await process_frame
					await RenderingServer.frame_post_draw
					if tick % 2 == 0:
						root.get_texture().get_image().save_png(OS.get_environment("TEMP").path_join("ram_"+key+("%03d.png" % (tick>>1))))
			var hit := mode != "miss"
			var recoil := mode == "hit" and move.has("recoil_fraction")
			var ok := events.count("ram_wake")==1 and events.count("ram_hit")==int(hit) and events.count("ram_recoil")==int(recoil)
			ok = ok and (e.hp < hp)==hit and (f.hp < own)==recoil
			print(key, " ", mode, " ", events, " ", ok)
			failed = failed or not ok
			b.queue_free()
			await process_frame
	# Quick Attack keeps the initial facing even with a target behind the user.
	var arena := Battle.instantiate()
	root.add_child(arena)
	arena.set_physics_process(false)
	arena.setup(57, 252)
	arena.finish_entrance()
	arena.player.moves = arena.player.moves.duplicate()
	arena.player.moves[0] = Roster.get_move("quick_attack")
	arena.player.position = Vector2(850, 600)
	arena.enemy.position = Vector2(450, 600)
	arena.player.facing = Vector2.RIGHT
	arena.advance(Vector2.LEFT, false, [0], Vector2.ZERO, [])
	var free_dash: bool = arena.player.position.x > 850 and not arena.player.has_locked_dash_armor()
	print("quick_attack free dash ", free_dash)
	arena.queue_free()
	await create_timer(0.3, true, false, true).timeout
	quit(int(failed or not free_dash))
