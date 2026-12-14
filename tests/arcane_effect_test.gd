extends SceneTree

const Battle = preload("res://scenes/playtest/battle.tscn")
const USERS := {"shadow_ball":[93,0],"focus_blast":[57,3],"power_gem":[53,1],
	"flash_cannon":[81,1],"psychic":[150,3],"aura_sphere":[448,3],
	"energy_ball":[252,2],"hydro_pump":[658,3],"psyshock":[282,1]}
var out := ""
var failed := false



func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if not args.is_empty():
		out = args[0]

		root.size = Vector2i(896,640)
	_run.call_deferred()


func _run() -> void:
	for key in ["shadow_ball","focus_blast","power_gem","flash_cannon","psychic"]:
		await _case(key,key)
		if out.is_empty():
			await _case(key,"diagonal")
			await _case(key,"evade")
			if key!="power_gem":
				await _case(key,"lower")
				await _case(key,"floor")
	await _case("shadow_ball","aura","aura_sphere")
	await _case("focus_blast","energy","energy_ball")
	await _case("flash_cannon","hydro","hydro_pump")
	await _case("psychic","psyshock","psyshock")
	await _case("power_gem","prism","flash_cannon")
	await _case("shadow_ball","drop")
	await _case("focus_blast","shift")
	if out.is_empty():
		await _case("focus_blast","miss")
		await _case("flash_cannon","chase")
	await create_timer(0.25).timeout
	quit(int(failed))


func _case(key: String, label: String, other:="") -> void:
	var b := Battle.instantiate()
	root.add_child(b)
	b.set_physics_process(false)
	var clash := not other.is_empty()
	b.setup(65 if label=="aura" else USERS[key][0],USERS[other][0] if clash else 252)
	b.finish_entrance()
	var f = b.player
	var e = b.enemy
	var slot: int = 1 if label=="aura" else USERS[key][1]
	var ok: bool = f.moves[slot].get("volley_fx")==key
	f.position = Vector2(303,600)
	e.position = Vector2(1430 if clash else 1240,600)
	if label=="diagonal":
		f.position = b.FLOOR.position
		e.position = b.FLOOR.end
	var evade := label in ["shift","evade"]
	if label=="floor": e.stages.special_defense=-6
	if label=="drop": e.position=Vector2(910,600)
	var original: Vector2 = e.position
	b.hit_rng.seed = 1 if label=="miss" else 42
	var lower := label in ["drop","lower","floor"]
	if lower:
		for trial in 200:
			b.hit_rng.seed=trial
			if key=="focus_blast" and b.hit_rng.randi_range(1,100)>70: continue
			if b.hit_rng.randi_range(1,100)<=10:
				b.hit_rng.seed=trial
				break
	elif key=="shadow_ball": b.hit_rng.seed=2
	b.condition_rng.seed = 42
	var shields := 0
	var moved := 0.0
	var start: int = e.hp
	var impacts := 0
	var hits := 0
	var held := 0
	var dodge := false
	var path := out.path_join(label)
	if not out.is_empty(): DirAccess.make_dir_recursive_absolute(path)
	for tick in (260 if clash else 132):
		var shift := false
		if evade and not dodge and not b.projectiles.is_empty():
			shift = b.projectiles[0].position.distance_to(e.position)<188
			dodge = shift
		var hp: int = e.hp
		var move := Vector2.DOWN if shift or label=="chase" else Vector2.ZERO
		b.advance(Vector2.ZERO,false,[slot] if tick==12 else [],move,
			[USERS[other][1]] if clash and tick==15 else [],false,false,shift)
		if not b.projectiles.is_empty(): moved = original.distance_to(e.position)
		if e.hp<hp: hits+=1
		if not b.ranged_clashes.is_empty(): held+=1
		for fx in b.bursts:
			if fx.kind=="special_guard" and fx.left==fx.max: shields+=1
			if fx.kind=="volley_hit" and fx.left==fx.max:
				impacts+=1
				if not clash:
					ok = ok and fx.style==key
		if not out.is_empty() and tick%2==0:
			await process_frame
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(path.path_join("%03d.png" % (tick>>1)))
	var damage: int = start-e.hp
	if clash:
		ok = ok and held>=b.RANGED_CLASH_FRAMES and b.ranged_clashes.is_empty() and (damage>0 or f.hp<f.panel[0])
	else:
		var expected := 0 if evade or label=="miss" else 1
		ok = ok and hits==expected and impacts==expected and b.projectiles.is_empty()
		ok = ok and shields==int(lower and label!="floor")
		if lower: ok=ok and e.stages.special_defense==(-6 if label=="floor" else -1)
	if label=="chase": ok=ok and moved>90
	if evade: ok=ok and dodge
	print(key," ",label," ok=",ok," hits=",hits," impact=",impacts," dmg=",damage," clash=",held," shields=",shields)
	failed = failed or not ok
	b.free()
	await process_frame
