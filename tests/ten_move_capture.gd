extends SceneTree
## Actual battle capture: only drives legal player inputs; never directly calls VFX or forces damage.
## Run under X11 with --fixed-fps 20 --audio-driver Dummy -s tests/ten_move_capture.gd -- --out=/absolute/frames [--only=iron_tail]
const Battle=preload("res://scenes/playtest/battle.tscn")
const Roster=preload("res://scripts/playtest/roster.gd")
const Catalog=preload("res://scripts/save/initial_catalog.gd")
const Learn=preload("res://scripts/save/battle_learnsets.gd")
const Status=preload("res://scripts/playtest/battle_status.gd")
const CASES := [
 [4,"iron_tail",231,9], [389,"iron_head",442,9], [260,"hammer_arm",359,9], [160,"superpower",276,9], [503,"megahorn",224,9],
 [501,"sacred_sword",533,9], [7,"rapid_spin",229,9], [724,"u_turn",369,9], [812,"knock_off",282,9], [816,"ice_shard",420,9]
]
const CAST_AT:=27
const TICKS:=144
var faults:Array[String]=[]
var fast:=false
var only:=""
var out:=""
var scale_capture:=1
func _initialize(): _run.call_deferred()
func ck(test:bool,msg:String):
	if not test:
		faults.append(msg)
		printerr("CAPTURE_ERROR ",msg)
func _run():
	for a in OS.get_cmdline_user_args():
		if a=="--dry":fast=true
		elif a.begins_with("--only="):only=a.trim_prefix("--only=")
		elif a=="--2x":scale_capture=2
		elif a.begins_with("--out="):out=a.trim_prefix("--out=")
	AudioServer.set_bus_mute(0,true)
	root.size=Vector2i(896,640)*scale_capture
	var count:=0
	for c in CASES:
		var owner:int=c[0];var key:String=c[1];var id:int=c[2];var target_id:int=c[3]
		if only!="" and not key in only.split(","):continue
		var loadout:Array[String]=[key]
		var valid:Dictionary=Catalog.validate_loadout(owner,loadout)
		var tm:bool=id==442
		ck((key in Learn.pool_for(owner).tm_locked) if tm else bool(valid.get("ok",false)),key+" learnset validated: "+str(valid))
		if tm:ck(not bool(valid.get("ok",false)),key+" is TM-only; demo is an unsaved battle fixture")
		var b=Battle.instantiate(); root.add_child(b)
		var friends:Array[int]=[owner];var foes:Array[int]=[target_id];var none:Array[int]=[]
		if id==369:friends.append(7)
		var eitems:Dictionary={}
		if id==282:eitems[target_id]="神秘水滴"
		var profs:Array=[{"species_id":owner,"level":100,"moves":{"equipped":loadout}}]
		if id==369:profs.append({"species_id":7,"level":100,"moves":{"equipped":["rapid_spin"]}})
		b.setup_teams(friends,foes,Roster.DEFAULT_NATURE,none,none,{},eitems,profs)
		b.finish_entrance();b.set_physics_process(false)
		var f=b.player;var t=b.enemy
		var origin:=Vector2(500,640);var target:=Vector2(1045,625)
		if id==533:origin=Vector2(785,585);target=origin+Vector2(280,15)
		f.position=origin;t.position=target;f.facing=origin.direction_to(target);t.facing=-f.facing
		b.hit_rng.seed=42;b.condition_rng.seed=422;b.crit_rng.seed=72
		if id==229:
			ck(Status.apply(b,f,"寄生种子",t),"rapid spin real seeded status")
			b._add_hazard(0,"spikes")
		var item_before:String=t.held_item
		if id==282:ck(not item_before.is_empty(),key+" fixture has a real held item")
		b._sync_view();b.hud.refresh()
		var before:int=t.hp;var prev:int=before;var pp:int=f.pp_left[0];var events:Array=[]
		var phases:Array=[];var phase_ticks:Dictionary={};var max_proj:=0;var max_dist:=0.0
		var switch_tick:=-1;var impact:=-1;var area_fraction:=0.0;var captures:=0;var xy:Array=[]
		if not fast:DirAccess.make_dir_recursive_absolute(out+"/"+key)
		for ti in (189 if id==369 else TICKS):
			var drift:=Vector2.ZERO
			if id in [231,442,359,276,224,229,369,282] and ti>=CAST_AT+2 and ti<CAST_AT+19:drift=Vector2.UP*.30
			if not b.impact_beat.step():b.advance(Vector2.ZERO,false,[0] if ti==CAST_AT else [],drift)
			if id==369 and impact>=0 and ti>=impact+12 and switch_tick<0 and b._ten_secondary.has_choice(b):
				if b.switch_player_to_slot(1):switch_tick=ti
			if id==533 and f.pending_cast.has("ten_polygon") and area_fraction==0:
				var ring:PackedVector2Array=f.pending_cast.ten_polygon
				var sum:=0.0
				for j in ring.size():sum+=ring[j].cross(ring[(j+1)%ring.size()])
				area_fraction=absf(sum)*.5/b.FLOOR.get_area()
			for flash:Dictionary in b._ten.flashes:
				var phase:String=str(flash.get("phase",""))
				if phase!="" and not phase in phases:phases.append(phase);phase_ticks[phase]=ti
			max_dist=maxf(max_dist,f.position.distance_to(origin))
			max_proj=maxi(max_proj,b.projectiles.size())
			if t.hp!=prev:
				events.append({"tick":ti,"amount":prev-int(t.hp),"hp":t.hp})
				prev=t.hp
				if impact<0:impact=ti
			if not fast and ti%3==0:
				await process_frame
				await RenderingServer.frame_post_draw
				var a:Vector2=b.world_view.screen_point(f.position,18)
				var z:Vector2=b.world_view.screen_point(t.position,18)
				xy.append([roundi(a.x),roundi(a.y),roundi(z.x),roundi(z.y)])
				var im:=root.get_texture().get_image()
				ck(im!=null and not im.is_empty(),key+" no frame at "+str(ti))
				if im!=null and not im.is_empty():
					var err:=im.save_png("%s/%s/%03d.png" % [out,key,captures])
					ck(err==OK,key+" frame write")
				captures+=1
		var after:int=t.hp;var pp_end:int=f.pp_left[0]
		ck(int(f.move_at(0).get("official_move_id",-1))==id,key+" actual data ID")
		ck(pp-pp_end==1,key+" one PP")
		ck(events.size()==1 and before>after,key+" one true damage event "+str(events))
		if id in [231,442,359,276,224,229,369,282]:ck(max_dist>120,key+" actual actor approach")
		if id==359:ck(f.stages.speed==-1,key+" speed reduction")
		if id==276:ck(f.stages.attack==-1 and f.stages.defense==-1,key+" self stats")
		if id==533:ck(max_dist<1 and area_fraction>=.28 and area_fraction<=.32,key+" stationary real area "+str(area_fraction))
		if id==229:ck(not f.effects.has("寄生种子") and b._hazards[0].is_empty() and f.stages.speed==1,key+" cleared real hazard and seed; speed rose")
		if id==369:ck(switch_tick>=0 and b.player!=f,key+" legal on-hit party switch")
		if id==282:ck(t.held_item=="" and item_before!="",key+" removed held item")
		if id==420:ck(max_proj>0 and max_dist<1,key+" no dash, real projectile")
		print("TEN_CAPTURE_RECEIPT ",JSON.stringify({"key":key,"id":id,"owner":owner,"target":target_id,"tm_fixture":tm,"cast":CAST_AT,"hit":impact,"hp":[before,after],"pp":[pp,pp_end],"hit_events":events,"phase_ticks":phase_ticks,"distance":snappedf(max_dist,.1),"projectiles":max_proj,"area":area_fraction,"switch_tick":switch_tick,"item_before":item_before,"item_after":str(t.held_item),"actor_stages":f.stages,"output_frames":captures,"screen_xy":xy}))
		b.free();count+=1
	print("TEN_CAPTURE_COMPLETE ",count," cases, errors=",faults)
	quit(0 if count>0 and faults.is_empty() else 1)
