extends SceneTree
## Actual gameplay only; no manual damage, VFX calls, moved target mid-cast, nor state editing.
const Battle=preload("res://scenes/playtest/battle.tscn")
const Roster=preload("res://scripts/playtest/roster.gd")
const Catalog=preload("res://scripts/save/initial_catalog.gd")
const CAST_AT:=24
const TICKS:=150
var faults:Array[String]=[]
var dry:=false
var out:=""
var only:=""
func _initialize():_run.call_deferred()
func ck(ok:bool,msg:String):
	if not ok:
		faults.append(msg);printerr("SWORD_CAPTURE_FAIL ",msg)
func _run():
	for a in OS.get_cmdline_user_args():
		if a=="--dry":dry=true
		elif a.begins_with("--out="):out=a.trim_prefix("--out=")
		elif a.begins_with("--only="):only=a.trim_prefix("--only=")
	AudioServer.set_bus_mute(0,true)
	root.size=Vector2i(896,640)
	var cases:=0
	for mode in ["inside","outside"]:
		if only!="" and only!=mode:continue
		var loadout:Array[String]=["sacred_sword"]
		var validation:Dictionary=Catalog.validate_loadout(501,loadout)
		ck(bool(validation.get("ok",false)),"eligible 水水獭 learns Sacred Sword")
		var us:Array[int]=[501];var foes:Array[int]=[9];var abilities:Array[int]=[]
		var b=Battle.instantiate();root.add_child(b)
		b.setup_teams(us,foes,Roster.DEFAULT_NATURE,abilities,abilities,{},{},[{"species_id":501,"level":100,"moves":{"equipped":loadout}}])
		b.finish_entrance();b.set_physics_process(false)
		var f=b.player;var e=b.enemy
		var origin:=Vector2(785,585)
		var target:=origin+Vector2(280 if mode=="inside" else 630,15)
		f.position=origin;e.position=target;f.facing=origin.direction_to(target);e.facing=-f.facing
		b.hit_rng.seed=42;b.crit_rng.seed=72;b.condition_rng.seed=422
		b._sync_view();b.hud.refresh()
		var old_hp:int=e.hp;var hp:int=old_hp;var old_pp:int=f.pp_left[0];var pp:int=old_pp
		var damage:Array=[];var phase_ticks:Dictionary={};var samples:Array=[];var move_dist:=0.0;var polygon:=PackedVector2Array()
		var area:=0.0;var center:=Vector2(99999,99999);var ring_fixed:=true;var fit:=false
		var max_proj:=0;var frames:=0;var hit_tick:=-1
		if not dry:DirAccess.make_dir_recursive_absolute(out+"/"+mode)
		for ti in TICKS:
			if not b.impact_beat.step():b.advance(Vector2.ZERO,false,[0] if ti==CAST_AT else [],Vector2.ZERO)
			move_dist=maxf(move_dist,origin.distance_to(f.position))
			max_proj=maxi(max_proj,b.projectiles.size())
			if f.pending_cast.has("ten_polygon"):
				var ring:PackedVector2Array=f.pending_cast.ten_polygon
				var c:Vector2=f.pending_cast.ten_center
				if polygon.is_empty():
					polygon=ring.duplicate();center=c
					var s:=0.0
					for j in ring.size():s+=ring[j].cross(ring[(j+1)%ring.size()])
					area=absf(s)*.5/b.FLOOR.get_area()
					fit=Geometry2D.is_point_in_polygon(target,polygon)
				else:ring_fixed=ring_fixed and ring==polygon and center==c
			for ev:Dictionary in b._ten.flashes:
				var a:String=str(ev.get("phase",""))
				if a!="" and not phase_ticks.has(a):phase_ticks[a]=ti
			if int(e.hp)!=hp:
				damage.append({"tick":ti,"amount":hp-int(e.hp),"hp":e.hp});hp=e.hp
				if hit_tick<0:hit_tick=ti
			if not dry and ti%3==0:
				await process_frame
				await RenderingServer.frame_post_draw
				var a:Vector2=b.world_view.screen_point(f.position,18)
				var z:Vector2=b.world_view.screen_point(e.position,18)
				var mid:Vector2=b.world_view.screen_point(center if not polygon.is_empty() else origin,1.5)
				samples.append({"ti":ti,"caster":[roundi(a.x),roundi(a.y)],"target":[roundi(z.x),roundi(z.y)],"center":[roundi(mid.x),roundi(mid.y)],"pp":f.pp_left[0],"hp":e.hp})
				var image:=root.get_texture().get_image()
				var err:=image.save_png("%s/%s/%03d.png"%[out,mode,frames]);ck(err==OK,mode+" png")
				frames+=1
		pp=f.pp_left[0]
		ck(int(f.move_at(0).get("official_move_id",-1))==533,mode+" actual move")
		ck(old_pp-pp==1,mode+" one native PP")
		ck(center.distance_to(origin)<.01,mode+" caster-centered circle")
		ck(area>.295 and area<.305,mode+" 30% true polygon")
		ck(ring_fixed,mode+" cast polygon stable")
		ck(move_dist<.01 and max_proj==0,mode+" no dash or projectile")
		ck("after" in phase_ticks,mode+" real cast completion")
		if mode=="inside":
			ck(fit and damage.size()==1 and old_hp>hp and "hit" in phase_ticks,mode+" one actual hit")
		else:
			ck(not fit and damage.is_empty() and old_hp==hp and not "hit" in phase_ticks,mode+" outside circle no HP or hit")
		print("SWORD_CAPTURE_RECEIPT ",JSON.stringify({"mode":mode,"owner":501,"target":9,"area":area,"center":[center.x,center.y],"caster":[origin.x,origin.y],"enemy_initial":[target.x,target.y],"distance":origin.distance_to(target),"target_in_polygon":fit,"radius":center.distance_to(polygon[0]) if not polygon.is_empty() else 0.0,"circle_unchanged":ring_fixed,"caster_distance":move_dist,"projectiles":max_proj,"cast_tick":CAST_AT,"hit_tick":hit_tick,"phase_ticks":phase_ticks,"hp":[old_hp,hp],"pp":[old_pp,pp],"hit_events":damage,"frames":frames,"samples":samples}))
		b.free();cases+=1
	print("SWORD_CAPTURE_COMPLETE ",cases," cases errors=",faults)
	quit(0 if cases>0 and faults.is_empty() else 1)
