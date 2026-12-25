extends RefCounted
## Timers advance only while active. Negative duration means until cured/withdrawn.
const Abilities = preload("res://scripts/playtest/ability_registry.gd")
const C = preload("res://scripts/playtest/conditional_abilities.gd")
const Gender = preload("res://scripts/pokemon_gender.gd")
const MAJOR := ["灼伤","中毒","剧毒","麻痹","睡眠","冰冻"]
const HARD := ["睡眠","冰冻"]
const DURATIONS := {"畏缩":30,"瞌睡":600,"灭亡之歌":1800,"挑衅":900,"定身法":900,
	"再来一次":480,"无理取闹":1200,"回复封锁":1200,"地狱突刺":600}
const PERIODIC := ["灼伤","中毒","剧毒","寄生种子","束缚","诅咒","恶梦","盐腌","扎根"]
const BY_NAME := {"哈欠":"瞌睡","迷人":"着迷","催眠术":"睡眠","蘑菇孢子":"睡眠","睡眠粉":"睡眠",
	"剧毒":"剧毒","鬼火":"灼伤","电磁波":"麻痹","麻痹粉":"麻痹","毒粉":"中毒","奇异之光":"混乱",
	"超音波":"混乱","火焰旋涡":"束缚","潮旋":"束缚","流沙地狱":"束缚","紧束":"束缚","绑紧":"束缚",
	"熔岩风暴":"束缚","寄生种子":"寄生种子","黑色目光":"黑色目光","盐腌":"盐腌","恶梦":"恶梦",
	"挑衅":"挑衅","再来一次":"再来一次","无理取闹":"无理取闹","定身法":"定身法","回复封锁":"回复封锁",
	"地狱突刺":"地狱突刺","怨恨":"怨恨"}
const IMMUNE := {"灼伤":[41],"中毒":[17],"剧毒":[17],"麻痹":[7],"睡眠":[15,72],"冰冻":[40],
	"畏缩":[39],"着迷":[12],"混乱":[20],"挑衅":[12]}
const COLORS := {"灼伤":"#b53d19","中毒":"#8542ae","剧毒":"#62238d","麻痹":"#896000",
	"睡眠":"#3658a6","冰冻":"#10718d","混乱":"#a03e86","着迷":"#c02968","畏缩":"#595d70",
	"瞌睡":"#5871af","寄生种子":"#277443"}
const INTRO := {"灼伤":"被灼伤了","中毒":"中毒了","剧毒":"中了剧毒","麻痹":"麻痹了",
	"睡眠":"睡着了","冰冻":"被冻住了","混乱":"陷入了混乱","着迷":"着迷了","畏缩":"畏缩了",
	"瞌睡":"开始犯困了","寄生种子":"被种下了寄生种子","束缚":"被困住了","灭亡之歌":"进入灭亡倒计时"}
const Rules = preload("res://scripts/playtest/advanced_abilities.gd")
const HeldItems = preload("res://scripts/playtest/held_items.gd")
const HeldItemRules = preload("res://scripts/playtest/held_item_rules.gd")
const CONTACT = Rules.CONTACT
const SOUND = Rules.SOUND
const CONTACT_PASSIVES := {9:"麻痹",38:"中毒",49:"灼伤",56:"着迷",27:"孢子"}

static func tint(key: String) -> Color:
	return Color(COLORS.get(key,"#924534"))


static func blocked(f, move: Dictionary) -> String:
	var name: String = move.name
	var effects: Dictionary = f.effects
	if effects.has("睡眠") and name not in ["梦话","打鼾"]:
		return "睡眠"
	if effects.has("冰冻") and name not in ["火焰轮","闪焰冲锋","热水","蒸汽爆炸","燃尽","热沙大地"]:
		return "冰冻"
	if move.get("struggle",false):
		return ""
	if effects.has("挑衅") and move.category == "status":
		return "挑衅"
	if effects.has("地狱突刺") and (move.get("sound",false) or name in SOUND):
		return "地狱突刺"
	if effects.has("回复封锁") and (move.get("healing",false) or name in ["睡觉","自我再生","光合作用","羽栖"]):
		return "回复封锁"
	if effects.has("定身法") and f.sealed_move == name:
		return "定身法"
	if effects.has("再来一次") and f.encore_move != name:
		return "再来一次"
	if effects.has("无理取闹") and f.last_move == name:
		return "无理取闹"
	if effects.has("封印") and name in f.imprisoned:
		return "封印"
	return ""


static func say(b, f, text: String, low_priority := false) -> void:
	var side: int = b.fighters.find(f)
	if side < 0:
		return
	var line: String = ("我方" if side == 0 else "对方") + f.species.name + text
	var feed: Array = b.status_lines[side]
	if not feed.is_empty() and feed.back().text == line:
		return
	if not low_priority:
		for item in feed.duplicate():
			if item.low_priority: feed.erase(item)
	feed.append({"text":line, "until":b.frame_number + 120, "low_priority":low_priority})
	if feed.size() > 3:
		feed.remove_at(1)


static func _weather_for(b, f) -> String:
	return b._holder_weather(f) if b.has_method("_holder_weather") else b._active_weather()


static func apply(b, f, key: String, source, frames := 0, reflected := false, disable_name := "", context: Dictionary = {}) -> bool:
	if "terrain" in b and b.terrain.prevents(f,key): return false
	var fx: Dictionary = f.effects
	if key in ["着迷","束缚","黑色目光","封印"] and (source.hp <= 0 or not b.fighters.has(source)): return false
	var defense := Rules.defender(source.ability_id,f.ability_id, HeldItems.ability_protected(f)) if f != source else int(f.ability_id)
	if defense == 102 and (key in MAJOR or key == "瞌睡") and _weather_for(b, f) == "sun": return false
	if f.hp <= 0 or fx.has(key) or key.is_empty() or defense in IMMUNE.get(key,[]):
		return false
	if (key in MAJOR or key == "瞌睡") and f.major != "":
		return false
	var types: Array = f.battle_types
	match key:
		"睡眠","冰冻":
			if f.control_guard > 0 and not (key == "睡眠" and source == f and frames == 240):
				return false
			if key == "冰冻" and ("ice" in types or _weather_for(b, f) == "sun"):
				return false
			if frames == 0:
				frames = 360 if key == "冰冻" else b.condition_rng.randi_range(120,300)
			if key == "睡眠" and f.ability_id == 48:
				frames = ceili(frames / 2.0)
			if fx.erase("畏缩"): f.flinch_guard = 90
			f.dodge_clock = -1
			f.ace_return_clock = -1
			b._cancel(f)
			if f.flight_active():
				f.begin_descent(b.frame_number)
		"麻痹":
			if "electric" in types: return false
		"灼伤":
			if "fire" in types: return false
		"中毒","剧毒":
			if ("poison" in types or "steel" in types) and source.ability_id != 212: return false
		"寄生种子":
			if "grass" in types: return false
		"恶梦":
			if f.major != "睡眠": return false
		"着迷":
			if not Gender.opposites(f.battle_gender, source.battle_gender): return false
		"混乱":
			frames = b.condition_rng.randi_range(360,720)
		"畏缩":
			if f.flinch_guard > 0 or f.major in HARD: return false
			if f.action_slot >= 0 and f.windup_left > 0 and not f.has_locked_dash_armor() and f.move_at(f.action_slot).get("interruptible",true):
				b._cancel(f)
			if f.ability_id == 80:
				b._apply_attack_stage_changes(f,{"speed":1})
		"束缚":
			var attacker_effect := HeldItems.effect(source) if source != null and source != f else ""
			if attacker_effect == "grip_claw":
				var claw_params: Dictionary = HeldItems.params(source)
				frames = int(claw_params.get("duration", 4200))
				# 对照组仅缩短禁换，伤害和束缚状态仍持续到第七跳。
				f.bound_frames = int(claw_params.get("contrast_duration", 3000)) if bool(b.get("grip_claw_contrast")) else frames
			else:
				frames = b.condition_rng.randi_range(4,5) * 600
				f.bound_frames = frames
			f.bind_band_active = attacker_effect == "binding_band"
			f.bind_grip_active = attacker_effect == "grip_claw"
			f.bind_slow = 180
			f.bind_position = f.position
		"定身法","再来一次","怨恨":
			if f.last_move == "" and disable_name == "": return false
			if key == "怨恨":
				for slot in f.moves.size():
					if f.moves[slot].name == f.last_move:
						f.spend_pp(slot,4)
						say(b,f,"的" + f.last_move + "失去了PP")
						return true
				return false
			if key == "定身法": f.sealed_move = disable_name if disable_name != "" else f.last_move
			else: f.encore_move = f.last_move
		"封印":
			f.imprisoned.clear()
			for m in source.moves: f.imprisoned.append(m.name)
	if key in MAJOR:
		f.major = key
		f.major_age = 0
	fx[key] = frames if frames > 0 else DURATIONS.get(key,-1)
	if key in PERIODIC: f.pulses[key] = 120 if key == "恶梦" else 600
	b._update_effective_speed(f)
	say(b,f,INTRO.get(key,"受到了" + key + "的影响"))
	b._show_feedback(f,key,tint(key).lightened(0.5))
	_try_status_berry(b, f, key, source, context)
	if key in ["着迷", "挑衅", "再来一次", "无理取闹", "定身法", "回复封锁"] \
			and HeldItems.effect(f) == "mental_herb":
		var mental := HeldItems.consume(f, "mental_herb")
		if not mental.is_empty():
			if b.has_method("_after_held_item_consumed"):
				if b.has_method("_item_consumption_context_supported"):
					b._after_held_item_consumed(f, mental, {"cause": "mental_herb_cure", "source": source})
				else:
					b._after_held_item_consumed(f, mental)
			var cleared_mental: Array[String] = []
			for mental_key in ["着迷", "挑衅", "再来一次", "无理取闹", "定身法", "回复封锁"]:
				if f.effects.has(mental_key):
					clear(b, f, mental_key, false)
					cleared_mental.append(mental_key)
			if b.has_method("_log_held_item"):
				b._log_held_item(f, source, f, {}, {}, "mental_herb_cure",
					{"triggered_item_id": "mental_herb", "holder_item_id": "mentalherb",
					"cured_statuses": cleared_mental, "committed": true})
			if b.has_method("_note_mental_herb_cure"):
				b._note_mental_herb_cure(f)
			b._show_feedback(f, "心灵香草  解除限制", Color("#ffe7a8"))
	if not reflected and key == "着迷" and source != null and source != f \
			and HeldItems.effect(f) == "destiny_knot" and b.fighters.has(source) and source.hp > 0:
		if apply(b, source, "着迷", f, 0, true):
			b._show_feedback(f, "红线  反射着迷", Color("#ffb3d9"))
			if b.has_method("_log_held_item"):
				b._log_held_item(f, source, source, {}, {}, "destiny_knot_reflect",
					{"triggered_item_id": "destiny_knot", "holder_item_id": "destinyknot", "committed": true})
	if not reflected and f.ability_id == 28 and key in ["灼伤","中毒","剧毒","麻痹"] and source != f and b.fighters.has(source):
		if apply(b,source,key,f,0,true):
			b._announce_passive(f)
	if b.has_method("_field_status_applied") and fx.has(key):
		b._field_status_applied(f,key,source,context)
	return true


static func clear(b,f,key: String, announce := true) -> void:
	var had_effect: bool = f.effects.erase(key)
	var had_pulse: bool = f.pulses.has(key)
	var was_major: bool = f.major == key
	if not had_effect and not had_pulse and not was_major:
		return
	f.pulses.erase(key)
	if b.has_method("_field_status_cleared"): b._field_status_cleared(f,key)
	if was_major:
		f.major = ""
		f.major_age = 0
	match key:
		"睡眠","冰冻":
			f.control_guard = 300
			f.effects.erase("恶梦")
			f.pulses.erase("恶梦")
		"畏缩": f.flinch_guard = 90
		"剧毒": f.toxic = 1
		"束缚":
			f.bind_slow = 0
			f.bound_frames = 0
			f.bind_band_active = false
			f.bind_grip_active = false
	b._update_effective_speed(f)
	if announce and key != "畏缩":
		say(b,f,{"睡眠":"醒来了","冰冻":"解冻了","混乱":"恢复了清醒"}.get(key,"解除了" + key + "状态"))


static func clear_many(b, f, keys: Array, announce := true) -> Array[String]:
	## Shared cure path for berries and other batch cleanses. clear() also resets
	## the removed condition's remaining timer, toxic counter, and derived speed.
	var cleared: Array[String] = []
	for raw_key: Variant in keys:
		var key := String(raw_key)
		if key.is_empty() or cleared.has(key):
			continue
		if f.effects.has(key) or f.pulses.has(key) or f.major == key:
			clear(b, f, key, announce)
			cleared.append(key)
	return cleared


static func cure_statuses(b, f, keys: Array, announce := true) -> Array[String]:
	return clear_many(b, f, keys, announce)


static func withdraw(b,f,other) -> void:
	for key in f.effects.keys():
		if key != f.major: clear(b,f,key,false)
	for key in ["着迷","封印","黑色目光","束缚"]:
		clear(b,other,key)
	f.toxic = 1
	f.last_move = ""
	f.fail_left = 0
	for stat in f.stages: f.stages[stat] = 0
	b._update_effective_speed(f)


static func _try_status_berry(b, f, applied_status: String, source, context: Dictionary) -> void:
	var active_confusion: bool = f.effects.has("混乱")
	var cures := HeldItemRules.status_cures(f, applied_status, active_confusion)
	var item_id_before := HeldItems.normalize_id(f.held_item)
	var item_info := HeldItems.entry(item_id_before)
	var effective_id_before := HeldItems.effective_id(f)
	var klutz_blocked := not Abilities.item_effects_enabled(f.ability_id)
	var unnerve_blocked := not klutz_blocked and _blocked_by_unnerve(b, f)
	if String(item_info.get("category", "")) == "berry" and (cures.is_empty() or klutz_blocked or unnerve_blocked):
		var blocked_event := _status_item_event(f, source, context, item_info, applied_status, cures,
			item_id_before, effective_id_before)
		blocked_event["eligible"] = not cures.is_empty()
		blocked_event["consumed"] = false
		blocked_event["blocked_reason"] = "笨拙" if klutz_blocked else ("紧张感" if unnerve_blocked else "")
		_append_status_item_event(b, blocked_event)
	if cures.is_empty() or klutz_blocked or unnerve_blocked:
		return
	var consumed := HeldItems.consume(f, "status_cure")
	if consumed.is_empty():
		return
	var held_item_event := _status_item_event(f, source, context, consumed, applied_status, cures,
		item_id_before, effective_id_before)
	held_item_event["eligible"] = true
	held_item_event["consumed"] = true
	_append_status_item_event(b, held_item_event)
	if b.has_method("_after_held_item_consumed"):
		if b.has_method("_item_consumption_context_supported"):
			b._after_held_item_consumed(f, consumed, {"cause": "status_berry", "source": source,
				"move": context.get("move", {}), "cast": context.get("cast", {})})
		else:
			b._after_held_item_consumed(f, consumed)
	elif f.ability_id == 84:
		f.unburden_active = true
		b._update_effective_speed(f)
	clear_many(b, f, cures, true)


static func _append_status_item_event(b, event: Dictionary) -> void:
	var event_log: Variant = b.get("held_item_event_log")
	if event_log is Array:
		event_log.append(event)
		if event_log.size() > 512:
			event_log.pop_front()


static func _blocked_by_unnerve(b, holder) -> bool:
	var id := HeldItems.effective_id(holder)
	if id.is_empty() or String(HeldItems.entry(id).get("category", "")) != "berry":
		return false
	var side: int = b.fighters.find(holder)
	if side < 0 or b.fighters.size() < 2:
		return false
	var opponent = b.fighters[1 - side]
	if opponent.hp <= 0:
		return false
	if b.has_method("_absent") and b._absent(1 - side):
		return false
	return opponent.ability_id == 127


static func _status_item_event(holder, source, context: Dictionary, item: Dictionary,
		status: String, cured: Array[String], held_item_id: String, effective_item_id: String) -> Dictionary:
	var move: Dictionary = context.get("move", {})
	var source_item_id := HeldItems.normalize_id(source.get("held_item")) if source != null else ""
	var source_effective_id := HeldItems.effective_id(source) if source != null else ""
	var cast: Dictionary = context.get("cast", {})
	return {
		"holder": holder, "source": source, "target": holder,
		"cast_id": int(context.get("cast_id", cast.get("held_item_cast_id", -1))),
		"hit_id": int(context.get("hit_id", context.get("held_item_hit_id", -1))),
		"move": move, "type": String(move.get("type", "")),
		"category": String(move.get("category", "")), "effectiveness": float(context.get("effectiveness", 1.0)),
		"substitute_hit": false, "hp_before": int(holder.hp), "hp_loss": 0, "hp_after": int(holder.hp),
		"cause": String(context.get("cause", "status_applied")), "direct": false, "is_real_hit": false,
		"status": status, "cured_statuses": cured.duplicate(),
		"item": String(item.get("id", "")), "held_item_id": String(item.get("id", "")),
		"effect": String(item.get("effect", "")),
		"holder_item_id": held_item_id, "holder_effective_item_id": effective_item_id,
		"source_item_id": source_item_id, "source_effective_item_id": source_effective_id,
	}

static func queue_hit(b,s,t,m: Dictionary,cast: Dictionary, hit_context: Dictionary = {}) -> void:
	var name: String = m.get("name","")
	var id := int(m.get("official_move_id",0))
	var held_cast_id := int(cast.get("held_item_cast_id", cast.get("cast_id", -1)))
	var held_hit_id := int(hit_context.get("held_item_hit_id", hit_context.get("hit_id", cast.get("hit_id", -1))))
	var meta: Dictionary = m.get("official_secondary",{})
	var rng: RandomNumberGenerator = b.condition_rng
	if m.get("type") == "fire" and m.category != "status" and t.major == "冰冻":
		b._pending_markers.append({"fighter":t,"source":s,"marker":"解冻","move":m,"cast_id":held_cast_id,"hit_id":held_hit_id})
	var defense := Rules.defender(s.ability_id,t.ability_id, HeldItems.ability_protected(t))
	var blocked_secondary: bool = m.category != "status" and (defense == 19 or Rules.forced(s.ability_id,m))
	if m.category != "status" and s != t and HeldItems.effect(t) == "covert_cloak":
		blocked_secondary = true
	var key: String = m.get("ailment",BY_NAME.get(name,""))
	var fallback: Array = C.STATUS.get(id,[0,0])
	var chance := int(meta.get("ailment_chance",fallback[1]))
	if key == "":
		key = C.STATUS_NAMES.get(int(meta.get("meta_ailment_id",fallback[0])),"")
		if id == 161: key = ["灼伤","麻痹","冰冻"][rng.randi_range(0,2)]
	else:
		chance = int(m.get("effect_chance",100))
	if (m.get("powder",false) or name in ["睡眠粉","毒粉","麻痹粉","蘑菇孢子"]) and ("grass" in t.battle_types or defense == 142 or HeldItemRules.powder_blocked(t, m)):
		key = ""
	chance = Abilities.secondary_chance(s.ability_id,m,chance)
	# 火焰旋涡等的束缚属于主效果。只放行该状态，不同时放行其他追加效果。
	var primary_ailment: bool = m.get("primary_ailment", key == "束缚")
	if (primary_ailment or not blocked_secondary) and key != "" and rng.randi_range(1,100) <= chance:
		b._pending_markers.append({"fighter":t,"source":s,"marker":key,"move":m,"cast_id":held_cast_id,"hit_id":held_hit_id,"charged_fx":m.get("charged_fx",m.get("martial_fx","")),"volley_fx":m.get("volley_fx",""),
			"close_vfx":m.get("close_vfx",""),"lens_beam_fx":m.get("lens_beam_fx",""),"six_id":id})
		if m.get("discharge_fx",false):
			b._pending_markers.back()["discharge_radius"] = m.reach
	var base_flinch := int(meta.get("flinch_chance",C.FLINCH.get(id,0)))
	var flinch := base_flinch
	if m.category == "status": return
	if flinch == 0 and s.ability_id == 1: flinch = 10
	flinch = Abilities.secondary_chance(s.ability_id,m,flinch)
	if not blocked_secondary and flinch > 0 and not cast.has("rolled_flinch"):
		cast.rolled_flinch = true
		if rng.randi_range(1,100) <= flinch:
			b._pending_markers.append({"fighter":t,"source":s,"marker":"畏缩","move":m,"cast_id":held_cast_id,"hit_id":held_hit_id,"charged_fx":m.get("charged_fx",m.get("martial_fx","")),
				"volley_fx":m.get("volley_fx",""),"close_vfx":m.get("close_vfx","")})
	# 王者之证 / 锐利之牙：原本没有畏缩效果的伤害招式，每次施放对同一目标一次 10% 检定。
	# 这是携带物的追加效果，密探斗篷可以阻挡；不占原招式与恶臭的畏缩检定。
	if not blocked_secondary and base_flinch == 0 and flinch == 0 and m.category != "status" and s != t \
			and HeldItems.effect(s) == "flinch_chance":
		var item_roll_key := "flinch_item_rolled_%d" % t.get_instance_id()
		if not cast.has(item_roll_key):
			cast[item_roll_key] = true
			var target_can_flinch: bool = t.hp > 0 and not t.effects.has("畏缩") and t.flinch_guard <= 0 \
				and t.major not in HARD \
				and Rules.defender(s.ability_id, t.ability_id, HeldItems.ability_protected(t)) != 39 \
				and HeldItems.effect(t) != "covert_cloak"
			if target_can_flinch:
				var item_chance := int(roundf(float(HeldItems.params(s).get("chance", 0.1)) * 100.0))
				if item_chance > 0 and rng.randi_range(1, 100) <= item_chance:
					b._pending_markers.append({"fighter":t,"source":s,"marker":"畏缩","move":m,
						"cast_id":held_cast_id,"hit_id":held_hit_id,"kings_rock":true})
	# 以下为防守方/攻击方特性触发的被动，不属于对手招式的追加效果，密探斗篷不统一屏蔽。
	if t.ability_id == 130 and b.fighters.has(s) and not m.get("struggle",false) and name != "" and rng.randi_range(1,100) <= 30:
		b._pending_markers.append({"fighter":s,"source":t,"marker":"定身法","disable_name":name,"passive":t})
	if not HeldItems.attack_is_contact(s, m): return
	if HeldItems.contact_effects_blocked(s): return
	if defense != 19 and s.ability_id == 143 and rng.randi_range(1,100) <= 30:
		b._pending_markers.append({"fighter":t,"source":s,"marker":"中毒","move":m,"cast_id":held_cast_id,"hit_id":held_hit_id,"passive":s})
	if b.fighters.has(s) and t.ability_id in CONTACT_PASSIVES:
		if CONTACT_PASSIVES[t.ability_id] == "着迷" and not Gender.opposites(s.battle_gender, t.battle_gender):
			return
		var roll := rng.randi_range(1,100)
		if roll <= 30:
			key = CONTACT_PASSIVES[t.ability_id]
			if key == "孢子":
				if HeldItemRules.powder_protected(s): return
				if "grass" in s.battle_types or s.ability_id == 142: return
				key = "睡眠" if roll <= 11 else ("麻痹" if roll <= 21 else "中毒")
			b._pending_markers.append({"fighter":s,"source":t,"marker":key,"move":m,"cast_id":held_cast_id,"hit_id":held_hit_id})


static func fail_cast(b,f,m: Dictionary) -> bool:
	var rng: RandomNumberGenerator = b.condition_rng
	var key := ""
	if f.major == "麻痹" and rng.randi_range(1,4) == 1:
		key = "麻痹"
	elif f.effects.has("着迷") and rng.randi_range(1,2) == 1:
		key = "着迷"
	elif f.effects.has("混乱") and rng.randi_range(1,3) == 1:
		key = "混乱"
	if key == "":
		if f.major == "冰冻": clear(b,f,"冰冻")
		return false
	f.fail_left = 24 if key == "麻痹" else 18
	if key == "混乱":
		var confusion_attack: int = int(f.staged_stat("attack"))
		if f.slow_start_applied:
			confusion_attack = maxi(1, floori(float(confusion_attack) * 0.5))
		var loss := mini(f.hp, maxi(1,floori((floorf(42.0 * 40 * confusion_attack / f.staged_stat("defense") / 50.0) + 2) * 0.65)))
		f.hp -= loss
		b._show_damage(f,"自伤 %d" % loss,tint(key).lightened(0.5))
		say(b,f,"混乱中打伤了自己")
	else:
		say(b,f,"因" + key + "没能使出" + m.name)
	b._show_feedback(f,key + "  出招失败",Color("#ffdb95"))
	return true


static func pulse(b,f,other,key: String) -> void:
	if key == "扎根":
		var fraction := 1.0 / 16.0
		if HeldItems.effect(f) == "drain_heal":
			fraction *= float(HeldItems.params(f).get("multiplier",1.3))
		var healed: int = b._heal_self_fraction(f,fraction,"扎根")
		if healed > 0:
			b._show_feedback(f,"扎根 +%d" % healed,Color("#aeffbb"))
		return
	var units := 2
	match key:
		"灼伤": units = 1
		"剧毒":
			units = f.toxic
			f.toxic = mini(15,units + 1)
		"诅咒": units = 4
		"盐腌":
			if "water" in f.battle_types or "steel" in f.battle_types: units = 4
	if key in ["中毒","剧毒"] and f.ability_id == 90:
		b._ability_heal(f, 8)
		return
	if f.ability_id == 98: return
	var fraction := units / 16.0
	if key == "束缚" and f.bind_band_active: fraction = 1.0 / 6.0
	if key == "灼伤" and f.ability_id == 85: fraction *= 0.5
	if key == "恶梦": fraction = 0.05
	var loss := mini(f.hp,maxi(1,floori(f.panel[0] * fraction)))
	f.hp -= loss
	if key == "束缚" and loss > 0 and b._six_magma_binds.has(f):
		b._six_event(463, &"tick", f.position, f.position, 28, f)
	b._show_damage(f,"%s −%d" % [key,loss],tint(key).lightened(0.5))
	# These are the native periodic receipts; presentation never starts a second clock.
	var healed := 0
	var reversed_loss := 0
	if key == "寄生种子" and other.hp > 0 and not other.effects.has("回复封锁") and not b._absent(b.fighters.find(other)):
		var requested_heal := loss
		var drain_item := HeldItems.entry(HeldItems.effective_id(other))
		if String(drain_item.get("effect", "")) == "drain_heal":
			requested_heal = maxi(1, floori(float(loss) * float(drain_item.get("params", {}).get("multiplier", 1.3))))
		if f.ability_id == 64:
			if other.ability_id != 98:
				reversed_loss = mini(other.hp,requested_heal)
				other.hp -= reversed_loss
				b._show_damage(other,"污泥浆 −%d" % reversed_loss,Color("#dc95ff"))
		else:
			healed = mini(requested_heal, other.panel[0] - other.hp)
			other.hp += healed
			if healed > 0: b._show_feedback(other,"寄生种子 +%d" % healed,Color("#aeffbb"))
	if b.has_method("_field_status_pulse") and key in ["寄生种子","束缚"] and loss > 0:
		b._field_status_pulse(f,other,key,loss,healed,reversed_loss)


static func bind_blocks_switch(_battle, fighter) -> bool:
	return fighter.effects.has("束缚") and (not fighter.bind_grip_active or fighter.bound_frames > 0)


static func tick(b,f,other) -> void:
	if f.major != "": f.major_age += 1
	f.control_guard = maxi(0,f.control_guard - 1)
	f.flinch_guard = maxi(0,f.flinch_guard - 1)
	f.fail_left = maxi(0,f.fail_left - 1)
	f.bind_slow = maxi(0,f.bind_slow - 1)
	if f.bound_frames > 0:
		f.bound_frames = maxi(0, f.bound_frames - 1)
	for key in f.effects.keys():
		if f.hp <= 0 or not f.effects.has(key): continue
		if key in f.pulses:
			f.pulses[key] -= 1
			if f.pulses[key] == 0:
				pulse(b,f,other,key)
				f.pulses[key] = 120 if key == "恶梦" else 600
		if f.effects[key] < 0: continue
		f.effects[key] -= 1
		var left: int = f.effects[key]
		if key == "冰冻" and left % 60 == 0 and b.condition_rng.randi_range(1,5) == 1:
			left = 0
		if key == "灭亡之歌" and left in [1200,600]:
			say(b,f,"的灭亡倒计时还剩%d秒" % int(left/60))
		if left > 0: continue
		clear(b,f,key,key not in ["瞌睡","灭亡之歌"])
		if key == "瞌睡" and not apply(b,f,"睡眠",other): say(b,f,"没有睡着")
		if key == "灭亡之歌":
			f.hp = 0
			say(b,f,"因灭亡之歌倒下了")
