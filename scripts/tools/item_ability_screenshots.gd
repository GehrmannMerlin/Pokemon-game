extends SceneTree
## 五种携带物特性实机画面采集（真实 Godot 渲染，896×640）。
## 运行：godot --path . --script res://scripts/tools/item_ability_screenshots.gd -- <输出目录>

const Battle = preload("res://scenes/playtest/battle.tscn")
const Roster = preload("res://scripts/playtest/roster.gd")
const Abilities = preload("res://scripts/playtest/ability_registry.gd")
const HeldItems = preload("res://scripts/playtest/held_items.gd")
const FirstEncounter = preload("res://scripts/first_encounter.gd")

var _out := "user://item-ability-shots"


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if not args.is_empty():
		_out = args[0]
	DirAccess.make_dir_recursive_absolute(_out)
	_run.call_deferred()


func _ints(values: Array) -> Array[int]:
	var out: Array[int] = []
	for value in values:
		out.append(int(value))
	return out


func _settle() -> void:
	for step in 4:
		await process_frame
	await RenderingServer.frame_post_draw


func _save(file_name: String) -> void:
	root.get_texture().get_image().save_png(_out.path_join(file_name))


func _battle(ours: Array, foes: Array, own_abilities: Array = [], foe_abilities: Array = [],
		own_items: Dictionary = {}, foe_items: Dictionary = {}) -> Node:
	var b = Battle.instantiate()
	root.add_child(b)
	b.set_physics_process(false)
	b.setup_teams(_ints(ours), _ints(foes), Roster.DEFAULT_NATURE,
		_ints(own_abilities), _ints(foe_abilities), own_items, foe_items)
	await process_frame
	b.finish_entrance()
	b.hit_rng.seed = 123
	b.condition_rng.seed = 456
	b.crit_rng.seed = 1
	b.item_ability_rng.seed = 789
	return b


func _close(b: Node) -> void:
	b.queue_free()
	await process_frame
	await process_frame


func _custom_move(name: String, element: String, category: String, power: float,
		extra: Dictionary = {}) -> Dictionary:
	var move := {"name": name, "type": element, "category": category, "power": power,
		"accuracy": 0, "always_hits": true, "pp": 20, "kind": "melee",
		"windup": 0.05, "recovery": 0.08, "stamina": 0.0, "reach": 70.0, "width": 80.0,
		"contact": true}
	move.merge(extra, true)
	return move


func _equip(fighter, move_key: String, move: Dictionary, slot := 0) -> void:
	var copy := move.duplicate(true)
	if not copy.has("pp"):
		copy["pp"] = 20
	fighter.moves[slot] = copy
	if slot >= fighter.pp_left.size():
		fighter.pp_left.resize(slot + 1)
		fighter.pp_max.resize(slot + 1)
		fighter.pp_spent.resize(slot + 1)
	fighter.pp_max[slot] = int(copy.get("pp", 20))
	fighter.pp_left[slot] = int(copy.get("pp", 20))
	fighter.pp_spent[slot] = 0
	fighter.cooldowns[slot] = 0
	fighter.cooldown_totals[slot] = 0


func _advance(b: Node, count: int) -> void:
	for i in count:
		b.advance(Vector2.ZERO, false, [], Vector2.ZERO, [])


func _place_melee(b: Node, distance := 35.0) -> void:
	var f = b.player
	var t = b.enemy
	for who in [f, t]:
		who.hit_retreat_pending = false
		who.hit_retreat_left = 0
		who.hit_pose_clock = -1
		who.dodge_clock = -1
		who.ace_return_clock = -1
		who.height = 0.0
		who.break_left = 0
		who.major = ""
		who.effects.clear()
		who.action_slot = -1
		who.recovery_left = 0
		who.attack_flash = 0
	f.position = Vector2(400, 480)
	t.position = Vector2(400 + distance, 480)
	f.facing = Vector2.RIGHT
	t.facing = Vector2.LEFT
	b._update_effective_speed(f)
	b._update_effective_speed(t)


func _drive_cast(b: Node, side: int, slot := 0, max_frames := 80) -> void:
	var actor = b.player if side == 0 else b.enemy
	actor.stamina = maxf(actor.stamina, float(actor.max_stamina))
	if slot < actor.pp_left.size():
		actor.pp_left[slot] = maxi(int(actor.pp_left[slot]), 20)
	actor.cooldowns[slot] = 0
	actor.break_left = 0
	actor.fail_left = 0
	actor.effects.erase("畏缩")
	for i in max_frames:
		if side == 0:
			b.advance(Vector2.ZERO, false, [slot] if i == 0 else [], Vector2.ZERO, [])
		else:
			b.advance(Vector2.ZERO, false, [], Vector2.ZERO, [slot] if i == 0 else [])
		if i > 4 and actor.action_slot < 0 and actor.recovery_left == 0 and actor.attack_flash == 0 \
				and b.projectiles.is_empty() and b._item_casts.is_empty():
			break


func _run() -> void:
	root.size = Vector2i(896, 640)
	await process_frame
	await _shot_details_magician()
	await _shot_pickup()
	await _shot_harvest()
	await _shot_sticky_hold()
	await _shot_pickpocket()
	await _shot_magician()
	await _shot_chain()
	print("Item ability screenshots written to ", ProjectSettings.globalize_path(_out))
	quit(0)


func _shot_details_magician() -> void:
	var Details = load("res://scenes/ui/creature_details.tscn")
	var details: Control = Details.instantiate()
	details.name = "CreatureDetails"
	root.add_child(details)
	await process_frame
	var species := Roster.get_species(653)
	var moves := Roster.loadout(species)
	for index in moves.size():
		var move := moves[index].duplicate()
		move["learn"] = species.learn[index]
		moves[index] = move
	var choices: Array[Dictionary] = []
	for slot: String in ["default", "secondary", "hidden"]:
		var ability_id: int = Abilities.slots_for(species)[slot]
		if ability_id == 0:
			continue
		choices.append({"id": ability_id, "name": Abilities.label_for(ability_id),
			"detail": Abilities.detail_for(ability_id), "hidden": slot == "hidden"})
	details.present({
		"species": species,
		"portrait": Roster.portrait(species),
		"level": Roster.PLAYTEST_LEVEL,
		"stats": Roster.stats(species),
		"ability": Abilities.label_for(170),
		"ability_detail": Abilities.detail_for(170),
		"ability_id": 170,
		"ability_choices": choices,
		"select_ability": func(_id: int): pass,
		"nature_id": Roster.DEFAULT_NATURE,
		"first_encounter": FirstEncounter.get_record({}),
		"experience": {"total": Roster.experience_at(Roster.PLAYTEST_LEVEL, species.growth_group),
			"remaining": 0, "fraction": 1.0},
		"moves": moves,
		"slot_keys": ["U", "I", "O", "P"],
	}, "进入试玩对战", func(): pass)
	await _settle()
	await _save("00_details_magician.png")
	root.remove_child(details)
	details.queue_free()
	await process_frame


func _shot_pickup() -> void:
	var b = await _battle([52, 255], [255, 255], [53, 0], [0, 0])
	var f = b.player
	var t = b.enemy
	f.held_item = ""
	t.held_item = HeldItems.canonical_name("sitrusberry")
	t.panel[0] = 5000
	t.hp = 5000
	for who in [f, t]:
		who.stamina = 0.0
		who.cooldowns.fill(99999)
		for slot in range(who.pp_left.size()):
			who.pp_left[slot] = 0
	t.hp = 2000
	_advance(b, 600)
	print("PICKUP shot: frame=", b.frame_number, " player=", f.held_item, " enemy=", t.held_item,
		" feedback=", b.feedback_texts.map(func(x): return x.get("text")))
	b.hud.refresh()
	await _settle()
	await _save("01_pickup_meowth.png")
	await _close(b)


func _shot_harvest() -> void:
	var b = await _battle([357, 255], [255, 255], [139, 0], [0, 0])
	var f = b.player
	var t = b.enemy
	f.panel[0] = 5000
	f.hp = 5000
	f.held_item = HeldItems.canonical_name("sitrusberry")
	t.held_item = ""
	for who in [f, t]:
		who.stamina = 0.0
		who.cooldowns.fill(99999)
		for slot in range(who.pp_left.size()):
			who.pp_left[slot] = 0
	f.hp = 2000
	b.advance(Vector2.ZERO, false, [], Vector2.ZERO, [])
	b.weather.start_for("sun", b.frame_number, 3000)
	b.weather_effects.queue_redraw()
	_advance(b, 599)
	print("HARVEST shot: frame=", b.frame_number, " player=", f.held_item, " hp=", f.hp,
		" feedback=", b.feedback_texts.map(func(x): return x.get("text")))
	b.hud.refresh()
	await _settle()
	await _save("02_harvest_tropius.png")
	await _close(b)


func _shot_sticky_hold() -> void:
	var b = await _battle([422, 255], [653, 255], [60, 0], [170, 0])
	var f = b.player
	var t = b.enemy
	f.held_item = HeldItems.canonical_name("leftovers")
	t.held_item = ""
	f.panel[0] = 5000
	f.hp = 5000
	t.panel[0] = 5000
	t.hp = 5000
	_place_melee(b, 35.0)
	_equip(t, "接触", _custom_move("接触试探", "normal", "physical", 20.0, {"contact": true}))
	_drive_cast(b, 1)
	print("STICKY shot: player=", f.held_item, " enemy=", t.held_item,
		" feedback=", b.feedback_texts.map(func(x): return [x.get("fighter") == f, x.get("text")]))
	b.hud.refresh()
	await _settle()
	await _save("03_sticky_hold_blocked.png")
	await _close(b)


func _shot_pickpocket() -> void:
	var b = await _battle([255, 255], [273, 255], [0, 0], [124, 0])
	var f = b.player
	var t = b.enemy
	f.held_item = HeldItems.canonical_name("leftovers")
	t.held_item = ""
	f.panel[0] = 5000
	f.hp = 5000
	t.panel[0] = 5000
	t.hp = 5000
	_place_melee(b, 35.0)
	_equip(f, "接触", _custom_move("接触攻击", "normal", "physical", 25.0, {"contact": true}))
	_drive_cast(b, 0)
	print("PICKPOCKET shot: player=", f.held_item, " enemy=", t.held_item,
		" feedback=", b.feedback_texts.map(func(x): return [x.get("fighter") == t, x.get("text")]))
	b.hud.refresh()
	await _settle()
	await _save("04_pickpocket_steal.png")
	await _close(b)


func _shot_magician() -> void:
	var b = await _battle([653, 255], [255, 255], [170, 0], [0, 0])
	var f = b.player
	var t = b.enemy
	f.held_item = ""
	t.held_item = HeldItems.canonical_name("leftovers")
	f.panel[0] = 5000
	f.hp = 5000
	t.panel[0] = 5000
	t.hp = 5000
	_place_melee(b, 35.0)
	_equip(f, "接触", _custom_move("接触魔法", "normal", "physical", 25.0, {"contact": true}))
	_drive_cast(b, 0)
	print("MAGICIAN shot: player=", f.held_item, " enemy=", t.held_item,
		" feedback=", b.feedback_texts.map(func(x): return [x.get("fighter") == f, x.get("text")]))
	b.hud.refresh()
	await _settle()
	await _save("05_magician_steal.png")
	await _close(b)


func _shot_chain() -> void:
	var b = await _battle([653, 255], [273, 255], [170, 0], [124, 0])
	var f = b.player
	var t = b.enemy
	f.held_item = ""
	t.held_item = HeldItems.canonical_name("leftovers")
	f.panel[0] = 5000
	f.hp = 5000
	t.panel[0] = 5000
	t.hp = 5000
	_place_melee(b, 35.0)
	_equip(f, "接触", _custom_move("接触连续", "normal", "physical", 25.0, {"contact": true}))
	_drive_cast(b, 0)
	print("CHAIN shot: player=", f.held_item, " enemy=", t.held_item,
		" feedback=", b.feedback_texts.map(func(x): return x.get("text")))
	b.hud.refresh()
	await _settle()
	await _save("06_magician_pickpocket_chain.png")
	await _close(b)
