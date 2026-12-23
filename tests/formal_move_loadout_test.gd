extends SceneTree
## 正式配招接入：一招、四招与不同 UID 成员逐槽一致，空槽无效，切换与再战不回退预设。

const Service = preload("res://scripts/save/player_save_service.gd")
const Catalog = preload("res://scripts/save/initial_catalog.gd")
const Roster = preload("res://scripts/playtest/roster.gd")
const MainScene = preload("res://scenes/playtest/main.tscn")
const BattleScene = preload("res://scenes/playtest/battle.tscn")

var failures := 0
var root_dir := "user://test_runs/formal_loadout/"


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_remove_tree(ProjectSettings.globalize_path(root_dir))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(root_dir))
	var service := Service.new(root_dir)
	var ids := [9, 5, 282, 376, 724, 254]
	var members: Array = []
	for value: Variant in ids:
		var runtime := int(value)
		var options := Catalog.ability_options(Catalog.species_for(runtime))
		members.append({"species_id": runtime, "form_key": "0",
			"ability_id": int(options[0].id), "ability_slot": String(options[0].slot)})
	# 水箭龟只带一招；火恐龙带四招且顺序非物种预设；其余合法默认配招。
	members[0]["equipped"] = ["water_pulse"]
	members[1]["equipped"] = ["flare_blitz", "dragon_breath", "flamethrower", "fire_fang"]
	members[2]["equipped"] = ["moonblast", "confusion"]
	_check(Catalog.validate_loadout(9, members[0]["equipped"]).ok, "One-move loadout is valid.")
	_check(Catalog.validate_loadout(5, members[1]["equipped"]).ok, "Four-move ordered loadout is valid.")
	var claimed: Dictionary = service.confirm_claim({"character_id": "may", "outfit_id": "default",
		"nickname": "配招验收", "members": members}, [4])
	_check(bool(claimed.ok), "Formal claim with custom loadouts succeeds.")
	if not bool(claimed.ok):
		quit(1)
		return
	var save: Dictionary = claimed.save
	var snapshot: Dictionary = service.get_battle_snapshot().snapshot
	_check(snapshot.members.size() == 6, "Snapshot contains six members.")
	_check(String(snapshot.members[0].uid) != String(snapshot.members[1].uid), "Members carry distinct UIDs.")
	_check(snapshot.members[0].moves.equipped == ["water_pulse"]
		and snapshot.members[1].moves.equipped == ["flare_blitz", "dragon_breath", "flamethrower", "fire_fang"],
		"Snapshot keeps each member's ordered equipped moves.")
	_check(snapshot.members[1].moves.learned == Catalog.free_moves(5), "Snapshot learned list is the full free pool.")

	var playtest: Node = MainScene.instantiate()
	playtest.allow_launcher_return = true
	playtest.formal_snapshot = snapshot
	root.add_child(playtest)
	await process_frame
	await process_frame
	var selection: Node = playtest.current_view
	_check(selection != null and bool(selection.formal_mode), "Formal snapshot opens owned roster confirmation.")
	selection._confirm_team()
	await process_frame
	await process_frame
	var battle: Node = playtest.current_view
	_check(battle != null and battle.scene_file_path.ends_with("battle.tscn"), "Formal battle instantiates.")
	if battle == null:
		playtest.queue_free()
		quit(1)
		return
	battle.finish_entrance()
	# 逐槽核对一招与四招成员。
	var one_move: Variant = battle.player_party[0]
	var four_move: Variant = battle.player_party[1]
	var one_move_slot_count_ok: bool = one_move.moves.size() == 1
	_check(one_move_slot_count_ok, "One-move fighter exposes exactly one slot.")
	_check(one_move.moves.size() >= 1 and one_move.equipped_move(0).official_move_id == int(Roster.get_move("water_pulse").official_move_id),
		"One-move fighter slot 0 matches saved order.")
	var expected_ids := [0, 0, 0, 0]
	var expected_move_ids := ["flare_blitz", "dragon_breath", "flamethrower", "fire_fang"]
	_check(four_move.moves.size() == 4, "Four-move fighter exposes four slots.")
	for slot in 4:
		var expected: Dictionary = Roster.get_move(expected_move_ids[slot])
		var actual: Dictionary = four_move.equipped_move(slot)
		expected_ids[slot] = int(expected.official_move_id)
		_check(int(actual.official_move_id) == int(expected.official_move_id)
			and String(actual.name) == String(expected.name),
			"Slot %d matches the saved order (%s)." % [slot, expected_move_ids[slot]])
	var third: Variant = battle.player_party[2]
	_check(third.moves.size() == 2 and third.equipped_move(0).name == String(Roster.get_move("moonblast").name)
		and third.equipped_move(1).name == String(Roster.get_move("confusion").name),
		"Two-move member preserves its own order independently.")
	# 空槽按键无效：advance 传入越界槽位不应起手或报错。
	battle.advance(Vector2.ZERO, false, [1], Vector2.ZERO, [], false, false)
	_check(one_move.action_slot == -1 and one_move.windup_left <= 0.0,
		"Invalid empty-slot input does nothing and does not start a move.")
	battle.advance(Vector2.ZERO, false, [3], Vector2.ZERO, [], false, false)
	_check(one_move.action_slot == -1, "Another empty slot input also has no effect.")
	# 切换成员后仍按该成员保存顺序。先切换首发到火恐龙（队伍槽 1）。
	var switched: bool = battle.switch_player_to_slot(1)
	_check(switched, "Voluntary switch to second member is accepted.")
	for frame in 160:
		battle.advance(Vector2.ZERO, false, [], Vector2.ZERO, [], false, false)
		if battle.player == four_move:
			break
	_check(battle.player == four_move and battle.player.moves.size() == 4,
		"Switching in the four-move member keeps its slots.")
	for slot in 4:
		_check(int(battle.player.equipped_move(slot).official_move_id) == expected_ids[slot],
			"Switched-in member slot %d still matches saved order." % slot)
	# 再战：重新生成战斗仍使用正式快照配招，不回退物种预设。
	battle.rematch_requested.emit()
	await process_frame
	await process_frame
	var rematch: Node = playtest.current_view
	if rematch == battle:
		await process_frame
		rematch = playtest.current_view
	_check(rematch != null and rematch != battle and rematch.scene_file_path.ends_with("battle.tscn"),
		"Rematch builds a fresh battle from the same formal snapshot.")
	if rematch != null and rematch != battle:
		rematch.finish_entrance()
		var again_one: Variant = rematch.player_party[0]
		var again_combo: Variant = rematch.player_party[1]
		_check(again_one.moves.size() == 1 and again_one.equipped_move(0).name == String(Roster.get_move("water_pulse").name),
			"Rematch keeps the one-move member instead of species preset.")
		var rematch_ok: bool = again_combo.moves.size() == 4
		for slot in 4:
			if int(again_combo.equipped_move(slot).official_move_id) != expected_ids[slot]:
				rematch_ok = false
		_check(rematch_ok, "Rematch keeps the four-move order instead of species preset.")
	# 未购买招式机与未修改存档：重新读取正式档仍保留原配招与修订号。
	var after: Dictionary = service.load_battle()
	_check(bool(after.ok) and after.save.collection[String(save.party.order[0])].moves.equipped == ["water_pulse"]
		and after.save.collection[String(save.party.order[1])].moves.equipped == expected_move_ids
		and int(after.save.revision) == int(save.revision),
		"Battle and rematch never rewrite formal loadout or revision.")
	# 正式路径空槽/回退检查：只有一招的成员没有默认补招。
	_check(one_move_slot_count_ok, "No default fallback move was injected for the one-move member.")
	playtest.queue_free()
	await process_frame
	_remove_tree(ProjectSettings.globalize_path(root_dir))
	if failures == 0:
		print("Formal move loadout test passed: one/four move slots, empty-slot input, switching and rematch keep saved order.")
	quit(0 if failures == 0 else 1)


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
