extends SceneTree
const Battle = preload("res://scenes/playtest/battle.tscn")
const Roster = preload("res://scripts/playtest/roster.gd")
var checks := 0
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL ", what)

func run() -> void:
	var normal: Dictionary = await take("flamethrower",1.0,false)
	var full: Dictionary = await take("eruption",1.0,false)
	var low: Dictionary = await take("eruption",0.25,false)
	await take("eruption",1.0,true)
	check(full.scale >= normal.scale * 1.7 and full.scale > low.scale * 1.5,"full flame visibly larger")
	check(full.fade > normal.fade and full.fade > low.fade,"full flame lasts after contact")
	check(full.loss > low.loss * 2 and low.loss > 0,"HP still drives single impact")
	print("ERUPTION CONTINUOUS: ",checks," checks, failures=",failures)
	await create_timer(0.45).timeout
	quit(int(failures>0))

func take(key: String, hp_ratio: float, shield: bool) -> Dictionary:
	var b := Battle.instantiate()
	root.add_child(b)
	b.set_physics_process(false)
	b.setup(324,143)
	b.finish_entrance()
	var f = b.player
	var e = b.enemy
	f.ability_id=0
	e.ability_id=0
	f.position=Vector2(330,515)
	e.position=Vector2(1270,515)
	if shield: e.substitute_hp=999
	f.hp=ceili(hp_ratio*f.panel[0])
	var slot: int=f.species.moves.find(key)
	check(slot>=0,key+" default loadout")
	var initial: int=e.hp
	var pp: int=f.pp_left[slot]
	var shared_atlas: Texture2D=Roster.get_move("flamethrower").flame_frames
	var started := false
	var shared := false
	var tail := false
	var scale_factor := 0.0
	var decay := 0
	var seen_hit := false
	var plume := false
	var damage_ticks := 0
	var snapped := -1
	for frame in range(130):
		var old: int=e.hp
		b.advance(Vector2.ZERO,false,[slot] if frame==2 else [],Vector2.ZERO,[])
		damage_ticks += int(e.hp < old)
		for evt in b._seven_events:
			if evt.id == 284 and evt.phase == &"plume": plume=true
			if evt.id == 284 and evt.phase == &"hit": seen_hit=true
		for shot in b.projectiles:
			if shot.source != f: continue
			if not started:
				started = true
				snapped = int(shot.move.power)
				shared = shot.has("flame_origin") and shot.move.get("flame_frames") == shared_atlas
				scale_factor = float(shot.get("flame_scale",1.0)) if shared else 0.0
				decay = int(shot.get("flame_fade_frames",12)) if shared else 0
			if int(shot.get("flame_until",-1)) > b.frame_number: tail=true
	var label := "%s %.2f shield=%s" % [key,hp_ratio,shield]
	check(started and shared and tail,label+" exact common renderer and fade")
	check(not plume,label+" no legacy volcano effect")
	check(pp-f.pp_left[slot]==1 and damage_ticks==int(not shield),label+" PP once, no duplicate damage")
	check(snapped==int(Roster.get_move(key).power) if hp_ratio==1.0 else snapped>=37 and snapped<=38,label+" release HP snapshot")
	if key == "eruption":
		check(seen_hit == not shield,label+" bespoke crown tied to actual HP hit")
	var loss := initial-int(e.hp)
	b.free()
	await process_frame
	return {"scale":scale_factor,"fade":decay,"loss":loss}
