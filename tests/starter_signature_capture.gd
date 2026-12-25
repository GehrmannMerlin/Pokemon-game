extends SceneTree
## Deterministic real-battle capture. Move editor validation and actual confirmed HP/PP
## are mandatory; no fake hit, transplant, VFX-only call or forced damage roll.
## godot --write-movie /tmp/starter.avi --fixed-fps 60 -s tests/starter_signature_capture.gd
const Battle=preload("res://scenes/playtest/battle.tscn")
const Roster=preload("res://scripts/playtest/roster.gd")
const Catalog=preload("res://scripts/save/initial_catalog.gd")
const Status=preload("res://scripts/playtest/battle_status.gd")
const CASES := [
 [724,"spirit_shackle",662,3], [727,"darkest_lariat",663,143],
 [730,"sparkling_aria",664,3], [812,"drum_beating",778,9],
 [815,"pyro_ball",780,3], [818,"snipe_shot",745,3]
]
const CAST_AT:=33
const TICKS:=174
var errors:Array[String]=[]
var fast:=false
func _initialize():
	_run.call_deferred()
func check(ok:bool, msg:String):
	if not ok:
		errors.append(msg)
		printerr("CAPTURE_ERROR ",msg)
func _run():
	fast="--dry" in OS.get_cmdline_user_args()
	root.size=Vector2i(896,640)
	var i:=0
	for c in CASES:
		if not fast: await process_frame
		var owner:int=c[0]; var key:String=c[1]; var id:int=c[2]
		var loadout:Array[String]=[key]; var good:Dictionary=Catalog.validate_loadout(owner,loadout)
		check(good.get("ok",false),key+" move editor "+str(good))
		if not good.get("ok",false): break
		var b=Battle.instantiate(); root.add_child(b)
		var friends:Array[int]=[owner]; var enemies:Array[int]=[c[3],260]; var no_abilities:Array[int]=[]
		b.setup_teams(friends,enemies,Roster.DEFAULT_NATURE,no_abilities,no_abilities,{},{},[
			{"species_id":owner,"level":100,"moves":{"equipped":loadout}}])
		b.finish_entrance()
		b.set_physics_process(false)
		var f=b.player; var t=b.enemy
		b.hit_rng.seed=42; b.condition_rng.seed=422
		b.crit_rng.seed=72
		# Reproducible Snipe Shot critical example (uses the real 1/8 rank-one roll).
		if id==745:
			var rr=RandomNumberGenerator.new()
			for s in range(1,256):
				rr.seed=s
				if rr.randi_range(1,8)==1:
					b.crit_rng.seed=s
					break
		var origin:=Vector2(540,618); var target:=Vector2(1230,610)
		match id:
			662: target=Vector2(1180,735)
			663: target=Vector2(1170,712)
			664: origin=Vector2(793,633);target=Vector2(1015,590)
			778: origin=Vector2(550,692);target=Vector2(1230,506)
			780: origin=Vector2(600,670);target=Vector2(1195,555)
			745: origin=Vector2(485,710);target=Vector2(1280,500)
		f.position=origin; t.position=target
		f.facing=origin.direction_to(target); t.facing=-f.facing
		if id==664:
			check(Status.apply(b,t,"灼伤",f),"aria genuine burn setup")
		b._sync_view();b.hud.refresh()
		var old_hp:int=t.hp; var old_pp:int=f.pp_left[0]
		var impact:=-1; var settled:Array[String]=[]
		var damage_events:Array=[]
		var last_hp:int=t.hp; var px={}; var receipt={};var dm:=0.0
		var started:=Engine.get_frames_drawn()
		for ti in TICKS:
			var dir:=Vector2.ZERO
			if id in [662,663] and ti>=15 and ti<76: dir=Vector2.UP*0.65
			if id==662 and ti>100 and ti<131: dir=Vector2.RIGHT*.42
			if not b.impact_beat.step():
				b.advance(Vector2.ZERO,false,[0] if ti==CAST_AT else [],dir)
			var actual_f:Vector2=b.world_view.screen_point(f.position,16)
			var actual_t:Vector2=b.world_view.screen_point(t.position,16)
			for fx in b._signature.flashes:
				if not fx.phase in settled:settled.append(fx.phase)
			if ti==CAST_AT: px.caster=[roundi(actual_f.x),roundi(actual_f.y)]
			if t.hp!=last_hp:
				damage_events.append({"tick":ti,"change":last_hp-int(t.hp),"hp":t.hp})
				last_hp=t.hp
				if impact==-1:
					impact=ti;px.target=[roundi(actual_t.x),roundi(actual_t.y)]
			dm=maxf(dm,origin.distance_to(f.position))
			if not fast: await process_frame
		var dmg:int=old_hp-t.hp
		check(int(f.move_at(0).get("official_move_id",-1))==id,key+" authentic equipped move")
		check(old_pp-int(f.pp_left[0])==1,key+" single PP")
		check(dmg>0 and damage_events.size()==1,key+" single damage event: "+str(damage_events))
		if id==662:check(b._signature.is_bound(b,t) and b.voluntary_switch_block_reason(1)=="spirit_shackle","shackle pins field opponent")
		if id==663:check(dm>100.0 and target.distance_to(t.position)>30,"DD follows walking target")
		if id==664:check(t.major=="" and "cure" in settled,"aria hit relieves burn")
		if id==778:check(t.stages.speed==-1 and "slow" in settled,"drum actual speed reduction")
		if id==745:check("crit" in settled,"snipe actual critical roll")
		receipt={"case":i,"key":key,"official_id":id,"source":owner,"target":c[3],"start_frame":started,"duration_frames":TICKS,
			"cast_tick":CAST_AT,"hit_tick":impact,"post_hp":t.hp,"pre_hp":old_hp,"pre_pp":old_pp,"post_pp":f.pp_left[0],
			"damage_events":damage_events,"phase_receipts":settled,"target_major_end":t.major,"target_speed_end":t.stages.speed,
			"source_distance":roundi(dm),"target_distance":roundi(target.distance_to(t.position)),"px":px}
		print("CAPTURE_RECEIPT ",JSON.stringify(receipt))
		b.free()
		i+=1
	print("CAPTURE_COMPLETE cases=",i," errors=",errors)
	quit(0 if errors.is_empty() and i==CASES.size() else 1)
