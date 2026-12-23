extends SceneTree
## 双方携带物静默计时，触发时保留精灵身旁的反馈及技能栏限制。

const Battle = preload("res://scenes/playtest/battle.tscn")
const Roster = preload("res://scripts/playtest/roster.gd")
const HeldItems = preload("res://scripts/playtest/held_items.gd")

var checks := 0
var fails := 0
var failures: Array[String] = []
var b
var p
var t


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		fails += 1
		failures.append(label)
		printerr("FAIL: ", label)
	print("UI_P3_CHECK %s %s" % ["PASS" if ok else "FAIL", label])


func _run() -> void:
	b = Battle.instantiate()
	root.add_child(b)
	b.set_physics_process(false)
	var player_ids: Array[int] = [252, 255, 254]
	var enemy_ids: Array[int] = [255, 255]
	var no_abilities: Array[int] = []
	b.setup_teams(player_ids, enemy_ids, Roster.DEFAULT_NATURE, no_abilities, no_abilities, {}, {})
	b.finish_entrance()
	p = b.player
	t = b.enemy
	b.frame_number = 100
	_test_passive_items()
	_test_skill_bar_states()
	b.free()
	await create_timer(0.2).timeout
	print("三期 HUD 检查：checks=%d fails=%d" % [checks, fails])
	if fails > 0:
		for failure: String in failures:
			print("  - ", failure)
	quit(0 if fails == 0 else 1)


func _test_passive_items() -> void:
	_check(not b.hud.has_method("_draw_item_footer") and not b.hud.has_method("_item_footer_text"),
		"No persistent item strip for either team")
	for id in HeldItems.all_ids():
		p.held_item = HeldItems.canonical_name(id)
		t.held_item = p.held_item
		p.item_clock = 150
		t.item_clock = 150
		b.feedback_texts.clear()
		b.hud.refresh()
		_check(b.feedback_texts.is_empty() and p.item_clock == 150 and t.item_clock == 150,
			"HUD refresh is silent and preserves both item clocks: " + id)
	for who in [p, t]:
		who.held_item = "吃剩的东西"
		who.hp = who.panel[0] - 3
		who.item_clock = 598
		b.feedback_texts.clear()
		b._tick_held_item(who)
		_check(who.item_clock == 599 and who.hp == who.panel[0] - 3 and b.feedback_texts.is_empty(),
			"No early heal or countdown feedback")
		b._tick_held_item(who)
		_check(who.item_clock == 0 and who.hp == who.panel[0] and b.feedback_texts.any(
			func(note): return note.fighter == who and note.text == "吃剩的东西 +3"),
			"At frame 600 the holder reports only actual HP restored")
		b.feedback_texts.clear()
		who.item_clock = 599
		b._tick_held_item(who)
		_check(b.feedback_texts.is_empty(), "Full HP does not announce a heal")
		who.held_item = ""
	t.held_item = "附着针"
	t.item_clock = 400
	b._transfer_sticky_barb(t, p, {"name":"撞击","type":"normal","category":"physical"}, {})
	_check(t.held_item == "" and p.held_item == "附着针" and p.item_clock == 0,
		"Sticky Barb transfer restarts the hidden clock")
	p.held_item = ""


func _test_skill_bar_states() -> void:
	p.held_item = "choicescarf"
	p.moves[0] = {"name": "拍击", "type": "normal", "category": "physical", "power": 40,
		"accuracy": 100, "pp": 35, "kind": "melee"}
	p.moves[1] = {"name": "电光一闪", "type": "normal", "category": "physical", "power": 40,
		"accuracy": 100, "pp": 30, "kind": "melee"}
	for slot in range(p.moves.size()):
		p.pp_left[slot] = 10
		p.pp_max[slot] = 10
		p.cooldowns[slot] = 0
	b._clear_choice_lock(p)
	b._set_choice_lock(p, 0, p.moves[0])
	b.hud.refresh()
	_check(not bool(b.hud.skill_buttons[0].disabled) and bool(b.hud.skill_buttons[1].disabled),
		"Choice lock disables every non-locked skill slot in the HUD")
	_check(int(p.choice_lock_slot) == 0 and String(p.choice_lock_move) == "拍击", "Choice lock retains the locked move")
	# 突击背心：变化技禁用，攻击技可用
	b._clear_choice_lock(p)
	p.held_item = "assaultvest"
	p.moves[1] = {"name": "刺耳声", "type": "normal", "category": "status", "power": 0,
		"accuracy": 85, "pp": 40, "kind": "status", "windup": 0.18, "recovery": 0.22, "stamina": 10.0}
	p.cooldowns[1] = 0
	p.pp_left[1] = 10
	b.hud.refresh()
	_check(not bool(b.hud.skill_buttons[0].disabled) and bool(b.hud.skill_buttons[1].disabled),
		"Assault Vest disables status move slots and leaves damaging slots enabled in the HUD")
	for slot in p.moves.size():
		p.moves[slot] = p.moves[1].duplicate()
	b.hud.refresh()
	_check(b.hud._showing_struggle and not b.hud.skill_buttons[0].disabled and not p.needs_struggle(),
		"Assault Vest with all status moves displays usable Struggle instead of four disabled slots")
	# 消耗品用尽后按钮仍按 PP 正常可用，不含过期禁用
	p.held_item = ""
	b.hud.refresh()
	_check(not bool(b.hud.skill_buttons[1].disabled), "removing Assault Vest re-enables the status slot")
