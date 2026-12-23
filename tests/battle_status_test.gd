extends SceneTree
const S = preload("res://scripts/playtest/battle_status.gd")
const Battle = preload("res://scenes/playtest/battle.tscn")
var errors := []

func _initialize() -> void:
	run.call_deferred()

func check(value,label):
	if not value: errors.append(label)

func run():
	var b = Battle.instantiate()
	root.add_child(b)
	b.set_physics_process(false)
	var us: Array[int] = [153,252]
	var them: Array[int] = [152,255]
	b.setup_teams(us,them)
	b.finish_entrance()
	b.condition_rng.seed = 57
	var f = b.player
	var t = b.enemy
	f.ability_id = 0
	t.ability_id = 0
	check(S.apply(b,f,"睡眠",t,120),"sleep")
	check(S.apply(b,t,"睡眠",f,120),"sleep foe")
	var pos = f.position
	b.advance(Vector2.RIGHT,true,[0],Vector2.ZERO,[],false,true)
	check(f.position == pos and f.action_slot < 0 and f.dodge_clock < 0 and f.jump_clock < 0,"sleep control")
	check(f.frame.atlas.resource_path.ends_with("combat-sleep.png"),"sleep atlas")
	check(t.frame.atlas == t.hit_break_atlas,"fallback")
	check(b.status_lines[0].front().text.contains("睡着") and b.status_lines[1].front().text.contains("睡着"),"commentary")
	await process_frame
	await process_frame
	for i in 119: b._tick_conditions()
	check(f.major == "" and f.control_guard == 300 and not S.apply(b,f,"冰冻",t),"wake guard")
	for i in 300: b._tick_conditions()
	S.apply(b,f,"冰冻",t)
	for key in ["灼伤","麻痹"]:
		S.apply(b,t,key,f)
		t.fail_left = 12 if key == "麻痹" else 0
		b.hud.refresh()
		await process_frame
		await process_frame
		S.clear(b,t,key)
	t.fail_left = 0
	check(f.major == "冰冻","freeze")
	for i in 59: b._tick_conditions()
	check(f.major == "冰冻","min freeze")
	S.queue_hit(b,t,f,{"name":"火花","category":"special","type":"fire"},{})
	b._apply_frame_effects()
	check(f.major == "","thaw")
	var base = f.panel[5]
	S.apply(b,f,"麻痹",t)
	check(f.panel[5] == floori(base/2.0),"speed")
	check(not S.apply(b,f,"中毒",t) and S.apply(b,f,"混乱",t),"coexist")
	for i in 100:
		if S.fail_cast(b,f,f.moves[0]): break
	check(f.fail_left > 0,"cast interruption")
	f.fail_left = 0
	S.clear(b,f,"麻痹")
	S.clear(b,f,"混乱")
	check(f.panel[5] == base,"speed restore")
	f.hp = f.panel[0]
	S.apply(b,f,"剧毒",t)
	for i in 599: b._tick_conditions()
	check(f.hp == f.panel[0],"pulse timing")
	b._tick_conditions()
	check(f.toxic == 2 and f.hp == f.panel[0]-floori(f.panel[0]/16.0),"toxic")
	b._switch_party_member(0,1,pos)
	for i in 15: b._tick_conditions()
	check(f.major == "剧毒" and f.toxic == 1 and f.pulses["剧毒"] == 600,"bench")
	b._switch_party_member(0,0,pos)
	S.clear(b,f,"剧毒")
	f.ability_id = 98
	S.apply(b,f,"中毒",t)
	var hp = f.hp
	for i in 600: b._tick_conditions()
	check(hp == f.hp,"magic guard")
	f.ability_id = 0
	for i in 600: b._tick_conditions()
	check(hp - f.hp == floori(f.panel[0]/8.0),"poison")
	S.clear(b,f,"中毒")
	f.battle_gender = "♀"
	t.battle_gender = "♂"
	check(S.apply(b,f,"着迷",t),"attract")
	S.withdraw(b,t,f)
	check(not f.effects.has("着迷"),"attract source switch")
	var hits: Array[Dictionary] = []
	b._release_status(t,f,{"name":"哈欠","category":"status","kind":"status","type":"normal","accuracy":0},hits)
	b._apply_hit(hits.front(),false,t.hp)
	b._apply_frame_effects()
	check(f.effects.has("瞌睡"),"yawn hit")
	for i in 600: b._tick_conditions()
	check(f.major == "睡眠","delayed sleep")
	S.clear(b,f,"睡眠")
	f.last_move = f.moves[0].name
	for key in ["定身法","再来一次","挑衅","地狱突刺","无理取闹","回复封锁","封印","束缚","黑色目光"]:
		check(S.apply(b,f,key,t),key)
	check(S.blocked(f,f.moves[0]) == "定身法","disable")
	check(S.blocked(f,{"name":"催眠术","category":"status"}) == "挑衅","taunt")
	check(S.blocked(f,{"name":"虫鸣","category":"special"}) == "地狱突刺","sound")
	check(not b.can_switch_party(),"trapped")
	S.apply(b,t,"冰冻",f)
	b.hud.refresh()
	await process_frame
	await process_frame
	S.withdraw(b,f,t)
	var cast := {}
	var m := {"name":"测试","category":"physical","official_secondary":{"flinch_chance":100}}
	S.queue_hit(b,t,f,m,cast)
	S.queue_hit(b,t,f,m,cast)
	check(b._pending_markers.size() == 1,"one flinch roll")
	b._apply_frame_effects()
	for i in 30: b._tick_conditions()
	check(f.flinch_guard == 90 and not S.apply(b,f,"畏缩",t),"flinch guard")
	f.hp = f.panel[0]
	t.hp = t.panel[0]
	f.ability_id = 0
	t.ability_id = 0
	for key in t.effects.keys(): S.clear(b,t,key,false)
	for key in ["盐腌","束缚","诅咒"]:
		var start = f.hp
		S.apply(b,f,key,t)
		for i in 600: b._tick_conditions()
		check(start - f.hp == floori(f.panel[0]/(4.0 if key == "诅咒" else 8.0)),key+" pulse")
		S.clear(b,f,key)
	f.hp = f.panel[0]
	S.apply(b,f,"睡眠",t,240)
	S.apply(b,f,"恶梦",t)
	for i in 120: b._tick_conditions()
	check(f.hp == f.panel[0] - floori(f.panel[0]*0.05),"nightmare")
	S.clear(b,f,"睡眠")
	check(not f.effects.has("恶梦"),"nightmare ends on wake")
	var strike = {"name":"拍击","type":"normal","category":"physical","kind":"melee","power":40,"accuracy":0,"interrupt":false}
	var before = t.hp
	b._apply_hit({"source":f,"target":t,"move":strike,"critical_result":_no_crit()},false,f.hp)
	var normal = before - t.hp
	S.apply(b,f,"灼伤",t)
	before = t.hp
	b._apply_hit({"source":f,"target":t,"move":strike,"critical_result":_no_crit()},false,f.hp)
	check(before - t.hp == floori(normal/2.0) and normal > 1,"burn damage")
	S.clear(b,f,"灼伤")
	t.ability_id = 9
	for i in 50:
		S.queue_hit(b,f,t,strike,{})
		b._apply_frame_effects()
		if f.major != "": break
	check(f.major == "麻痹","static contact")
	S.clear(b,f,"麻痹")
	b._switch_party_member(1,1,t.position)
	t = b.enemy
	t.ability_id = 0
	check(not S.apply(b,t,"灼伤",f),"fire immune")
	check(S.apply(b,t,"寄生种子",f),"seed")
	f.hp = 1
	for i in 600: b._tick_conditions()
	check(f.hp == 1 + floori(t.panel[0]/8.0),"seed drain")
	S.clear(b,t,"寄生种子")
	S.apply(b,t,"灭亡之歌",f)
	for i in 1799: b._tick_conditions()
	check(t.hp > 0,"perish warning")
	b._tick_conditions()
	check(t.hp == 0,"perish")
	b.queue_free()
	await create_timer(0.4).timeout
	for item in errors: push_error(item)
	if errors.is_empty(): print("Battle status tests passed.")
	quit(0 if errors.is_empty() else 1)


func _no_crit() -> Dictionary:
	return {"eligible": true, "critical": false, "crit_rank": 0, "crit_multiplier": 1.0,
		"crit_blocked": false, "rolled": false, "roll": 0}
