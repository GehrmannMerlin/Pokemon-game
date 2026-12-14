extends SceneTree

const Battle = preload("res://scenes/playtest/battle.tscn")
const Roster = preload("res://scripts/playtest/roster.gd")
const KEYS := ["brick_break","cross_chop","double_kick","drain_punch","force_palm","low_sweep","mach_punch"]
var failed := false
var out := ""


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if not args.is_empty():
		out = args[0]
		root.size = Vector2i(896,640)
	_run.call_deferred()


func _run() -> void:
	for key in KEYS:
		await _case(key,"hit")
		if out.is_empty():
			await _case(key,"dodge")
			await _case(key,"diagonal")
	if out.is_empty():
		for label in ["cancel","shift","ko","break"]:
			await _case("double_kick",label)
		await _case("drain_punch","full")
		await _case("low_sweep","floor")
		await _case("double_hit","combo")
		await _case("fury_attack","combo")
		await _case("bullet_seed","combo")
	quit(int(failed))


func _case(key: String,label: String) -> void:
	var b := Battle.instantiate()
	root.add_child(b)
	b.set_physics_process(false)
	b.setup(57,252)
	b.finish_entrance()
	var f = b.player
	var e = b.enemy
	var move := Roster.get_move(key)
	f.moves = f.moves.duplicate()
	f.moves[0] = move
	f.ability_id = 0
	e.ability_id = 0
	f.position = Vector2(355,600)
	e.position = Vector2(1030,600)
	if label=="combo" and key!="bullet_seed": e.position=f.position+Vector2.RIGHT*38
	if label=="diagonal":
		f.position=b.FLOOR.position
		e.position=b.FLOOR.end
	if key=="brick_break": b._screens[1]={"反射壁":500,"光墙":500,"极光幕":500}
	if key=="drain_punch" and label!="full": f.hp-=70
	if label=="ko": e.hp=1
	if label=="break": e.stamina=1
	if label=="floor": e.stages.speed=-6
	b.hit_rng.seed=42
	b.condition_rng.seed=42
	if key=="force_palm":
		for seed_value in 100:
			b.condition_rng.seed=seed_value
			if b.condition_rng.randi_range(1,100)<=30:
				b.condition_rng.seed=seed_value
				break
	var events := []
	var hits := []
	var beats := []
	var start: int = f.hp
	var target_hp: int = e.hp
	var pp: int = f.pp_left[0]
	var ok := true
	var path := out.path_join(key)
	if not out.is_empty(): DirAccess.make_dir_recursive_absolute(path)
	var frame := 0
	for tick in (180 if out.is_empty() else 108):
		var hp: int = e.hp
		var dodge := false
		if label=="dodge" and f.lock_dash_strike_frame==b.frame_number+1: e.dodge_clock=2
		if not hits.is_empty():
			if label=="cancel" and tick==hits[0]+2: b._cancel(f)
			if label=="shift" and tick==hits[0]+6: dodge=true
		b.advance(Vector2.ZERO,false,[0] if tick==10 else [],Vector2.ZERO,[],false,false,dodge)
		if e.hp<hp:
			hits.append(tick)
			if key=="double_kick" and hits.size()==1 and e.hp>0:
				ok = ok and e.hit_retreat_left==0 and not e.hit_retreat_pending
		if b.impact_beat._impact_frame==b.frame_number: beats.append(tick)
		for fx in b.bursts:
			if fx.left==fx.max:
				events.append(fx.kind)
		if not out.is_empty():
			if tick%2==0 or b.impact_beat._impact_frame==b.frame_number:
				await _save_frame(path,frame)
				frame+=1
			while b.impact_beat.step():
				pass
			if b.impact_beat.visible:
				await _save_frame(path,frame)
				frame+=1
				while b.impact_beat.visible: await process_frame
		else:
			while b.impact_beat.step(): pass
		if label=="ko" and e.hp==0: break
	if not beats.is_empty(): ok = ok and b.impact_beat._last_flash_frame == beats.back()+1
	var expected := 0 if label=="dodge" else 1
	if key=="double_kick" and label in ["hit","diagonal","break"]: expected=2
	if label=="combo":
		ok = ok and hits.size()>=2
	else:
		ok = ok and hits.size()==expected and events.count("martial_hit")==expected
		if expected==2 and hits.size()==2: ok = ok and hits[1]-hits[0]==10
	if label in ["cancel","shift","dodge"]: ok = ok and beats.is_empty()
	else: ok = ok and beats.size()==1 and beats==hits.slice(-1)
	ok = ok and f.pp_left[0]==pp-1
	if key=="brick_break": ok = ok and b._screens[1].is_empty()==(expected>0)
	if key=="drain_punch":
		var heal := mini(f.panel[0]-start,roundi((target_hp-e.hp)*0.5))
		ok = ok and f.hp-start==heal and events.count("martial_heal")==int(heal>0)
	if key=="low_sweep": ok = ok and events.count("wind_slow")==int(expected>0 and label!="floor")
	if key=="force_palm": ok = ok and events.count("charged_paralysis")==int(expected>0)
	print(key," ",label," ok=",ok," hits=",hits," flash=",beats," ",events if not ok else [])
	failed = failed or not ok
	b.queue_free()
	await process_frame

func _save_frame(path: String, frame: int) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(path.path_join("%03d.png" % frame))
