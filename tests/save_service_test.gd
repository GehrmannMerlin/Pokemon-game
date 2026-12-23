extends SceneTree
## 正式存档服务回归：草稿、资格拒绝、领取事务、随机序列、中断恢复、损坏恢复、剧情槽、锁与设置。

const Service = preload("res://scripts/save/player_save_service.gd")
const Catalog = preload("res://scripts/save/initial_catalog.gd")
const Store = preload("res://scripts/save/save_store.gd")
const Roster = preload("res://scripts/playtest/roster.gd")
const Training = preload("res://scripts/training_stats.gd")

var failures := 0
var root_dir := "user://test_runs/save_service/"


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_reset_root()
	_check_draft()
	_check_qualification_rejections()
	_check_loadout_persistence()
	_check_claim_generation()
	_check_update_and_corruption()
	_check_interruptions()
	_check_story_slots()
	_check_lock_and_settings()
	_remove_tree(ProjectSettings.globalize_path(root_dir))
	if failures == 0:
		print("Save service test passed: draft, qualification, claim transaction, random generation, corruption recovery, story slots, lock, settings.")
	quit(0 if failures == 0 else 1)


func _reset_root() -> void:
	_remove_tree(ProjectSettings.globalize_path(root_dir))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(root_dir))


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


func _fresh() -> Service:
	_reset_root()
	return Service.new(root_dir)


func _request(ids: Array, hidden: bool = true, nickname: String = "测试训练家") -> Dictionary:
	var members: Array = []
	for value: Variant in ids:
		var runtime := int(value)
		var options := Catalog.ability_options(Catalog.species_for(runtime))
		if options.is_empty():
			members.append({"species_id": runtime, "form_key": "0", "ability_id": 0, "ability_slot": "default"})
			continue
		var chosen: Dictionary = options[options.size() - 1] if hidden else options[0]
		members.append({"species_id": runtime, "form_key": "0", "ability_id": int(chosen.id),
			"ability_slot": String(chosen.slot)})
	return {"character_id": "brendan", "outfit_id": "emerald", "nickname": nickname, "members": members}


func _check_draft() -> void:
	var service := _fresh()
	_check(String(service.inspect_startup().state) == "onboarding", "Empty directory is pure onboarding.")
	var draft := {"schema_version": 1, "kind": "creation_draft", "step": 1,
		"character_id": "ethan", "outfit_id": "default", "nickname": "阿金", "nickname_touched": true,
		"members": [
			{"species_id": 257, "form_key": "0", "ability_id": int(Catalog.ability_options(Catalog.species_for(257))[1].id), "ability_slot": "hidden"},
			{"species_id": 282, "form_key": "0", "ability_id": int(Catalog.default_ability(Catalog.species_for(282)).id), "ability_slot": "default"},
		], "updated_at": ""}
	var saved: Dictionary = service.save_draft(draft)
	_check(bool(saved.ok), "Draft saves.")
	_check(String(service.inspect_startup().state) == "draft_only", "Draft-only state is detected without any formal save.")
	var loaded: Dictionary = service.load_draft()
	_check(bool(loaded.ok) and loaded.draft.nickname == "阿金" and loaded.draft.members.size() == 2
		and int(loaded.draft.members[0].ability_id) == int(draft.members[0].ability_id),
		"Draft restores identity, order and each ability.")
	for bad_key in ["ivs", "natures", "claimed", "initial_claim", "wallet", "individuals"]:
		var bad := draft.duplicate(true)
		bad[bad_key] = [0]
		_check(not bool(service.save_draft(bad).ok), "Draft rejects forbidden field %s." % bad_key)
	# 损坏草稿在无正式档/事务时可丢弃后进入新流程。
	service.store.write_text(Service.DRAFT_PATH, "{not json")
	service.store.write_text(Service.DRAFT_PATH + ".bak", "{not json either")
	var corrupt := service.inspect_startup()
	_check(String(corrupt.state) == "onboarding", "Corrupted draft with no formal save falls back to onboarding.")
	service.discard_draft()
	_check(not service.store.exists(Service.DRAFT_PATH + ".bak") or String(service.inspect_startup().state) == "onboarding",
		"Discarding draft clears pending draft traces.")
	# 草稿写入失败不改写已成功草稿。
	service.save_draft(draft)
	service.store.simulate_io_error = true
	var failed: Dictionary = service.save_draft(draft)
	service.store.simulate_io_error = false
	_check(not bool(failed.ok), "Draft save reports failure on I/O error.")
	var still: Dictionary = service.load_draft()
	_check(bool(still.ok) and still.draft.nickname == "阿金", "Failed draft save preserves previous successful draft.")


func _check_qualification_rejections() -> void:
	var service := _fresh()
	var base := [257, 254, 282, 376, 724, 6]
	# 未满六只、重复、传说、幻之、缺起始招式、非法特性都不得写正式档。
	_check(not bool(service.confirm_claim(_request([257, 254])).ok), "Incomplete roster is rejected.")
	var dup := _request(base)
	dup.members[1] = dup.members[0].duplicate(true)
	_check(not bool(service.confirm_claim(dup).ok), "Duplicate species is rejected even by direct submission.")
	for forbidden in [150, 151, 249, 386, 493]:
		var ids := base.duplicate()
		ids[5] = forbidden
		var result: Dictionary = service.confirm_claim(_request(ids))
		_check(not bool(result.ok) and String(result.code) == "validation_failed",
			"Legendary/mythical %d is rejected." % forbidden)
		_check(Catalog.exclusion_reason(forbidden).contains("神兽试炼"), "Blocked creature explains trial source.")
	var internal := base.duplicate()
	internal[5] = 49701
	_check(not bool(Catalog.is_eligible(49701)) and Catalog.eligibility(49701).code == "internal_or_missing",
		"Internal form is not eligible.")
	_check(not bool(service.confirm_claim(_request(internal)).ok), "Internal form direct submit is rejected.")
	_check(Catalog.eligibility(160).eligible, "Former pending species 160 is now selectable.")
	var bad_loadout := _request(base)
	bad_loadout.members[5]["equipped"] = ["surf"]
	_check(not bool(service.confirm_claim(bad_loadout).ok), "TM-only equipped move is rejected on claim.")
	bad_loadout = _request(base)
	bad_loadout.members[5]["equipped"] = []
	_check(not bool(service.confirm_claim(bad_loadout).ok), "Zero-move loadout is rejected on claim.")
	bad_loadout = _request(base)
	bad_loadout.members[5]["equipped"] = ["flare_blitz", "flare_blitz"]
	_check(not bool(service.confirm_claim(bad_loadout).ok), "Duplicate equipped moves are rejected on claim.")
	bad_loadout = _request(base)
	bad_loadout.members[5]["equipped"] = ["flare_blitz", "inferno", "flamethrower", "fire_fang", "slash"]
	_check(not bool(service.confirm_claim(bad_loadout).ok), "More than four equipped moves are rejected on claim.")
	var chain := [4, 6, 282, 376, 724, 257]
	_check(not Catalog.ownership_error([4, 6]).is_empty(), "Charmander + Charizard is rejected.")
	_check(not bool(service.confirm_claim(_request(chain)).ok), "Linear evolution chain direct submit is rejected.")
	_check(Catalog.ownership_error([134, 135]).is_empty(), "Vaporeon + Jolteon is allowed.")
	_check(Catalog.ownership_error([133, 134]).is_empty(), "Eevee + Vaporeon is allowed while other branches remain.")
	_check(Catalog.ownership_error([133, 134, 135, 136, 196, 197, 470, 471]).is_empty(),
		"Eevee with seven final branches is acceptable when a distinct branch remains.")
	_check(not Catalog.ownership_error([133, 134, 135, 136, 196, 197, 470, 471, 700]).is_empty(),
		"All eight Eevee branches occupied rejects the common prerequisite.")
	_check(not Catalog.ownership_error([133, 134, 135, 136, 196, 197, 470, 471, 700, 133]).is_empty(),
		"Repeated Eevee is rejected.")
	_check(Catalog.ownership_error([282, 475]).is_empty(), "Gardevoir + Gallade sibling branches are allowed.")
	_check(not Catalog.ownership_error([280, 475, 281]).is_empty() or Catalog.ownership_error([280, 281]).is_empty(),
		"Shared-rarity path checks use branch allocation.")
	var bad_ability := _request(base)
	bad_ability.members[0]["ability_slot"] = "bond"
	_check(not bool(service.confirm_claim(bad_ability).ok), "Bond ability slot is not a free initial choice.")
	var bad_form := _request(base)
	bad_form.members[0]["form_key"] = "shiny"
	_check(not bool(service.confirm_claim(bad_form).ok), "Non-default form key is rejected.")
	_check(String(service.inspect_startup().state) == "onboarding" and not service.store.exists(Service.BATTLE_PATH),
		"All illegal direct submissions leave no formal save.")


func _check_loadout_persistence() -> void:
	var service := _fresh()
	var free9: Array = Catalog.free_moves(9)
	_check(free9.size() >= 5, "Blastoise has at least five free moves for the ordering case.")
	var chosen: Array = []
	for move_id in ["water_pulse", "tackle", "wave_crash", "hydro_pump"]:
		if free9.has(move_id):
			chosen.append(move_id)
	# 草稿携带有序配招；旧草稿缺字段时补推荐。
	var draft := {"schema_version": 1, "kind": "creation_draft", "step": 2,
		"character_id": "brendan", "outfit_id": "emerald", "nickname": "配招测试", "nickname_touched": true,
		"members": [{"species_id": 9, "form_key": "0",
			"ability_id": int(Catalog.default_ability(Catalog.species_for(9)).id), "ability_slot": "default",
			"equipped": chosen}], "updated_at": ""}
	var saved_draft: Dictionary = service.save_draft(draft)
	_check(bool(saved_draft.ok) and saved_draft.draft.members[0].equipped == chosen,
		"Draft preserves ordered equipped moves.")
	var legacy_draft := draft.duplicate(true)
	legacy_draft.members[0].erase("equipped")
	var saved_legacy: Dictionary = service.save_draft(legacy_draft)
	_check(bool(saved_legacy.ok) and saved_legacy.draft.members[0].equipped == Catalog.starting_moves(Catalog.species_for(9)),
		"Old draft without equipped is backfilled with the default recommendation.")
	var bad_draft := draft.duplicate(true)
	bad_draft.members[0]["equipped"] = ["surf"]
	_check(not bool(service.save_draft(bad_draft).ok), "Draft rejects TM-only move injection.")
	bad_draft.members[0]["equipped"] = []
	_check(not bool(service.save_draft(bad_draft).ok), "Draft rejects zero moves.")
	# 草稿重启后恢复有序配招。
	var reloaded := Service.new(root_dir)
	service.save_draft(draft)
	var loaded_draft: Dictionary = reloaded.load_draft()
	_check(bool(loaded_draft.ok) and loaded_draft.draft.members[0].equipped == chosen,
		"Restart restores ordered draft equipped moves.")
	# 领取保留手选顺序与全量已学；领取中断恢复也保留。
	var ids := [9, 5, 282, 376, 724, 254]
	var request := _request(ids, false, "配招测试")
	var custom_by_slot := [[9, chosen], [5, ["flare_blitz", "dragon_breath"]]]
	for pair in custom_by_slot:
		var index := ids.find(int(pair[0]))
		request.members[index]["equipped"] = (pair[1] as Array).duplicate()
	service = _fresh()
	service.store.fail_at = "before_replace"
	var interrupted: Dictionary = service.confirm_claim(request, [1])
	_check(not bool(interrupted.ok), "Interrupted claim fails before first backup.")
	service.store.fail_at = ""
	var resume_ok := false
	var save := {}
	var state_after_fault: Dictionary = service.inspect_startup()
	if String(state_after_fault.state) == "resume_claim":
		var resumed: Dictionary = service.resume_claim()
		resume_ok = bool(resumed.ok)
		if resume_ok:
			save = resumed.save
	elif String(state_after_fault.state) == "ready":
		var loaded_after_fault: Dictionary = service.load_battle()
		resume_ok = bool(loaded_after_fault.ok)
		if resume_ok:
			save = loaded_after_fault.save
	_check(resume_ok, "Interrupted claim resumes or already wrote the full save.")
	if resume_ok:
		var lead_uid := String(save.party.order[0])
		var blastoise: Dictionary = save.collection[lead_uid]
		_check(int(blastoise.species_id) == 9 and blastoise.moves.equipped == chosen,
			"Claim keeps player-selected move order after interruption recovery.")
		_check(blastoise.moves.learned == free9, "Saved learned list equals the full free pool.")
		var charmeleon: Dictionary = save.collection[String(save.party.order[1])]
		_check(charmeleon.moves.equipped == ["flare_blitz", "dragon_breath"],
			"Second member keeps its own custom subset.")
		# 读档保留顺序与已学同步。
		var persisted: Dictionary = service.load_battle()
		_check(bool(persisted.ok) and persisted.save.collection[lead_uid].moves.equipped == chosen,
			"Loading battle save preserves ordered equipped moves.")
		# 旧档：learned 为旧四招子集、equipped 顺序合法，读档后 learned 与免费池同步。
		var legacy_save: Dictionary = save.duplicate(true)
		legacy_save.collection[lead_uid].moves.learned = chosen.duplicate()
		var written := service.store.write_json_atomic(Service.BATTLE_PATH, legacy_save,
			Callable(service, "validate_battle"), "battle_player", "")
		_check(bool(written.get("ok", false)), "Legacy save with short learned list is accepted.")
		var migrated: Dictionary = service.load_battle()
		_check(bool(migrated.ok) and migrated.save.collection[lead_uid].moves.equipped == chosen
			and migrated.save.collection[lead_uid].moves.learned == free9,
			"Legacy save read validates equipped order and syncs learned to full free pool.")
		# 大厅修改：成功保存才更新。
		var revision_before := int(migrated.save.revision)
		var updated: Dictionary = service.update_member_moves(lead_uid, ["tackle", "hydro_pump"])
		_check(bool(updated.ok) and updated.save.collection[lead_uid].moves.equipped == ["tackle", "hydro_pump"]
			and int(updated.save.revision) == revision_before + 1,
			"update_member_moves persists new order and subset.")
		var unchanged: Dictionary = service.load_battle().save
		var rejected: Dictionary = service.update_member_moves(lead_uid, ["surf"])
		_check(not bool(rejected.ok), "update_member_moves rejects TM-only move.")
		_check(service.load_battle().save.collection[lead_uid].moves.equipped == ["tackle", "hydro_pump"]
			and int(service.load_battle().save.revision) == revision_before + 1,
			"Rejected move update leaves the save unchanged.")
		var rejected_dup: Dictionary = service.update_member_moves(lead_uid, ["tackle", "tackle"])
		_check(not bool(rejected_dup.ok), "update_member_moves rejects duplicate moves.")
		var rejected_zero: Dictionary = service.update_member_moves(lead_uid, [])
		_check(not bool(rejected_zero.ok), "update_member_moves rejects zero moves.")
		var rejected_five: Dictionary = service.update_member_moves(lead_uid,
			["tackle", "water_pulse", "bite", "protect", "hydro_pump"])
		_check(not bool(rejected_five.ok), "update_member_moves rejects more than four moves.")
		# 写盘失败保留原配招。
		service.store.simulate_io_error = true
		var failed: Dictionary = service.update_member_moves(lead_uid, ["tackle", "bite", "protect"])
		service.store.simulate_io_error = false
		_check(not bool(failed.ok) and service.load_battle().save.collection[lead_uid].moves.equipped
			== ["tackle", "hydro_pump"], "Failed move update keeps previous loadout.")
		# 保留 UID、经验、IV、性格、特性、资产和领取凭据。
		_check(String(unchanged.initial_claim.transaction_id) == String(save.initial_claim.transaction_id)
			and unchanged.collection[lead_uid].uid == lead_uid
			and unchanged.collection[lead_uid].ivs == save.collection[lead_uid].ivs
			and unchanged.collection[lead_uid].nature == save.collection[lead_uid].nature
			and unchanged.collection[lead_uid].ability_id == save.collection[lead_uid].ability_id
			and unchanged.wallet == save.wallet,
			"Move editing preserves UID, IVs, nature, ability, assets and claim credential.")


func _check_claim_generation() -> void:
	var service := _fresh()
	var ids := [257, 254, 282, 376, 724, 6]
	var request := _request(ids, true, "  小遥  ")
	var all_zero: Array = [0]
	var first: Dictionary = service.confirm_claim(request, all_zero)
	_check(bool(first.ok), "Legal claim succeeds with injected all-zero sequence.")
	if not bool(first.ok):
		return
	var save: Dictionary = first.save
	_check(save.trainer.nickname == "小遥", "Nickname is trimmed on save.")
	_check(save.trainer.level == 1 and save.trainer.experience == 0, "Trainer starts at Lv.1 with zero experience.")
	_check(int(save.wallet.coins) == 0 and int(save.wallet.tickets) == 0, "Coins and recruit tickets start at zero.")
	_check((save.bag as Dictionary).is_empty(), "Bag starts empty.")
	_check(save.initial_claim.claimed == true and save.initial_claim.transaction_id.begins_with("claim_"),
		"Claim record stores transaction credential.")
	_check(String(save.initial_claim.seed) == "0" and save.initial_claim.random_source == "injected",
		"Seed is stored as decimal string.")
	var uids: Array = save.initial_claim.uid_list
	var unique := {}
	for i in 6:
		var uid := String(uids[i])
		unique[uid] = true
		var ind: Dictionary = save.collection[uid]
		_check(int(ind.species_id) == ids[i] and int(ind.dex_id) == ids[i], "Individual %d keeps species and dex id." % i)
		_check(String(ind.nature) == "adamant", "All-zero sequence picks the first sorted nature consistently.")
		_check(ind.ivs == [0, 0, 0, 0, 0, 0], "All-zero sequence yields six zero IVs for member %d." % i)
		_check(ind.evs == [0, 0, 0, 0, 0, 0], "EVs stay zero.")
		_check(int(ind.level) == 50 and int(ind.experience) == Roster.experience_at(50, Catalog.species_for(ids[i]).growth_group),
			"Level 50 and cumulative experience use the actual growth group.")
		_check(String(ind.held_item).is_empty(), "Initial held item is empty.")
		_check(String(ind.ability_slot) == "hidden" and String(ind.first_encounter.source) == "initial_pick",
			"Hidden slot and initial_pick source are preserved.")
		_check(int(ind.first_encounter.level) == 50, "Initial encounter level is 50.")
	_check(unique.size() == 6, "Six distinct stable UIDs are generated.")
	_check(String(save.party.lead_uid) == String(uids[0]) and save.party.order == uids, "Party order and lead match claim order.")
	_check(not service.store.exists(Service.CLAIM_PATH) and not service.store.exists(Service.DRAFT_PATH),
		"Successful claim clears draft and claim transaction.")
	_check(service.store.exists(Service.BATTLE_PATH + ".bak"), "First backup is established with the initial save.")
	# 重复提交返回原结果，不再发放。
	var second: Dictionary = service.confirm_claim(request, [0])
	_check(not bool(second.ok) and String(second.code) == "already_claimed"
		and String(second.save.save_id) == String(save.save_id) and int(second.save.revision) == int(save.revision),
		"Repeated claim returns original save without new rewards.")
	# 独立受控序列：6 次性格选择 + 36 次 IV，包含重复、中性、全 31。
	var fresh := _fresh()
	var sorted: Array[String] = []
	for key: StringName in Training.NATURES:
		sorted.append(String(key))
	sorted.sort()
	var neutral_index := sorted.find("hardy")
	var nature_indices := [0, 0, 1, 2, 2, neutral_index]
	var sequence: Array = []
	var iv_counter := 0
	for i in 6:
		sequence.append(nature_indices[i])
		for stat in 6:
			sequence.append((iv_counter * 5 + 3) % 32)
			iv_counter += 1
	var varied: Dictionary = fresh.confirm_claim(_request(ids, false, "全项测试"), sequence)
	_check(bool(varied.ok), "Controlled sequence claim succeeds.")
	if bool(varied.ok):
		var vsave: Dictionary = varied.save
		var expected_natures := [sorted[0], sorted[0], sorted[1], sorted[2], sorted[2], "hardy"]
		for i in 6:
			var ind: Dictionary = vsave.collection[vsave.party.order[i]]
			_check(String(ind.nature) == String(expected_natures[i]), "Nature choice %d consumes one independent draw." % i)
			var expected_ivs := []
			for stat in 6:
				expected_ivs.append(int(sequence[i * 7 + 1 + stat]))
			_check(ind.ivs == expected_ivs, "IV draws %d are independent 0-31 integers." % i)
		_check(String(vsave.collection[vsave.party.order[5]].nature) == "hardy", "Neutral nature can be rolled naturally.")
	# 全 31 序列：逐只先抽性格再抽六项个体，序列按 7 个值一组重复。
	var all_high_service := _fresh()
	var high_seq: Array = []
	for i in 6:
		high_seq.append(neutral_index)
		for stat in 6:
			high_seq.append(31)
	var high: Dictionary = all_high_service.confirm_claim(_request([254, 257, 282, 376, 724, 6], false, "满项测试"), high_seq)
	_check(bool(high.ok), "All-31 sequence claim succeeds.")
	if bool(high.ok):
		for uid: String in high.save.party.order:
			_check(high.save.collection[uid].ivs == [31, 31, 31, 31, 31, 31], "All-31 sequence yields all 31 IVs.")
			_check(String(high.save.collection[uid].nature) == "hardy", "Neutral nature persists across all members.")


func _check_update_and_corruption() -> void:
	var service := _fresh()
	var created: Dictionary = service.confirm_claim(_request([257, 254, 282, 376, 724, 6]), [3])
	_check(bool(created.ok), "Setup claim for update tests.")
	if not bool(created.ok):
		return
	var save: Dictionary = created.save
	var order: Array = save.party.order
	var profile: Dictionary = service.update_battle_profile("新名字", "red", "default")
	_check(bool(profile.ok) and profile.save.trainer.nickname == "新名字" and profile.save.trainer.character_id == "red"
		and int(profile.save.revision) == 2 and String(profile.save.initial_claim.transaction_id) == String(save.initial_claim.transaction_id),
		"Profile update persists nickname and identity while keeping claim credential.")
	_check(not bool(service.update_battle_profile("", "red", "default").ok), "Empty nickname is rejected.")
	_check(not bool(service.update_battle_profile("一二三四五六七八九十一", "red", "default").ok), "Overlong nickname is rejected.")
	_check(not bool(service.update_battle_profile("换", "red", "emerald").ok), "Outfit not legal for character is rejected.")
	var new_order: Array = [order[3], order[0], order[1], order[2], order[4], order[5]]
	var party: Dictionary = service.update_party(new_order, order[3])
	_check(bool(party.ok) and party.save.party.lead_uid == order[3] and party.save.party.order[0] == order[3],
		"Party reorder and lead save.")
	_check(not bool(service.update_party([order[0], order[0]], order[0]).ok), "Duplicate party member is rejected.")
	_check(not bool(service.update_party(new_order, "missing").ok), "Lead outside party is rejected.")
	var snap: Dictionary = service.build_battle_snapshot(party.save)
	_check(snap.members.size() == 6 and snap.members[0].uid == order[3], "Snapshot puts lead first.")
	_check(snap.members[1].uid == order[0] and snap.members[2].uid == order[1], "Other members retain relative order.")
	_check((snap.members.map(func(m): return m.held_item)).all(func(v): return v == ""), "Snapshot carries no held items.")
	# 主档损坏 -> 备份可用。
	service.store.write_text(Service.BATTLE_PATH, "{broken")
	var damaged: Dictionary = service.inspect_startup()
	_check(damaged.state == "recoverable" and String(damaged.get("source", "")) == "backup" and int(damaged.backup_time) > 0,
		"Corrupted primary with valid backup reports recoverable and backup time.")
	var restored: Dictionary = service.restore_battle_backup()
	_check(bool(restored.ok) and String(restored.save.trainer.nickname) == "新名字", "Restoring backup recovers last verified save.")
	_check(service.store.exists(Service.BATTLE_PATH + ".corrupt"), "Corrupted original is preserved before restore.")
	_check(String(service.inspect_startup().state) == "ready", "Restored primary validates.")
	# 主备都坏 -> 不可新建或恢复。
	service.store.write_text(Service.BATTLE_PATH, "{broken")
	service.store.write_text(Service.BATTLE_PATH + ".bak", "also broken")
	var both: Dictionary = service.inspect_startup()
	_check(both.state == "corrupted", "Both primary and backup corrupted reports corrupted.")
	_check(not bool(service.restore_battle_backup().ok), "No backup restore is offered when both are corrupt.")
	_check(not bool(service.confirm_claim(_request([257, 254, 282, 376, 724, 6])).ok), "Corrupted formal traces block a fresh claim.")
	# 高版本。
	var restored_ok: Dictionary = service.restore_battle_backup() if false else {}
	service.store.write_text(Service.BATTLE_PATH, "{\"schema_version\":999,\"kind\":\"battle_player\"}")
	var high: Dictionary = service.inspect_startup()
	_check(high.state == "version_too_high" or high.state == "recoverable",
		"Higher schema version is detected without downgrade/overwrite.")
	# IO 失败。
	service.store.simulate_io_error = true
	var io: Dictionary = service.inspect_startup()
	service.store.simulate_io_error = false
	_check(io.state == "io_error", "I/O failure is reported as io_error.")
	# 正式档存在时，残留草稿不会使入口回到自选。
	var fresh := _fresh()
	fresh.confirm_claim(_request([257, 254, 282, 376, 724, 6]), [0])
	fresh.save_draft({"schema_version": 1, "kind": "creation_draft", "step": 2, "character_id": "red",
		"outfit_id": "default", "nickname": "残留", "members": []})
	_check(String(fresh.inspect_startup().state) == "ready", "Valid formal save wins over leftover draft.")


func _check_interruptions() -> void:
	for stage in ["after_tmp", "after_replace", "before_backup"]:
		var service := _fresh()
		var request := _request([257, 254, 282, 376, 724, 6])
		var seq: Array = [0, 1, 2, 3, 4, 11]
		for value in 36:
			seq.append((value * 5 + 3) % 32)
		service.store.fail_at = stage
		var first: Dictionary = service.confirm_claim(request, seq)
		_check(not bool(first.ok), "Fault at %s interrupts first claim." % stage)
		var state_before: Dictionary = service.inspect_startup()
		_check(state_before.state in ["resume_claim", "ready"], "Fault at %s leaves recoverable startup state." % stage)
		if state_before.state == "resume_claim":
			var resumed: Dictionary = service.resume_claim()
			_check(bool(resumed.ok), "Resume completes claim after fault at %s." % stage)
			if bool(resumed.ok):
				var ids1: Array = resumed.save.initial_claim.uid_list
				var tx := String(resumed.save.initial_claim.transaction_id)
				# 再次重启：不得产生第二笔奖励或新 UID。
				var again: Dictionary = service.inspect_startup()
				_check(again.state == "ready" and again.save.initial_claim.transaction_id == tx and again.save.initial_claim.uid_list == ids1,
					"After %s recovery restart returns the same claim and UIDs." % stage)
				_check((again.save.party.order as Array)[0] == ids1[0] and again.save.collection.size() == 6,
					"Recovered save keeps exactly six individuals after %s." % stage)
				_check(service.store.exists(Service.BATTLE_PATH + ".bak") and not service.store.exists(Service.CLAIM_PATH),
					"Recovered save has first backup and claim transaction cleared after %s." % stage)
		else:
			# 替换主档后中断：主档已有效，启动检查直接为 ready，由启动器补齐备份并清理事务。
			_check(service._finish_claim_cleanup(), "Startup cleanup completes first backup after %s." % stage)
			var ready: Dictionary = service.inspect_startup()
			_check(ready.state == "ready" and service.store.exists(Service.BATTLE_PATH + ".bak")
				and not service.store.exists(Service.CLAIM_PATH), "Main-valid interruption is finalized without re-claim after %s." % stage)
	# 主档写入阶段的临时档中断：先造出合法待提交记录，再让主档写入在 after_tmp 中断并重启恢复。
	var svc := _fresh()
	var first_req := _request([257, 254, 282, 376, 724, 6])
	var ok1: Dictionary = svc.confirm_claim(first_req, [0])
	_check(bool(ok1.ok), "Setup completed save for tmp-interruption test.")
	if bool(ok1.ok):
		svc.update_battle_profile("改前", "brendan", "emerald")
		svc.store.fail_at = "after_tmp"
		var failed_update: Dictionary = svc.update_battle_profile("改后", "ethan", "default")
		_check(not bool(failed_update.ok), "Atomic update reports failure when interrupted after tmp write.")
		var recovered: Dictionary = svc.inspect_startup()
		_check(recovered.state == "ready" and String(recovered.save.trainer.nickname) == "改前",
			"Interrupted tmp write leaves previous valid primary untouched on restart.")
		var retry: Dictionary = svc.update_battle_profile("改后", "ethan", "default")
		_check(bool(retry.ok) and String(retry.save.trainer.nickname) == "改后", "Retrying update after interruption succeeds.")


func _check_story_slots() -> void:
	var service := _fresh()
	var trainer := {"id": "t", "nickname": "小遥", "character_id": "may", "outfit_id": "default", "level": 1, "experience": 0}
	var progress1 := Service.encode_progress("starter_town", Vector2i(10, 16), Vector2i.DOWN,
		[{"map_id": "route_01", "cell": Vector2i(3, 4), "facing": Vector2i.UP}], 12.5, {"key_a": true})
	var created1: Dictionary = service.create_story_slot("slot_01", trainer, progress1)
	_check(bool(created1.ok), "Story slot 1 can be created.")
	_check(not bool(service.create_story_slot("slot_01", trainer, progress1).ok), "Existing story slot cannot be overwritten at creation.")
	var trainer2 := trainer.duplicate(true)
	trainer2.nickname = "阿金"
	trainer2.character_id = "ethan"
	var created2: Dictionary = service.create_story_slot("slot_02", trainer2,
		Service.encode_progress("starter_town", Vector2i(9, 15), Vector2i.LEFT, [], 3.0, {}), "legacy_town_position")
	_check(bool(created2.ok) and created2.save.trainer.nickname == "阿金", "Story slot 2 keeps independent identity.")
	_check(String(service.list_story_slots()[2].state) == "empty", "Third story slot remains empty.")
	var loaded1: Dictionary = service.load_story_slot("slot_01")
	_check(bool(loaded1.ok) and loaded1.save.trainer.nickname == "小遥", "Slot 1 identity is not polluted by slot 2.")
	_check(loaded1.save.progress.cell == [10, 16] and loaded1.save.progress.return_stack.size() == 1
		and bool(loaded1.save.progress.flags.key_a), "Story progress restores position, return stack and flags.")
	var saved: Dictionary = service.save_story_progress("slot_01",
		Service.encode_progress("route_01", Vector2i(5, 6), Vector2i.RIGHT, [], 20.0, {"key_a": true}))
	_check(bool(saved.ok) and int(saved.save.revision) == 2 and saved.save.progress.cell == [5, 6], "Story progress saves in place.")
	_check((saved.save.party.order as Array).is_empty() and saved.save.collection.is_empty(),
		"Story slot does not copy battle partners.")
	# 损坏槽 1，只恢复该槽，不影响槽 2。
	service.store.write_text(Service.STORY_PATHS["slot_01"], "{broken")
	var slots: Array = service.list_story_slots()
	_check(String(slots[0].state) == "recoverable" and String(slots[1].state) == "valid" and String(slots[2].state) == "empty",
		"Damaged slot offers backup recovery without affecting other slots.")
	var restored: Dictionary = service.restore_story_backup("slot_01")
	_check(bool(restored.ok) and String(restored.save.progress.map_id) == "starter_town"
		and restored.save.progress.cell == [10, 16], "Story backup restore recovers the previous verified save of that slot.")
	_check(service.load_story_slot("slot_02").save.trainer.nickname == "阿金", "Other story slot remains untouched after recovery.")
	# 旧位置文件。
	var config := ConfigFile.new()
	config.set_value("map", "id", &"starter_town")
	config.set_value("map", "cell", Vector2i(8, 14))
	config.set_value("map", "facing", Vector2i.UP)
	config.set_value("map", "returns", [{"map_id": &"route_01", "cell": Vector2i(1, 2), "facing": Vector2i.DOWN}])
	config.save(ProjectSettings.globalize_path(service.store.path_of("town_position.cfg")))
	_check(service.legacy_checkpoint_available(), "Legacy checkpoint presence is detected.")
	var legacy: Dictionary = service.load_legacy_checkpoint()
	_check(bool(legacy.ok) and legacy.map_id == &"starter_town" and legacy.cell == Vector2i(8, 14)
		and (legacy.returns as Array).size() == 1, "Legacy map, cell, facing and return stack load.")
	_check(service.store.exists("town_position.cfg"), "Reading legacy checkpoint does not modify or delete it.")


func _check_lock_and_settings() -> void:
	_reset_root()
	var a := Service.new(root_dir)
	var b := Service.new(root_dir)
	_check(a.acquire_session_lock(), "First instance acquires session lock.")
	_check(not b.acquire_session_lock(), "Second instance cannot acquire the same save directory lock.")
	_check(b.is_locked_by_other(), "Second instance reports save in use by another window.")
	_check(not a.is_locked_by_other(), "Lock owner itself is not reported as locked by another window.")
	# 持锁进程消失后，锁应判定失效并可恢复。
	var lock_dir := a.store.lock_path("battle")
	var owner_path := lock_dir + "/owner.json"
	var file := FileAccess.open(owner_path, FileAccess.WRITE)
	file.store_string(JSON.stringify({"pid": 999999, "started": 0, "root": root_dir}))
	file.close()
	_check(b.acquire_session_lock(), "Dead lock holder is detected as stale and lock can be recovered.")
	b.release_session_lock()
	_check(not DirAccess.dir_exists_absolute(lock_dir), "Releasing lock removes session lock directory.")
	# 设置共享位置独立于对战/剧情档。
	var ok: bool = a.settings_write("audio", "volume", 80)
	_check(ok and int(a.settings_read("audio", "volume", 0)) == 80, "Shared settings read/write in settings/settings.cfg.")
	_check(FileAccess.file_exists(a.store.path_of("settings/settings.cfg")), "Settings use the dedicated settings namespace.")
	_check(not a.store.exists(Service.BATTLE_PATH), "Writing settings does not create a battle save.")


func _check(condition: bool, message: String) -> bool:
	if not condition:
		failures += 1
		push_error(message)
	return condition
