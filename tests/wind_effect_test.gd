extends SceneTree

const Battle = preload("res://scenes/playtest/battle.tscn")
const USERS := {"gust":[16,1],"twister":[147,1],"icy_wind":[128,1],"air_slash":[17,1],
	"hurricane":[18,1],"heat_wave":[6,2],"air_cutter":[6,1]}
var out := ""
var failed := false



func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if not args.is_empty():
		out = args[0]

		root.size = Vector2i(896,640)
	_run.call_deferred()


func _run() -> void:
	for key in ["gust","twister","icy_wind","air_slash"]:
		await _case(key,key)
		if out.is_empty():
			await _case(key,"diagonal")
			await _case(key,"evade")
	await _case("twister","cyclones","hurricane")
	await _case("icy_wind","steam","heat_wave")
	await _case("air_slash","blades","air_cutter")
	await _case("gust","chase")
	await _case("icy_wind","slow")
	await _case("air_slash","shift")
	if out.is_empty():
		await _case("icy_wind","air")
		await _case("icy_wind","floor")
		await _case("air_slash","miss")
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
	var evade := label in ["shift","evade"]
	if label=="floor": e.stages.speed=-6
	if label=="slow": e.position=Vector2(889,600)
	if label=="chase":
		f.position=Vector2(250,745)
		e.position=Vector2(1450,728)
	var original: Vector2 = e.position
	b.hit_rng.seed = 1 if label=="miss" else 42
	b.condition_rng.seed = 6 if label in ["twister","air_slash"] else 1
	var slowed := false
	var flinched := false
	var frost := false
	var air_mark := false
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
		var move := Vector2.DOWN if shift else Vector2.ZERO
		if label=="chase" and tick<65: move=Vector2.UP
		if label=="slow" and tick>=38: move=Vector2.LEFT
		b.advance(Vector2.ZERO,label=="air" and tick==2,[slot] if tick==12 else [],move,
			[USERS[other][1]] if clash and tick==15 else [],false,false,shift)
		if not b.projectiles.is_empty():
			moved = original.distance_to(e.position)
			if b.projectiles[0].height>18: air_mark=true
		if e.hp<hp: hits+=1
		if not b.ranged_clashes.is_empty(): held+=1
		for fx in b.bursts:
			if fx.kind=="wind_slow": slowed=true
			if fx.kind=="fang_flinch": flinched=true
			if fx.kind=="wind_frost":
				frost=true
				if label=="air" and fx.left==fx.max and not b.projectiles.is_empty() and b.projectiles[0].height>18: ok=false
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
		ok = ok and slowed==(key=="icy_wind" and expected==1 and label!="floor")
		ok = ok and flinched==(label in ["twister","air_slash"])
	if label=="air": ok=ok and air_mark
	if label=="chase": ok=ok and moved>90
	if label=="slow": ok=ok and frost and e.stages.speed==-1
	if evade: ok=ok and dodge
	print(key," ",label," ok=",ok," hits=",hits," impact=",impacts," dmg=",damage," clash=",held," slow=",slowed," flinch=",flinched," frost=",frost," motion=",moved)
	failed = failed or not ok
	b.free()
	await process_frame
