extends SceneTree
const Battle = preload("res://scenes/playtest/battle.tscn")
const Roster = preload("res://scripts/playtest/roster.gd")
var failed := 0
var checks := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failed += 1
		printerr("FAIL ", label)

func run() -> void:
	for row in [[330, "dragon_breath",225], [323,"eruption",284], [281,"draining_kiss",577], [282,"mystical_fire",595]]:
		var move := Roster.get_move(row[1])
		check(move.get("seven_ranged",false), str(row[1]) + " dedicated art")
		if not move.get("seven_ranged",false): continue
		var high: Dictionary = await scenario(int(row[0]), str(row[1]), int(row[2]), "usual")
		await scenario(int(row[0]),str(row[1]),int(row[2]),"substitute")
		await scenario(int(row[0]),str(row[1]),int(row[2]),"dodge")
		if row[2] == 284:
			var low: Dictionary = await scenario(int(row[0]),str(row[1]),int(row[2]),"low")
			check(high.get("loss",0) > low.get("loss",0)*2 and low.get("loss",0) > 0, "HP scales real Eruption loss")
		if row[2] in [225,595]:
			await scenario(int(row[0]),str(row[1]),int(row[2]),"shield_dust")
		if row[2] == 577:
			await scenario(int(row[0]),str(row[1]),int(row[2]),"full")
			await scenario(int(row[0]),str(row[1]),int(row[2]),"heal_block")
	print("SEVEN RANGED: ", checks, " checks, failures=",failed)
	await create_timer(0.5).timeout
	quit(int(failed > 0))

func scenario(species: int, key: String, id: int, mode: String) -> Dictionary:
	var b := Battle.instantiate()
	root.add_child(b)
	b.set_physics_process(false)
	b.setup(species,150)
	b.finish_entrance()
	var f = b.player
	var e = b.enemy
	f.ability_id = 0
	e.ability_id = 19 if mode == "shield_dust" else 0
	f.position = Vector2(300, 525)
	e.position = Vector2(1310, 525)
	if id == 577 and mode != "full": f.hp = f.panel[0] - 130
	if mode == "low": f.hp = floori(f.panel[0] * 0.25)
	if mode == "heal_block": f.effects["回复封锁"] = 500
	if mode == "substitute": e.substitute_hp = 999
	for i in 300:
		b.condition_rng.seed = i
		if b.condition_rng.randi_range(1,100) <= 25:
			b.condition_rng.seed = i
			break
	var slot: int = f.species.moves.find(key)
	check(slot >= 0, key + " default slot")
	if slot < 0:
		b.free()
		return {}
	var pp: int = f.pp_left[slot]
	var hp: int = f.hp
	var initial: int = e.hp
	var damage_frames := 0
	var launch := -1
	var power := -1
	var seen := {}
	for tick in range(130):
		var before: int = e.hp
		var dodge := mode == "dodge" and launch >= 0 and tick == launch + 19
		b.advance(Vector2.ZERO,false,[slot] if tick == 2 else [],Vector2.LEFT if dodge else Vector2.ZERO,[],false,false,dodge)
		if launch < 0 and not b.projectiles.is_empty():
			launch = tick
			power = int(b.projectiles[0].move.power)
		damage_frames += int(before > e.hp)
		for evt in b._seven_events:
			if evt.id == id: seen[evt.phase] = true
		if not b._seven_streams.is_empty(): seen["stream"] = true
	var label := key + "/" + mode
	var landed := mode not in ["substitute","dodge"]
	var loss := initial - int(e.hp)
	check(pp - int(f.pp_left[slot]) == 1 and launch >= 0,label + " one release PP")
	check((loss > 0) == landed and damage_frames == int(landed),label + " actual single damage")
	check(seen.has(&"hit") == landed,label + " impact linked to HP")
	check(seen.has("stream") == (id in [225,595] and landed),label + " beam visual tail")
	if id == 284:
		check(power == (floori(150.0*hp/f.panel[0]) if mode == "low" else 150),label + " snapshot power")
	if id == 225:
		var para := landed and mode != "shield_dust"
		check(e.effects.has("麻痹") == para and seen.has(&"paralysis") == para, label + " confirmed paralysis")
	if id == 595:
		var down := landed and mode != "shield_dust"
		check(int(e.stages.special_attack) == -int(down) and seen.has(&"debuff") == down,label + " true special attack drop")
	if id == 577:
		var heal := maxi(1,roundi(loss*0.75)) if landed and mode not in ["full","heal_block"] else 0
		check(f.hp - hp == heal and seen.has(&"drain") == (heal > 0),label + " actual returned HP")
	b.free()
	await process_frame
	return {"loss":loss}
