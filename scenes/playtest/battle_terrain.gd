extends RefCounted

const Ground = preload("res://scripts/playtest/switch_trap_rules.gd")
const Held = preload("res://scripts/playtest/held_items.gd")
const LABELS := {"electric":"电气场地","grass":"青草场地","fairy":"薄雾场地","psychic":"精神场地"}
const ENTRY := {226:"electric",227:"psychic",228:"fairy",229:"grass",289:"electric"}
const PRIORITY := ["电光一闪","音速拳","击掌奇袭","神速","突袭","子弹拳","真空波","冰砾","影子偷袭","水流喷射","飞水手里剑","迎头一击","佯攻","喷射拳","迅雷","电电加速","圆瞳"]
# Temporary loadouts in the two free-battle test sessions only.
# The legacy fixture isolates field effects. Max moves assume a 90-power special base.
const LEGACY := {
	405:[0,"max_lightning","max_overgrowth","max_mindstorm","max_starfall"],
	812:[0,"splintered_stormshards","wind_rage","genesis_supernova","grassy_terrain"],
}
const TRIAL := {
	405:[289,"rising_voltage","psyblade","rain_dance","electric_terrain"],
	812:[229,"grassy_glide","terrain_pulse","floral_healing","grassy_terrain"],
	282:[228,"misty_explosion","terrain_pulse","moonblast","misty_terrain"],
	475:[227,"expanding_force","defog","psychic_terrain","psychic"],
	376:[282,"steel_roller","electric_terrain","ice_spinner","psychic"],
	460:[269,"ice_spinner","grassy_glide","sunny_day","terrain_pulse"],
	252:[207,"electric_terrain","rising_voltage","terrain_pulse","quick_attack"],
	389:[179,"grassy_terrain","earthquake","grassy_glide","floral_healing"],
	448:[250,"nature_power","secret_power","camouflage","psychic_terrain"],
	358:[226,"electric_terrain","terrain_pulse","defog","psyblade"],
	478:[306,"ice_spinner","misty_terrain","misty_explosion","defog"],
	462:[282,"electric_terrain","steel_roller","rising_voltage","terrain_pulse"]
}
const PERIOD := 600
var kind := ""
var origin := Vector2.ZERO
var start_frame := 0
var expires := 0
var pending: Array[Dictionary] = []

static func affected(f) -> bool:
	return not f.phantom_hidden and Ground.arena_trap_grounded(f)

func queue(f, key: String) -> void:
	if LABELS.has(key):
		pending.append({"owner":f,"key":key,"speed":f.panel[5]})

func resolve(b) -> void:
	b._order_environment_events(pending)
	for event in pending:
		if kind == event.key: continue
		kind = event.key
		origin = event.owner.position
		start_frame = b.frame_number
		expires = start_frame + PERIOD * (8 if Held.effect(event.owner) == "terrain_extender" else 5)
		b.field_effects.record_start(self)
		b._show_feedback(event.owner,LABELS[kind],Color.WHITE)
		for f in b.fighters:
			trigger_seed(b,f)
	pending.clear()
	sync(b)

func trigger_seed(b,f) -> void:
	if kind == "" or f.hp <= 0 or Held.effect(f) != "terrain_seed": return
	var params := Held.params(f)
	if params.terrain == kind:
		b._queue_consumed_item_stages(f,Held.effective_info(f),{params.stat:1},"terrain_seed")

func clear() -> void:
	kind = ""
	pending.clear()

func step(b) -> void:
	if kind == "": return
	var age: int = b.frame_number - start_frame
	if kind == "grass" and age > 0 and age % PERIOD == 0 and b.frame_number <= expires:
		for f in b.fighters:
			if b._absent(b.fighters.find(f)) or f.hp <= 0 or f.effects.has("回复封锁") or not affected(f): continue
			var amount := mini(f.panel[0]-f.hp,maxi(1,floori(f.panel[0]/16.0)))
			if amount > 0:
				f.hp += amount
				b._show_feedback(f,"+%d" % amount,Color("#a4ffc2"))
	if b.frame_number >= expires: remove(b)

func prevents(f,key: String) -> bool:
	if kind == "electric" and key in ["睡眠","瞌睡"]: return affected(f)
	return kind == "fairy" and key in ["灼伤","中毒","剧毒","麻痹","睡眠","冰冻","混乱"] and affected(f)

func blocks(source,target,move: Dictionary) -> bool:
	if kind != "psychic" or source == target or not affected(target): return false
	if move.name in PRIORITY or move.get("priority",0) > 0: return true
	if source.ability_id == 158 and move.category == "status": return true
	if source.ability_id == 177 and move.type == "flying" and source.hp == source.panel[0]: return true
	return source.ability_id == 205 and move.name in ["吸取","超级吸取","终极吸取","吸血","吸取拳","吸取之吻","抛物面充电","木角"]

func damage(source,target,move: Dictionary) -> float:
	if kind == "": return 1.0
	if kind == "fairy" and move.type == "dragon" and affected(target): return 0.5
	if kind == "grass" and move.name in ["地震","震级","重踏"] and affected(target): return 0.5
	if kind != "fairy" and kind == move.type and affected(source): return 1.3
	return 1.0

# Activation snapshots use unscaled main-series stats, with stages but without items.
const STATS := ["attack","defense","special_attack","special_defense","speed"]
const CREATED := {703:"psychic",759:"electric",767:"fairy",769:"psychic",773:"grass"}
const NATURE := {"electric":"thunderbolt","grass":"energy_ball","psychic":"psychic","fairy":"moonblast"}
const Roster = preload("res://scripts/playtest/roster.gd")

func highest(b,f) -> String:
	var best := -1
	var result := ""
	for i in STATS.size():
		var value := int(b._base_speeds.get(f,f.panel[5])) if i == 4 else int(f.panel[i+1]/2.0)
		value = b._stat_at_stage(value,f.stages[STATS[i]])
		if value > best:
			result = STATS[i]
			best = value
	return result

func sync(b) -> void:
	for f in b.fighters:
		if f.hp <= 0 or b._absent(b.fighters.find(f)): continue
		var id: int = f.ability_id
		var new_type := kind if id == 250 else ""
		if f.mimic_type != new_type:
			f.mimic_type = new_type
			b.arena.screens[b.fighters.find(f)].set_fighter(f)
		if id == 282 and kind != "electric" and not f.booster_active and Held.effect(f) == "booster_energy":
			f.booster_active = not b._consume_held_item(f,"booster_energy").is_empty()
			f.quark_stat = ""
		if id != 282 or (kind != "electric" and not f.booster_active):
			f.quark_stat = ""
		elif f.quark_stat == "":
			f.quark_stat = highest(b,f)
			b._show_feedback(f,"夸克充能  "+["攻击","防御","特攻","特防","速度"][STATS.find(f.quark_stat)]+"提高",Color("#ffe372"))
		var factor := stat_factor(f,"speed",id)
		if factor != f.terrain_speed:
			f.terrain_speed = factor
			b._update_effective_speed(f)

func stat_factor(f,stat: String,id: int) -> float:
	if id == 282 and f.quark_stat == stat: return 1.5 if stat == "speed" else 1.3
	if kind == "electric":
		if id == 207 and stat == "speed": return 2.0
		if id == 289 and stat == "special_attack": return 4.0/3.0
	if kind == "grass" and id == 179 and stat == "defense": return 1.5
	return 1.0

func priority(f,m: Dictionary) -> int:
	if m.get("official_move_id") == 803 and kind == "grass" and affected(f): return 1
	return int(m.get("priority",0))

func adapt(f,target,m: Dictionary) -> Dictionary:
	var id := int(m.get("official_move_id",0))
	if id == 267:
		var called := Roster.get_move(NATURE.get(kind,"tri_attack")).duplicate()
		if called.is_empty():
			called = {"name":"三重攻击","official_move_id":161,"power":80,"category":"special","type":"normal","accuracy":100,"kind":"projectile","speed":2500.0,"width":28.0}
		called["recovery"] = m.recovery
		called["priority"] = 1 if f.ability_id == 158 else 0
		return called
	if id == 290:
		var secret := m.duplicate()
		if kind in ["fairy","psychic"]:
			secret.target_stages = {"special_attack":-1} if kind == "fairy" else {"speed":-1}
			secret.stage_chance = 30
		else:
			secret.ailment = "睡眠" if kind == "grass" else "麻痹"
			secret.effect_chance = 30
		return secret
	if kind == "": return m
	var copy: Dictionary
	match id:
		805:
			if affected(f):
				copy = m.duplicate()
				copy.type = kind
				copy.power = 100
		804:
			if kind == "electric" and affected(target):
				copy = m.duplicate()
				copy.power = 140
		875,797,802:
			if (id == 875 and kind == "electric") or (id == 797 and kind == "psychic" and affected(f)) or (id == 802 and kind == "fairy" and affected(f)):
				copy = m.duplicate()
				copy.power = int(m.power*1.5)
	return m if copy.is_empty() else copy

func remove(b) -> void:
	kind = ""
	sync(b)
	b.ground_effects.queue_redraw()

func stellar_form_entered(b,f) -> void:
	if f.ability_id != 306: return
	clear()
	b.weather.clear()
	b._pending_weather.clear()
	b._frame_weather = ""
	b._refresh_weather_speeds()
	remove(b)

func defog(b,target) -> void:
	remove(b)
	for wall in ["反射壁","光墙","极光幕","神秘守护","白雾"]:
		b._clear_screen(b.fighters.find(target),wall)

func heal_target(b,target) -> void:
	if target.hp <= 0 or target.effects.has("回复封锁"): return
	var amount := mini(target.panel[0]-target.hp,roundi(target.panel[0]*(2.0/3.0 if kind == "grass" else 0.5)))
	if amount > 0:
		target.hp += amount
		b._show_feedback(target,"+%d" % amount,Color("#abffbf"))
