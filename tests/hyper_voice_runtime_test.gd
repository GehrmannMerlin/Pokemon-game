extends SceneTree
const Battle = preload("res://scenes/playtest/battle.tscn")
const Roster = preload("res://scripts/playtest/roster.gd")
var checks := 0
var failed := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool,what: String) -> void:
	checks += 1
	if not ok:
		failed += 1
		printerr("FAIL ",what)

func run() -> void:
	var move := Roster.get_move("hyper_voice")
	var wired: bool = move.get("hyper_voice_fx",false) and move.get("sound",false)
	check(wired,"dedicated sound wave profile")
	if wired:
		for mode in ["normal","substitute","soundproof","mold_breaker","ghost","protect"]:
			await fight(mode)
		var tester := Battle.instantiate()
		check(tester._hyper_voice_half_width(80.0) < tester._hyper_voice_half_width(600.0), "lateral pressure widens")
		tester.free()
		await process_frame
	print("HYPER VOICE: ",checks," checks, failures=",failed)
	await create_timer(0.4).timeout
	quit(int(failed>0))

func fight(mode: String) -> void:
	var b := Battle.instantiate()
	root.add_child(b)
	b.set_physics_process(false)
	b.setup(441,94 if mode=="ghost" else (412 if mode=="protect" else 143))
	b.finish_entrance()
	var f = b.player
	var e = b.enemy
	f.ability_id=104 if mode=="mold_breaker" else 0
	e.ability_id=43 if mode in ["soundproof","mold_breaker"] else 0
	f.position=Vector2(315,560)
	e.position=Vector2(1270,510)
	if mode=="substitute": e.substitute_hp=999
	var guard_slot: int = e.species.moves.find("protect") if mode=="protect" else -1
	if mode=="protect": check(guard_slot>=0,"default Protect slot")
	var slot: int=f.species.moves.find("hyper_voice")
	check(slot>=0,mode+" default Chatot move")
	var hp: int=e.hp
	var pp: int=f.pp_left[slot]
	var damage := 0
	var launch := 0
	var impact := false
	var immune := false
	for frame in 110:
		var before: int=e.hp
		b.advance(Vector2.ZERO,false,[slot] if frame==2 else [],Vector2.ZERO,[guard_slot] if mode=="protect" and frame==24 else [])
		damage += int(e.hp<before)
		for shot in b.projectiles:
			if int(shot.release_frame)==b.frame_number and shot.move.get("hyper_voice_fx",false):
				launch += 1
				check(shot.segments==1,mode+" single projectile")
		for event in b._four_events:
			if event.id!=304: continue
			impact = impact or event.phase==&"hit"
			immune = immune or event.phase==&"immune"
	var landed := mode in ["normal","substitute","mold_breaker"]
	check(f.pp_left[slot]==pp-1 and launch==1,mode+" spends one PP")
	check((e.hp<hp)==landed and damage==int(landed),mode+" correct HP events")
	check(impact==landed and immune==(mode=="soundproof"),mode+" impact follows actual resolution")
	if mode=="substitute": check(e.substitute_hp==999,"sound bypasses rather than damages decoy")
	b.free()
	await process_frame
