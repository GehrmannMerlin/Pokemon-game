extends SceneTree
const B=preload("res://scenes/playtest/battle.tscn")
const R=preload("res://scripts/playtest/roster.gd")
const C=preload("res://scripts/save/initial_catalog.gd")
const LS=preload("res://scripts/save/battle_learnsets.gd")
const Wall=preload("res://scenes/playtest/frenzy_enclosure_runtime.gd")
var checks:=0
var failures:=0
func _initialize()->void:run.call_deferred()
func ck(ok:bool,msg:String)->void:
	checks+=1
	if not ok:failures+=1;printerr("FAIL ",msg)
func battle(foe_id:int=260,foe_move:String="water_gun"):
	var b=B.instantiate()
	root.add_child(b);b.set_physics_process(false)
	var us:Array[int]=[3,9];var them:Array[int]=[foe_id,9];var ab:Array[int]=[]
	var p:Array[String]=["tackle","growl"];var z:Array[String]=[foe_move]
	ck(C.validate_loadout(3,p).ok and (C.validate_loadout(foe_id,z).ok or LS.pool_for(foe_id).tm_locked.has(foe_move)),"legal free or isolated compatible TM fixture "+str(foe_id)+foe_move)
	b.setup_teams(us,them,R.DEFAULT_NATURE,ab,ab,{},{},[{"species_id":3,"uid":"plant-tm-test","level":100,"moves":{"equipped":p}}])
	b.finish_entrance()
	b.enemy.moves[0]=R.get_move(foe_move).duplicate(true);b.enemy.reset_pp()
	# Isolated TM fixture only. Production catalog is deliberately not unlocked.
	b.player.moves[0]=R.get_move("frenzy_plant").duplicate(true);b.player.reset_pp()
	b.player.position=Vector2(470,650);b.enemy.position=Vector2(1100,650)
	b.player.facing=Vector2.RIGHT;b.enemy.facing=Vector2.LEFT
	b.player.ability_id=0;b.enemy.ability_id=0
	b.crit_rng.seed=311;b.condition_rng.seed=42
	for i in 100:
		b.hit_rng.seed=i
		if b.hit_rng.randi_range(1,100)<70:b.hit_rng.seed=i;break
	return b
func tick(b,ours:Array=[],theirs:Array=[],d:=Vector2.ZERO,shift:=false,jump:=false)->void:
	while b.impact_beat.step():pass
	b.advance(Vector2.ZERO,false,ours,d,theirs,jump,false,shift)
func plant(b)->Dictionary:
	tick(b,[0])
	for i in 100:
		tick(b)
		if not b._frenzy.rings.is_empty():return b._frenzy.rings[0]
	return {}
func shut(b,r:Dictionary)->bool:
	for i in 80:
		tick(b)
		if r.closed:return true
		if b._frenzy.rings.is_empty():break
	return false
func settle(b,r:Dictionary,steps:int=350)->Dictionary:
	var n:=0;var hp:int=b.enemy.hp;var source_hp:int=b.player.hp;var hp_lost:=0
	for i in steps:
		var prior:int=b.enemy.hp
		tick(b)
		if b.enemy.hp<prior:n+=1;hp_lost+=prior-b.enemy.hp
		if b._frenzy.rings.is_empty():break
	return {"count":n,"hp_lost":hp_lost,"delta":hp-b.enemy.hp,"source_delta":source_hp-b.player.hp,"gone":b._frenzy.rings.is_empty()}
func count_fx(b,phase:String,skill:=false)->int:
	var n:=0
	for e in b._frenzy.flashes:
		if e.phase==phase and (not skill or e.skill):n+=1
	return n
func counter(rival:int,move:String,expected:int,mode:String="")->void:
	var b=battle(rival,move)
	var a=b.player;var z=b.enemy;var hp:int=z.hp;var ap:int=a.hp;var ep:int=z.pp_left[0]
	var r:=plant(b)
	ck(not r.is_empty() and shut(b,r),move+" closed")
	var hold:=0;var winner:=-9;var ages:Array[int]=[];var n:=0;var source_n:=0;var no_early:=true
	var ended:=false;var resumed:=false;var same_shot:=false;var guard_installed:=false;var swapped:=false
	var held_shot:Dictionary={}
	var replacement_hp:=-1
	var origin_frame:int=r.release_frame
	var no_linear:=true
	var first_resume_frame:=-1;var source_hit_frame:=-1
	var old_ice;var old_muzzle:=Vector2.ZERO;var old_travel:=0.0;var ice_continuous:=false
	for i in 420:
		var prior:int=z.hp;var source_prior:int=a.hp
		tick(b,[],[0] if i==0 else [])
		for shot in b.projectiles:
			no_linear=no_linear and int(shot.move.official_move_id)!=338
			if shot.get("frenzy_resumed",false):
				resumed=true
				same_shot=same_shot or (is_same(held_shot,shot) and shot.source==z and shot.target==a)
				if first_resume_frame<0:first_resume_frame=b.frame_number
				if shot.has("ice_effect") and old_ice!=null:
					ice_continuous=ice_continuous or (shot.ice_effect==old_ice and not old_ice._joined_clash and old_ice._muzzle==old_muzzle and old_ice.travel>=old_travel)
		if not b.ranged_clashes.is_empty():
			var c:Dictionary=b.ranged_clashes[0]
			hold+=1;winner=c.winner;ages.append(r.age)
			held_shot=c.first
			if c.first.has("ice_effect") and old_ice==null:
				old_ice=c.first.ice_effect;old_muzzle=old_ice._muzzle;old_travel=old_ice.travel
			no_early=no_early and c.has("frenzy_ring") and c.first.source==z and z.hp==hp and a.hp==ap
		if z.hp<prior:n+=1
		if a.hp<source_prior:
			source_n+=1;source_hit_frame=b.frame_number
		if b._frenzy.rings.is_empty():
			ended=true
			if expected!=0:break
			if resumed and mode=="swap" and not swapped:
				swapped=true;b._begin_swap(0,1);b._trainer_entrance.swaps[0].forced=true
			if resumed and mode=="protect" and not guard_installed:
				guard_installed=true;b._status_guards[a]={"start":0,"until":2000,"locked_until":2000,"hit":-10,"direction":Vector2.RIGHT}
			if b.player!=a and replacement_hp<0:replacement_hp=b.player.hp
			if not swapped and first_resume_frame>=0 and b.frame_number-first_resume_frame>48:break
	ck(hold==150 and winner==expected and ages.size()==150 and ages[0]==ages[-1] and no_early,move+" true frozen-ring native clash")
	ck(ended and a.pp_left[0]==4 and z.pp_left[0]==ep-1 and no_linear,move+" one PP each/no linear roots")
	if expected==0:
		ck(resumed and same_shot and z.hp==hp and n==0,move+" winner resumes same real shot/cast and leaves tree target unharmed "+mode)
		if mode=="swap":
			ck(swapped and b.player!=a and a.hp==ap and replacement_hp>0 and b.player.hp==replacement_hp,move+" forced original target departure prevents retarget")
		elif mode=="protect":
			ck(guard_installed and a.hp==ap and source_n==0,move+" native Protect blocks winning follow-up")
		else:
			ck(a.hp<ap and source_n==1 and source_hit_frame>first_resume_frame,move+" winner travels onward and actually hits original caster once")
	else:
		ck(a.hp==ap and z.hp<hp and n==1 and not resumed,move+" losing attack ends, tree whip finishes with only one hit")
	if move=="ice_beam":ck(ice_continuous,"winning ice beam retains original live path and muzzle")
	if not swapped:ck(a.recharge_left==maxi(0,600-int(b.frame_number-origin_frame)),move+" concurrent recharge")
	print("COUNTER ",move," ",mode," winner=",winner," hold=",hold," plant_dmg=",hp-z.hp," rival_dmg=",ap-a.hp," hits=",n,"/",source_n," resume=",resumed)
	b.free()
func run()->void:
	ck(LS.pool_for(3).tm_locked.has("frenzy_plant") and C.validate_loadout(3,["frenzy_plant"]).code=="not_free","production TM unchanged")
	var move:=R.get_move("frenzy_plant")
	ck(move.kind=="ground" and move.frenzy_enclosure and move.power==150 and move.accuracy==90 and move.pp==5 and move.recharge_frames==600,"V2 official data")
	var b=battle()
	var r:=plant(b)
	ck(not r.is_empty() and b.projectiles.is_empty() and not r.closed and b.player.pp_left[0]==4 and b.player.recharge_left==600,"paid ring and no projectile")
	ck(not b._frenzy.move_allowed(b.player,move),"caster cannot create nested rings")
	ck(shut(b,r),"close on actual selected target")
	ck(b.voluntary_switch_block_reason(1)=="frenzy_enclosure","wall forbids voluntary withdrawal")
	var hold_ok:=true
	var hp:int=b.enemy.hp
	for i in 75:
		tick(b,[],[],Vector2.RIGHT,i==18)
		hold_ok=hold_ok and b.enemy.position.distance_to(r.center)<=float(r.inner)+0.2
	ck(hold_ok and b.enemy.hp==hp,"walking + Shift within real dimensions; no early damage")
	var s:=settle(b,r)
	ck(s.gone and s.count==1 and s.hp_lost==s.delta and s.delta>0 and count_fx(b,"hit")==1,"one native final hit after containment")
	ck(b.voluntary_switch_block_reason(1)!="frenzy_enclosure","released trap")
	b.free()
	# A true attacking leaf blade uses real soft-lock movement, wall bounce and PP.
	b=battle(254,"leaf_blade");r=plant(b);ck(shut(b,r),"dash fixture closed")
	hp=b.enemy.hp;var initial:int=b.player.hp;var p0:int=b.enemy.pp_left[0]
	var seen:=false;var bounced:=false
	for i in 87:
		tick(b,[],[0] if i==0 else [],Vector2.LEFT if i>15 else Vector2.ZERO)
		if count_fx(b,"block",true)>0:
			seen=true
			bounced=bounced or b.enemy.position.distance_to(r.center)<=float(r.inner)-20
	ck(seen and bounced and b.player.hp==initial and b.enemy.pp_left[0]==p0-1,"real Leaf Blade hits wall, rebounds, one PP, no false HP")
	s=settle(b,r);ck(s.count==1 and b.enemy.hp<hp,"one true final after blocked dash");b.free()
	# Telegraphed circle can be escaped before closure.
	b=battle(254,"leaf_blade");r=plant(b);hp=b.enemy.hp
	for i in 180:
		tick(b,[],[],Vector2.RIGHT,false,i==0)
		if i in [0,10,20,28,29]:print("ESCAPE age=",r.age," d=",b.enemy.position.distance_to(r.center)," height=",b.enemy.height)
	ck(b.enemy.hp==hp and b._frenzy.rings.is_empty() and b.player.pp_left[0]==4,"escape before closing keeps PP/recharge, no teleport pull")
	b.free()
	# Protect/Shift/accuracy and height use ordinary damage pipeline.
	b=battle();r=plant(b);ck(shut(b,r),"Shift fixture closed")
	hp=b.enemy.hp
	while int(r.age)<Wall.TOTAL-3:tick(b)
	tick(b,[],[],Vector2.LEFT,true)
	for i in 10:tick(b)
	ck(b.enemy.hp==hp and count_fx(b,"hit")==0 and b._frenzy.rings.is_empty(),"real last-frame Shift avoids actual final hit")
	b.free()
	b=battle();r=plant(b);ck(shut(b,r),"forced withdrawal fixture closed")
	hp=b.enemy.hp;var old=b.enemy
	b._begin_swap(1,1);b._trainer_entrance.swaps[1].forced=true
	for i in 190:tick(b)
	ck(b.enemy!=old and old.hp==hp and b._frenzy.rings.is_empty() and b.ranged_clashes.is_empty(),"forced withdrawal clears ring and no retarget")
	b.free()
	# Exact circular sweep including diagonal overrun and tangent, arena corner.
	ck(is_equal_approx(Wall.exit_fraction(Vector2.ZERO,Vector2(264,0),Vector2.ZERO,132),0.5),"swept exit radial")
	ck(Wall.exit_fraction(Vector2(132,0),Vector2(132,50),Vector2.ZERO,132)<0.001,"swept tangent exit")
	b=battle();b.enemy.position=b.FLOOR.position+Vector2(3,3);r=plant(b);ck(shut(b,r),"edge ring closes on original target")
	var fake_shot={"source":b.enemy,"move":R.get_move("water_gun"),"position":b.enemy.position}
	var p:Dictionary={"shot":fake_shot,"frenzy_route":r,"next":b.enemy.position-Vector2(45,45)}
	var contact:Dictionary=b._frenzy.plan_contact(b,p)
	ck(not contact.is_empty() and Vector2(contact.position).distance_to(b.FLOOR.position)<2.0 and contact.time<1,"corner clipped wall first physical contact")
	# Native tie requires same type, power, release frame, speed. The actual
	# post-closure attack cannot normally share the earlier release frame.
	# Check true native tie rule in isolated metadata fixture, not fake HP.
	var x={"move":move,"release_frame":22,"source_speed":55}
	ck(b._clash_winner(x,x.duplicate())==-1,"native equal comparison ties")
	b.free()
	counter(6,"flamethrower",0)
	counter(260,"water_gun",1)
	counter(6,"flamethrower",0,"protect")
	counter(6,"flamethrower",0,"swap")
	counter(9,"ice_beam",0)
	counter(260,"surf",1)
	print("FRENZY ENCLOSURE: ",checks," checks; ",failures," failures")
	quit(1 if failures else 0)
