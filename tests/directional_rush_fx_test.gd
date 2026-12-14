extends SceneTree

const Battle = preload("res://scenes/playtest/battle.tscn")
const Fighter = preload("res://scenes/playtest/fighter.gd")
const IDs := {"aqua_jet":86,"drill_run":28,"flame_wheel":58,"dragon_rush":147}
const NAMES := {"aqua_jet":"水流喷射","drill_run":"直冲钻","flame_wheel":"火焰轮","dragon_rush":"龙之俯冲"}

var failed := false

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	for key: String in IDs:
		for mode: String in ["hit","miss","dodge","diagonal","near","cancel"]:
			await _case(key,mode)
	quit(int(failed))

func _case(key: String, mode: String) -> void:
	OS.delay_msec(85)
	var b := Battle.instantiate()
	root.add_child(b)
	b.set_physics_process(false)
	b.setup(IDs[key],252)
	b.finish_entrance()
	var f = b.player
	var e = b.enemy
	f.ability_id=0
	e.ability_id=0
	var slot := -1
	for i in f.moves.size():
		if f.move_at(i).name == NAMES[key]: slot=i
	assert(slot>=0,"native move not found")
	var sound := MoveSfx.stream_for(f.move_at(slot))
	assert(sound and sound.resource_path.ends_with("/move_gen7/"+key+".wav"), "wrong sound")
	b.hit_rng.seed=42
	b.condition_rng.seed=42
	var from := Vector2(650,620)
	var heading := Vector2(0.8,-0.6) if mode == "diagonal" else Vector2.RIGHT
	f.position=from
	f.facing=heading
	e.position=from+heading*(44 if mode=="near" else 95)
	if mode == "miss": e.position+=Vector2(0,90)
	var initial_pp: int=f.pp_left[slot]
	var initial_hp: int=e.hp
	var first_move := -1
	var first_sound := -1
	var sound_voice: AudioStreamPlayer
	var events: Dictionary = {}
	var impact_tick := -1
	var launch_tick := -1
	var damage_tick := -1
	var distinct_voice := 0
	for tick in 80:
		var prev_hp: int = e.hp
		var before: Vector2=f.position
		if mode == "dodge" and f.action_slot==slot and f.position.distance_to(e.position)<74.0:
			e.dodge_clock=Fighter.DODGE_INVULNERABLE_START-1
		if mode == "cancel" and tick==8:
			b._cancel(f)
		b.advance(heading if tick==3 else Vector2.ZERO,false,[slot] if tick==3 else [],Vector2.ZERO,[])
		var v: AudioStreamPlayer=b._move_audio._voice
		if is_instance_valid(v) and v.stream==sound and v!=sound_voice:
			sound_voice=v
			distinct_voice+=1
			first_sound=tick
		if before.distance_to(f.position)>.4 and first_move<0 and f.action_slot==slot:
			first_move=tick
		for z in b.bursts:
			if z.left==z.max and (String(z.kind).begins_with("directional_rush_") or z.kind=="slash"):
				events[z.kind]=int(events.get(z.kind,0))+1
				if z.kind=="directional_rush_hit": impact_tick=tick
				if z.kind=="directional_rush_launch": launch_tick=tick
		if e.hp<prev_hp: damage_tick=tick
		while b.impact_beat.step(): pass
	var hit := mode in ["hit","diagonal","near"]
	var cancel := mode=="cancel"
	var ok: bool = (e.hp<initial_hp)==hit and (impact_tick>=0)==hit and damage_tick==impact_tick
	ok = ok and events.get("directional_rush_hit",0)==int(hit) and events.get("slash",0)==0
	ok = ok and f.pp_left[slot] == initial_pp-int(not cancel)
	if cancel:
		ok = ok and first_sound<0 and not events.has("directional_rush_wake")
	elif mode=="near":
		ok = ok and launch_tick>3 and first_sound==launch_tick and launch_tick==impact_tick and distinct_voice==1
	else:
		ok = ok and first_move>3 and first_sound==first_move and distinct_voice==1 and int(events.get("directional_rush_wake",0))>0
	print(key," ",mode," ok=",ok," hp=",initial_hp-e.hp," move=",first_move," sound=",first_sound," voices=",distinct_voice," impact=",impact_tick," ",events)
	failed=failed or not ok
	b.queue_free()
	await process_frame
