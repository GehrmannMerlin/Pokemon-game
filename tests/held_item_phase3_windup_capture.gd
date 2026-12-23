extends "res://tests/held_item_ui_capture.gd"

const Battle = preload("res://scenes/playtest/battle.tscn")
const Arena = preload("res://scenes/playtest/arena_art.gd")


func _capture_flow(tag: String) -> void:
	for key in ["water_gun", "swift", "pound"]:
		var b = Battle.instantiate()
		root.add_child(b)
		b.set_physics_process(false)
		var players: Array[int] = [252, 255]
		var enemies: Array[int] = [255, 252]
		var abilities: Array[int] = []
		b.setup_teams(players, enemies, Roster.DEFAULT_NATURE, abilities, abilities, {}, {})
		b.finish_entrance()
		var f = b.player
		var t = b.enemy
		f.ability_id = 0
		t.ability_id = 0
		f.moves[0] = Roster.get_move(key).duplicate(true)
		f.reset_pp()
		f.position = Arena.FLOOR.position + Vector2(30, 30)
		t.position = Arena.FLOOR.end - Vector2(30, 30)
		var file := ""
		if key == "pound":
			t.held_item = "附着针"
			f.position = Vector2(650, 480)
			t.position = Vector2(682, 480)
			for i in 30:
				b.advance(Vector2.ZERO, false, [0] if i == 0 else [])
				if not f.held_item.is_empty():
					break
			_check(HeldItems.effective_id(f) == "stickybarb" and t.held_item == "", "contact transfers barb")
			file = "32_barb_transfer"
		else:
			# Use a guaranteed low-HP trigger so the capture does not depend on a random roll.
			f.held_item = "释陀果" if key == "water_gun" else "节拍器"
			f.hp = 100
			t.held_item = "奇秘果"
			t.hp = 100
			b._tick_held_item(t)
			if key == "swift":
				f.metronome_slot = 0
				f.metronome_move = f.moves[0].name
				f.metronome_tier = 3
			b.advance(Vector2.ZERO, false, [0])
			_check(f.action_slot == 0 and f.windup_left > 0 and t.micle_ready, key + " windup and Micle")
			_check(f.windup_item_notice == "释陀果" if key == "water_gun" else f.metronome_tier == 3,
				key + " priority / Metronome HUD")
			file = "30_soft_windup" if key == "water_gun" else "31_hard_windup"
		b.hud.refresh()
		await _snap("%s_%s.png" % [tag, file])
		await create_timer(0.4).timeout
		b.free()
		await process_frame
