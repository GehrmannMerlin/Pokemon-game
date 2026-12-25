extends SceneTree
const B=preload("res://scenes/playtest/battle.tscn")
const R=preload("res://scripts/playtest/roster.gd")
const Learnsets=preload("res://scripts/save/battle_learnsets.gd")
const T=preload("res://scenes/playtest/ten_move_runtime.gd")
const Disk=preload("res://scenes/playtest/bulldoze_area.gd")
const OWNERS={"iron_tail":4,"iron_head":389,"hammer_arm":260,"superpower":160,"megahorn":503,"sacred_sword":501,"rapid_spin":7,"u_turn":724,"knock_off":812,"ice_shard":816}
var checks:=0
var failures:=0
func _initialize():run.call_deferred()
func ck(ok:bool,msg:String)->void:
	checks+=1
	if not ok:failures+=1;printerr("FAIL ",msg)
func fixture(k:String):
	var b=B.instantiate();root.add_child(b);b.set_physics_process(false)
	var id:int=OWNERS[k]
	var us:Array[int]=[id];var enemy:Array[int]=[9];var ab:Array[int]=[]
	b.setup_teams(us,enemy,R.DEFAULT_NATURE,ab,ab,{},{},[{"species_id":id,"uid":"ten-test","level":100,"moves":{"equipped":[k]}}])
	b.finish_entrance();b.player.position=Vector2(430,480);b.enemy.position=Vector2(1020,480)
	if k=="sacred_sword":b.player.position=Disk.FLOOR.get_center();b.enemy.position=b.player.position+Vector2(280,0)
	b.player.facing=Vector2.RIGHT;b.enemy.facing=Vector2.LEFT;b.player.ability_id=0;b.enemy.ability_id=0
	b.hit_rng.seed=72;b.condition_rng.seed=42;b.crit_rng.seed=311
	# Choose an actual hitting accuracy roll; never set accuracy to 100 on test casts.
	for s in 100:
		b.hit_rng.seed=s
		if b.hit_rng.randi_range(1,100)<=60:b.hit_rng.seed=s;break
	return b
func simulate(b,k:String,mode:String="")->Dictionary:
	var source=b.player;var target=b.enemy
	var hp:int=target.hp;var source_at:Vector2=source.position
	var pp:int=source.pp_left[0];var travel:=0.0;var hits:=0;var trace:=false;var shot:=false
	var fixed:=true;var bounds:=PackedVector2Array();var center:=Vector2.ZERO;var cast_tick:=-1;var hit_tick:=-1
	var phases:Array[String]=[];var caster_owned:=true;var same_area:=true;var aim:=Vector2.ZERO;var target_start:Vector2=target.position
	if mode=="guard":b._status_guards[target]={"start":0,"until":9999,"locked_until":9999,"hit":-10,"direction":Vector2.LEFT}
	if mode=="sub":target.substitute_hp=999
	var sub_before:int=target.substitute_hp
	if mode=="far":target.position=source.position+Vector2(630,0)
	if mode=="approach":target.position=source.position+Vector2(425,0)
	if mode=="walk_out":target.position=source.position+Vector2(338,0)
	target_start=target.position
	var enemy_travel:=0.0
	for i in 150:
		while b.impact_beat.step():pass
		var old:int=target.hp
		var shift:bool=mode=="shift" and source.action_slot>=0 and source.windup_left==4
		var motion:=Vector2.DOWN if (k not in ["sacred_sword","ice_shard"] and i<17) or shift else Vector2.ZERO
		if mode=="walk_out" and i<40:motion=Vector2.RIGHT
		if mode=="approach" and i<40:motion=Vector2.LEFT
		var source_input:=Vector2.UP if k=="sacred_sword" and source.action_slot>=0 else Vector2.ZERO
		b.advance(source_input,false,[0] if i==0 else [],motion,[],false,false,shift)
		enemy_travel=maxf(enemy_travel,target_start.distance_to(target.position))
		if source.pending_cast.has("ten_polygon"):
			if cast_tick<0:
				cast_tick=i;center=source.pending_cast.ten_center;bounds=source.pending_cast.ten_polygon;aim=source.pending_cast.ten_direction
				if mode=="height":target.height=260
			fixed=fixed and center==source.pending_cast.ten_center and bounds==source.pending_cast.ten_polygon and aim==source.pending_cast.ten_direction
			caster_owned=caster_owned and source.pending_cast.ten_center.distance_to(source.position)<.001
			if mode=="height":target.height=260
		if not b.projectiles.is_empty():shot=true
		travel=maxf(travel,source.position.distance_to(source_at))
		trace=trace or source.pending_cast.get("signature_trace",PackedVector2Array()).size()>=3
		if old>target.hp:hits+=1;hit_tick=i
		for e in b._ten.flashes:
			if e.start==b.frame_number:
				phases.append(e.phase)
				if e.id==533 and e.phase=="after":
					same_area=same_area and e.point.distance_to(source.position)<.001 and e.polygon==T.footprint(e.point)
	return {"damage":hp-target.hp,"hits":hits,"pp":pp-source.pp_left[0],"travel":travel,"trace":trace,"shot":shot,
		"fixed":fixed,"polygon":bounds.size(),"cast_tick":cast_tick,"hit_tick":hit_tick,"phases":phases,"sub_loss":sub_before-target.substitute_hp,
		"caster_owned":caster_owned,"same_area":same_area,"enemy_travel":enemy_travel}
func area(poly:PackedVector2Array)->float:
	var a:=0.
	for i in poly.size():a+=poly[i].cross(poly[(i+1)%poly.size()])
	return absf(a)*.5
func run()->void:
	for loc in [Disk.FLOOR.get_center(),Disk.FLOOR.position,Disk.FLOOR.end, Vector2(Disk.FLOOR.position.x,Disk.FLOOR.get_center().y)]:
		var ratio:=area(T.footprint(loc))/Disk.FLOOR.get_area()
		ck(ratio>.295 and ratio<.305,"area at %s: %.6f"%[loc,ratio])
		print("FOOTPRINT ",loc," fraction=",ratio)
	for k:String in OWNERS:
		var b=fixture(k)
		var pool:Dictionary=Learnsets.pool_for(OWNERS[k])
		ck(k in pool.free or k in pool.tm_locked,k+" official learnset incl. valid TM holders")
		ck(b.player.moves[0].get("official_move_id",-1)==R.get_move(k).official_move_id,k+" path equips actual move")
		var v:=simulate(b,k)
		print(k," ",v," stages=",b.player.stages)
		ck(v.damage>0 and v.hits==1 and v.pp==1,k+" actual damage once/one PP")
		ck("hit" in v.phases,k+" real receipt art")
		if k=="sacred_sword":ck(v.travel<.1 and v.fixed and v.caster_owned and v.same_area and v.polygon>12 and v.hit_tick-v.cast_tick>=45,k+" caster-centred area, no movement despite input, readable cast")
		elif k=="ice_shard":ck(v.shot and v.travel<.1,k+" own projectile, no rush")
		else:ck(v.travel>400 and v.trace,k+" corrects onto moving target")
		if k=="hammer_arm":ck(b.player.stages.speed==-1,"hammer self speed")
		if k=="superpower":ck(b.player.stages.attack==-1 and b.player.stages.defense==-1,"superpower self costs")
		if k=="rapid_spin":ck(b.player.stages.speed==1,"spin speed")
		b.free()
	for mode in ["guard","walk_out","height","shift","far","approach"]:
		var b=fixture("sacred_sword");var v:=simulate(b,"sacred_sword",mode)
		print("SACRED CASE ",mode," ",v)
		ck(v.caster_owned and v.same_area and v.fixed and v.pp==1,"sword caster-owned fixed outline and one PP "+mode)
		if mode=="approach":
			ck(v.damage>0 and v.hits==1 and "hit" in v.phases and v.enemy_travel>50,"moving enemy enters true area")
		else:
			ck(v.damage==0 and v.hits==0 and not "hit" in v.phases,"sword avoided "+mode)
		if mode=="walk_out":ck(v.enemy_travel>50,"moving enemy really exits area")
		b.free()
	for k in ["hammer_arm","superpower"]:
		var b=fixture(k);var v:=simulate(b,k,"sub")
		ck(v.sub_loss>0 and v.damage==0 and b.player.stages["speed" if k=="hammer_arm" else "attack"]==-1,k+" substitute still triggers real cost");b.free()
	var normal=fixture("sacred_sword")
	var neutral:=simulate(normal,"sacred_sword")
	normal.free()
	for n in [-6,6]:
		var b=fixture("sacred_sword")
		b.enemy.stages.defense=n;b.enemy.stages.evasion=n
		var v:=simulate(b,"sacred_sword")
		ck(v.damage==neutral.damage and v.hits==1,"sword ignores target stage "+str(n))
		b.free()
	var precision=fixture("sacred_sword")
	precision.player.stages.accuracy=-6;precision.enemy.stages.evasion=-6
	var failed_accuracy:=false
	for s in 50:
		precision.hit_rng.seed=s
		var h={"source":precision.player,"target":precision.enemy,"move":R.get_move("sacred_sword"),"cast":{}}
		if not precision._passes_accuracy(h):failed_accuracy=true;break
	ck(failed_accuracy,"sword still respects caster accuracy")
	precision.free()
	for k in ["iron_tail","iron_head"]:
		var phase:="drop_def" if k=="iron_tail" else "stagger"
		var saw:=false
		for seed_value in 22:
			var b=fixture(k)
			b.hit_rng.seed=seed_value;b.condition_rng.seed=seed_value
			var v:=simulate(b,k)
			saw=phase in v.phases
			if k=="iron_tail":ck(saw==(b.enemy.stages.defense<0),"drop event iff stat actually falls")
			if saw:ck(v.hits==1,"one impact even with a secondary")
			b.free()
			if saw:break
		ck(saw,k+" verified native secondary effect and corresponding event")
	print("TEN RUNTIME checks=",checks," failures=",failures);quit(1 if failures else 0)
