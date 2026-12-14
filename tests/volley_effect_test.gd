extends SceneTree

const Battle = preload("res://scenes/playtest/battle.tscn")
const USERS := {"ember":[4,0],"heat_wave":[6,2],"brine":[131,2],"bubble_beam":[116,2],
	"bullet_seed":[43,3],"razor_leaf":[470,3],"hurricane":[18,1]}
var out := ""
var storms_only := false
var failed := false
var brine_damage := 0


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if not args.is_empty():
		out = args[0]
		storms_only = args.has("--storms")
		root.size = Vector2i(896,640)
	_run.call_deferred()


func _run() -> void:
	for key in USERS:
		if storms_only and key not in ["heat_wave","hurricane"]: continue
		await _case(key,key)
		if out.is_empty():
			await _case(key,"diagonal")
	if not storms_only: await _case("brine","strong")
	await _case("hurricane","rain")
	await _case("heat_wave","steam","bubble_beam")
	if not storms_only: await _case("razor_leaf","leaves","bullet_seed")
	await _case("hurricane","shift")
	if out.is_empty():
		await _case("hurricane","miss")
	await create_timer(0.25).timeout
	quit(int(failed))


func _case(key: String, label: String, other:="") -> void:
	var b := Battle.instantiate()
	root.add_child(b)
	b.set_physics_process(false)
	var clash := not other.is_empty()
	b.setup(USERS[key][0],USERS[other][0] if clash else 252)
	b.finish_entrance()
	var f = b.player
	var e = b.enemy
	var slot: int = USERS[key][1]
	var ok: bool = f.moves[slot].get("volley_fx")==key
	f.position = Vector2(303,600)
	e.position = Vector2(1430 if clash else 1240,600)
	if label=="diagonal":
		f.position = b.FLOOR.position
		e.position = b.FLOOR.end
	if label=="strong": e.hp = floori(e.panel[0]/2.0)
	if label=="rain": b.weather.start("rain",b.frame_number)
	b.hit_rng.seed = 1 if label in ["miss","rain"] else 42
	b.condition_rng.seed = 6 if label in ["ember","heat_wave"] else 42
	if label=="bubble_beam": b.hit_rng.seed = 6
	var status_seen := false
	var start: int = e.hp
	var impacts := 0
	var hits := 0
	var held := 0
	var dodge := false
	var path := out.path_join(label)
	if not out.is_empty(): DirAccess.make_dir_recursive_absolute(path)
	for tick in (260 if clash else 132):
		var shift := false
		if label=="shift" and not dodge and not b.projectiles.is_empty():
			shift = b.projectiles[0].position.distance_to(e.position)<188
			dodge = shift
		var hp: int = e.hp
		if key=="bullet_seed" and f.windup_left==1: seed(1)
		b.advance(Vector2.ZERO,false,[slot] if tick==12 else [],Vector2.DOWN if shift else Vector2.ZERO,
			[USERS[other][1]] if clash and tick==15 else [],false,false,shift)
		if e.hp<hp: hits+=1
		if not b.ranged_clashes.is_empty(): held+=1
		for fx in b.bursts:
			if fx.kind in ["burn_flare","bubble_slow"]: status_seen=true
			if fx.kind=="volley_hit" and fx.left==fx.max:
				impacts+=1
				if not clash:
					ok = ok and fx.style==key and fx.strong==(label=="strong")
					if label=="rain": ok = ok and fx.weather=="rain"
		if not out.is_empty() and tick%2==0:
			await process_frame
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(path.path_join("%03d.png" % (tick>>1)))
	var damage: int = start-e.hp
	if clash:
		ok = ok and held>=b.RANGED_CLASH_FRAMES and b.ranged_clashes.is_empty() and impacts>0
	else:
		var expected := 0 if label in ["shift","miss"] else (5 if key=="bullet_seed" else 1)
		ok = ok and hits==expected and impacts==expected and b.projectiles.is_empty()
	if label=="brine": brine_damage=damage
	if label=="strong": ok = ok and damage>1.7*brine_damage
	if label=="shift": ok = ok and dodge
	if label in ["ember","heat_wave","bubble_beam"]: ok = ok and status_seen
	if label=="diagonal": ok = ok and not status_seen
	print(key," ",label," ok=",ok," hits=",hits," impacts=",impacts," damage=",damage," clash=",held)
	failed = failed or not ok
	b.free()
	await process_frame
