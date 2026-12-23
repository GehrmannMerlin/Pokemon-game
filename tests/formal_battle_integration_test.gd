extends SceneTree
## 正式大厅 -> 旧选队确认 -> 自由对战 的真实个体接入回归。

const Service = preload("res://scripts/save/player_save_service.gd")
const Catalog = preload("res://scripts/save/initial_catalog.gd")
const Roster = preload("res://scripts/playtest/roster.gd")
const Training = preload("res://scripts/training_stats.gd")
const MainScene = preload("res://scenes/playtest/main.tscn")

var failures := 0
var root_dir := "user://test_runs/formal_battle/"


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_remove_tree(ProjectSettings.globalize_path(root_dir))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(root_dir))
	var service := Service.new(root_dir)
	var request := _request([257, 254, 282, 376, 724, 6])
	# 每只不同的性格与个体值，验证不会六只共用同一面板。
	var seq: Array = []
	var natures := [0, 3, 11, 16, 20, 24]
	for i in 6:
		seq.append(natures[i])
		for stat in 6:
			seq.append((i * 7 + stat * 3 + 1) % 32)
	var claimed: Dictionary = service.confirm_claim(request, seq)
	_check(bool(claimed.ok), "Formal claim fixture created.")
	if not bool(claimed.ok):
		quit(1)
		return
	var save: Dictionary = claimed.save
	# 换首发与顺序，验证只读快照把首发放第一位并保留其余相对顺序。
	var order: Array = save.party.order
	var new_order := [order[2], order[0], order[1], order[3], order[4], order[5]]
	var updated: Dictionary = service.update_party(new_order, order[2])
	_check(bool(updated.ok), "Party updated before battle.")
	save = updated.save
	var before_revision := int(save.revision)
	var snap_result: Dictionary = service.get_battle_snapshot()
	_check(bool(snap_result.ok), "Formal snapshot builds from saved party.")
	var snapshot: Dictionary = snap_result.snapshot
	_check(snapshot.members[0].uid == order[2] and snapshot.members[1].uid == order[0]
		and snapshot.members[2].uid == order[1] and snapshot.members[5].uid == order[5],
		"Snapshot puts lead first and keeps other members in relative order.")
	var distinct_natures := {}
	for member: Dictionary in snapshot.members:
		distinct_natures[String(member.nature)] = true
	_check(distinct_natures.size() == 6, "Snapshot preserves each member's own nature.")
	var playtest := MainScene.instantiate()
	playtest.allow_launcher_return = true
	playtest.formal_snapshot = snapshot
	root.add_child(playtest)
	await process_frame
	await process_frame
	var selection: Node = playtest.current_view
	_check(selection != null and selection.scene_file_path.ends_with("selection.tscn"), "Formal free battle opens the existing selection page.")
	_check(bool(selection.formal_mode) and selection._team_ids == [282, 257, 254, 376, 724, 6],
		"Formal selection shows owned members with lead first.")
	_check(selection._add_button.disabled and String(selection._add_button.text) == "已确认阵容"
		and String(selection._start_button.text) == "确认出战", "Formal selection disables adding members.")
	# 旧菜单、快捷键与装备入口不得免费改特性、取道具或删成员。
	selection._remove_team_slot(0)
	_check(selection._team_ids.size() == 6, "Formal selection cannot remove owned members.")
	selection._open_held_picker(0)
	_check(selection._held_picker == null or not selection._modal_open(), "Formal selection cannot open held item picker.")
	var right_click := InputEventMouseButton.new()
	right_click.button_index = MOUSE_BUTTON_RIGHT
	right_click.pressed = true
	selection._open_rock_menu(right_click, 0)
	_check(selection._rock_menu == null or not selection._rock_menu.visible, "Formal selection ignores legacy right-click ability menu.")
	selection._confirm_team()
	await process_frame
	await process_frame
	var battle: Node = playtest.current_view
	_check(battle != null and battle.scene_file_path.ends_with("battle.tscn"), "Confirmed formal team starts the existing battle.")
	if battle == null or not battle.scene_file_path.ends_with("battle.tscn"):
		playtest.queue_free()
		quit(1)
		return
	_check(battle.player_party.size() == 6, "Battle receives six real player members.")
	var player_ids: Array[int] = []
	for member: Dictionary in snapshot.members:
		player_ids.append(int(member.species_id))
	var enemies_ok := true
	for enemy: Variant in battle.enemy_party:
		if player_ids.has(int(enemy.species.id)):
			enemies_ok = false
	_check(enemies_ok, "Opponents exclude player members.")
	var all_panels_ok := true
	var all_abilities_ok := true
	var all_moves_ok := true
	var all_items_empty := true
	var all_stats_distinct := {}
	for index in 6:
		var fighter: Variant = battle.player_party[index]
		var member: Dictionary = snapshot.members[index]
		var species := Roster.get_species(int(member.species_id))
		var stats := Training.calculate(species.base_stats, int(member.level), member.ivs, member.evs, StringName(member.nature))
		var expected_panel := [roundi(stats[0] * 3.0), roundi(stats[1] * 2.0), roundi(stats[2] * 2.0),
			roundi(stats[3] * 2.0), roundi(stats[4] * 2.0), stats[5]]
		if fighter.panel != expected_panel:
			all_panels_ok = false
		if int(fighter.ability_id) != int(member.ability_id):
			all_abilities_ok = false
		if fighter.held_item != "":
			all_items_empty = false
		var move_names: Array = fighter.moves.map(func(m: Dictionary): return String(m.name))
		if move_names.size() != (member.moves.equipped as Array).size():
			all_moves_ok = false
		for move_id: String in member.moves.equipped:
			if not move_names.has(String(Roster.get_move(move_id).get("name", ""))):
				all_moves_ok = false
		all_stats_distinct[index] = fighter.panel.duplicate()
	_check(all_panels_ok, "Each player battle panel uses its own Lv.50 nature/IV/EV stats, not playtest max IVs.")
	_check(all_abilities_ok, "Each chosen normal/hidden ability reaches its real Fighter instance.")
	_check(all_moves_ok, "Equipped moves from saved individuals reach the battle, including short lists.")
	_check(all_items_empty, "No player member carries a held item in battle.")
	_check(int(battle.enemy_party[0].species.id) != 0, "Enemy side still uses existing free-battle opponent flow.")
	# 实际推进若干模拟帧，确认短招式表与 50 级面板可安全开战。
	battle.finish_entrance()
	await physics_frame
	for frame in 90:
		await physics_frame
		if playtest.current_view != battle:
			break
	_check(playtest.current_view == battle, "Formal battle advances steady frames without aborting.")
	var after_loaded: Dictionary = service.load_battle()
	_check(bool(after_loaded.ok) and int(after_loaded.save.revision) == before_revision
		and after_loaded.save.party.order == save.party.order and after_loaded.save.collection.keys().size() == 6,
		"Battle never writes temporary battle state back into formal save.")
	if battle != null and is_instance_valid(battle):
		battle.exit_requested.emit()
		await process_frame
		await process_frame
		_check(playtest.current_view != null and bool(playtest.current_view.formal_mode),
			"Exiting formal battle returns to the owned-roster confirmation page.")
	playtest.queue_free()
	await process_frame
	# 开发/旧测试路径：不传快照时不读写正式档，仍可自由选队。
	var dev := MainScene.instantiate()
	root.add_child(dev)
	await process_frame
	await process_frame
	var dev_selection: Node = dev.current_view
	_check(dev_selection != null and not bool(dev_selection.formal_mode) and (dev.formal_snapshot as Dictionary).is_empty(),
		"No-snapshot development route keeps the old open selection.")
	dev.queue_free()
	await process_frame
	var unchanged: Dictionary = service.load_battle()
	_check(bool(unchanged.ok) and int(unchanged.save.revision) == before_revision, "Development route leaves formal save untouched.")
	_remove_tree(ProjectSettings.globalize_path(root_dir))
	if failures == 0:
		print("Formal battle integration test passed: real individuals, abilities, moves, empty items, short-move safety and formal restrictions.")
	quit(0 if failures == 0 else 1)


func _request(ids: Array) -> Dictionary:
	var members: Array = []
	for value: Variant in ids:
		var runtime := int(value)
		var options := Catalog.ability_options(Catalog.species_for(runtime))
		var chosen: Dictionary = options[options.size() - 1]
		members.append({"species_id": runtime, "form_key": "0", "ability_id": int(chosen.id),
			"ability_slot": String(chosen.slot)})
	return {"character_id": "may", "outfit_id": "default", "nickname": "小遥", "members": members}


func _remove_tree(full_path: String) -> void:
	if not DirAccess.dir_exists_absolute(full_path):
		return
	var dir := DirAccess.open(full_path)
	if dir == null:
		return
	dir.list_dir_begin()
	var entry := dir.get_next()
	while not entry.is_empty():
		if entry != "." and entry != "..":
			var child := full_path.path_join(entry)
			if dir.current_is_dir():
				_remove_tree(child)
			else:
				DirAccess.remove_absolute(child)
		entry = dir.get_next()
	dir.list_dir_end()
	DirAccess.remove_absolute(full_path)


func _check(condition: bool, message: String) -> bool:
	if not condition:
		failures += 1
		push_error(message)
	return condition
