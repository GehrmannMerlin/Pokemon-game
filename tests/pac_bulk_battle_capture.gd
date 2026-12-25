extends SceneTree
## Representative actual player-input battles across bulk adapter contact, projectile,
## mixed damage/status, self/target status, and field hazard routes. No direct VFX calls.
const Battle=preload("res://scenes/playtest/battle.tscn")
const Roster=preload("res://scripts/playtest/roster.gd")
const Learn=preload("res://scripts/save/battle_learnsets.gd")
const Catalog=preload("res://scripts/save/initial_catalog.gd")
const Defs=preload("res://scripts/playtest/pac_bulk_defs.gd")
const CASES:=[
	["facade",390,"contact"],["smog",92,"mixed_projectile"],["growl",1,"target_stage"],
	["taunt",390,"target_ailment"],["spikes",658,"field"],["acid_armor",316,"self"],
	["absorb",114,"projectile"],["defense_curl",143,"cast_only"],["charm",25,"mapped_target_stage"],
	["electro_ball",25,"mapped_projectile"],["triple_kick",237,"multi_contact"],
]
const TARGET:=9
const CAST_AT:=15
var errors:Array[String]=[]
var checks:=0
var dry:=false
var out:=""
var only:=""
var stride:=3
var miss_test:=false
func _initialize()->void:
	_run.call_deferred()
func ck(ok:bool,label:String)->void:
	checks+=1
	if not ok:
		errors.append(label)
		printerr("PAC_BULK_BATTLE_FAIL ",label)
func _run()->void:
	for arg in OS.get_cmdline_user_args():
		if arg=="--dry":dry=true
		elif arg=="--miss-test":miss_test=true
		elif arg.begins_with("--only="):only=arg.trim_prefix("--only=")
		elif arg.begins_with("--out="):out=arg.trim_prefix("--out=")
		elif arg.begins_with("--stride="):stride=maxi(1,int(arg.trim_prefix("--stride=")))
	AudioServer.set_bus_mute(0,true)
	root.size=Vector2i(896,640)
	var count:=0
	var cases:Array=CASES.duplicate(true)
	if miss_test:cases=[["smog",92,"miss"]]
	for c in cases:
		var key:String=c[0]
		var owner:int=c[1]
		var route:String=c[2]
		if not only.is_empty() and not key in only.split(","):continue
		var spec:Dictionary=Defs.spec(key)
		ck(not spec.is_empty(),key+" mapped in exact runtime manifest")
		if spec.is_empty():continue
		var legal:bool=Roster.selectable(owner) and Learn.classification_for(owner,key)=="free"
		ck(legal,key+" true free learnset for "+str(owner))
		if not legal:continue
		var loadout:Array[String]=[key]
		ck(bool(Catalog.validate_loadout(owner,loadout).get("ok",false)),key+" real legal loadout")
		var b=Battle.instantiate();root.add_child(b)
		var friends:Array[int]=[owner];var foes:Array[int]=[TARGET];var none:Array[int]=[]
		var profs:Array=[{"species_id":owner,"level":100,"moves":{"equipped":loadout}}]
		b.setup_teams(friends,foes,Roster.DEFAULT_NATURE,none,none,{}, {},profs)
		b.finish_entrance()
		b.set_physics_process(false)
		var f=b.player
		var t=b.enemy
		var move:Dictionary=f.move_at(0)
		ck(String(move.get("pac_bulk_key",""))==key,key+" actual equipped move has adapter")
		var origin:=Vector2(500,640)
		var target:=Vector2(1030,625)
		if move.kind=="melee":
			origin=Vector2(740,630);target=origin+Vector2(43,-7)
		f.position=origin;t.position=target
		f.facing=origin.direction_to(target);t.facing=-f.facing
		b.hit_rng.seed=1 if route=="miss" else 42
		b.condition_rng.seed=7
		b.crit_rng.seed=72
		b._sync_view();b.hud.refresh()
		var hp_before:int=t.hp
		var self_before:int=f.hp
		var pp_before:int=f.pp_left[0]
		var previous_hp:int=hp_before
		var stage_before:Dictionary=t.stages.duplicate()
		var own_stage_before:Dictionary=f.stages.duplicate()
		var statuses:Dictionary={}
		var events:Dictionary={}
		var hit_ordinals:Dictionary={}
		var index_seen:Dictionary={}
		var event_first_tick:=-1
		var hit_events:Array=[]
		var hazards_seen:Dictionary={}
		var frames:=0
		var max_proj:=0
		var max_dist:=0.0
		var duration:=20
		for field in ["groups","flight_groups","impact_groups"]:
			for group in spec.get(field,[]):duration=maxi(duration,b._pac_bulk.lifetime(String(group)))
		var ticks:=maxi(105,80+duration)
		if not dry:
			DirAccess.make_dir_recursive_absolute(out+"/"+key)
		for tick in ticks:
			if not b.impact_beat.step():
				b.advance(Vector2.ZERO,false,[0] if tick==CAST_AT else [])
			max_proj=maxi(max_proj,b.projectiles.size())
			max_dist=maxf(max_dist,origin.distance_to(f.position))
			for status in t.effects.keys():statuses["foe:"+str(status)]=true
			for status in f.effects.keys():statuses["self:"+str(status)]=true
			for hazard in b._hazards[1].keys():hazards_seen[str(hazard)]=int(b._hazards[1][hazard])
			for e:Dictionary in b._pac_bulk.events:
				if String(e.key)!=key:continue
				var phase:=String(e.phase)
				var age:int=b.frame_number-int(e.start)
				if age<0 or age>=int(e.life):continue
				events[phase]=maxi(int(events.get(phase,0)),age+1)
				if phase=="hit":hit_ordinals[int(e.get("ordinal",0))]=true
				if phase=="cue":continue
				if event_first_tick<0:event_first_tick=tick
				for g in e.groups:
					var group:=String(g)
					if not index_seen.has(group):index_seen[group]={}
					index_seen[group][b._pac_bulk.frame_index(group,age)]=true
			if t.hp!=previous_hp:
				hit_events.append({"tick":tick,"amount":previous_hp-int(t.hp),"hp":t.hp})
				previous_hp=int(t.hp)
			if not dry and tick%stride==0:
				await process_frame
				await RenderingServer.frame_post_draw
				var im:=root.get_texture().get_image()
				ck(im!=null and not im.is_empty(),key+" real viewport frame")
				if im!=null and not im.is_empty():ck(im.save_png("%s/%s/%03d.png"%[out,key,frames])==OK,key+" save PNG")
				frames+=1
		ck(pp_before-int(f.pp_left[0])==1,key+" native PP fee")
		match route:
			"contact":
				ck(hp_before>t.hp and max_proj==0,key+" actual contact HP damage")
				ck(events.has("hit"),key+" effect only after native hit")
			"mixed_projectile":
				ck(hp_before>t.hp and max_proj>0,key+" native projectile hits")
				ck(statuses.has("foe:中毒"),key+" true seeded poison status")
				ck(events.has("hit"),key+" native impact event")
			"target_stage":
				ck(t.stages.attack==-1,key+" true target attack −1")
				ck(events.has("cue") and events.has("status"),key+" caster cue plus settled target event")
			"target_ailment":
				ck(statuses.has("foe:挑衅"),key+" actual Taunt")
				ck(events.has("cue") and events.has("status"),key+" true target event")
			"field":
				ck(int(hazards_seen.get("spikes",0))==1,key+" actual enemy-side hazard")
				ck(events.has("cast"),key+" actual release visual")
			"self":
				ck(f.stages.defense==2,key+" true self Defense +2")
				ck(events.has("cast"),key+" native cast visual")
			"projectile","mapped_projectile":
				ck(hp_before>t.hp and max_proj>0,key+" actual projectile damage")
				ck(events.has("hit"),key+" actual hit event")
			"mapped_target_stage":
				ck(t.stages.attack==-2,key+" true mapped target Attack −2")
				ck(events.has("cue") and events.has("status"),key+" mapped cue and true target status event")
			"multi_contact":
				ck(hp_before>t.hp and hit_events.size()==3,key+" three native distinct HP hit receipts")
				ck(hit_ordinals.size()==3,key+" one paw animation for each native hit ordinal")
			"cast_only":
				ck(events.has("cast"),key+" visual from real PP-paid cast, no false new mechanic")
				ck(f.stages==own_stage_before,key+" known unresolved Defense Curl mechanics not silently changed")
			"miss":
				ck(t.hp==hp_before and not statuses.has("foe:中毒"),key+" real accuracy miss (no HP/status)")
				ck(not events.has("hit"),key+" no false impact event for miss")
		var counts:Dictionary={}
		for g:String in index_seen:
			var expected:int=int(Defs.group(g).get("count",0))
			counts[g]=index_seen[g].size()
			if Defs.group(g).get("kind","sequence")!="sprites":
				ck(index_seen[g].size()==expected,key+" full original temporal indices for "+g)
		if route!="miss":ck(not counts.is_empty(),key+" real temporal or sprite-group event")
		print("PAC_BULK_BATTLE_RECEIPT ",JSON.stringify({"key":key,"owner":owner,"target":TARGET,"route":route,"mode":spec.get("mode",""),"mechanics":spec.get("mechanics",""),
			"kind":move.kind,"pp":[pp_before,f.pp_left[0]],"enemy_hp":[hp_before,t.hp],"actor_hp":[self_before,f.hp],
			"target_stages_before":stage_before,"target_stages_after":t.stages,"actor_stages_before":own_stage_before,"actor_stages_after":f.stages,
			"events":events,"source_indices":counts,"event_first_tick":event_first_tick,"hazards":hazards_seen,"statuses":statuses,
			"projectile_max":max_proj,"distance":snappedf(max_dist,.1),"hit_ordinals":hit_ordinals.size(),"hits":hit_events,"output_frames":frames}))
		b.free()
		count+=1
	print("PAC_BULK_BATTLE_COMPLETE ",JSON.stringify({"cases":count,"checks":checks,"errors":errors.size(),"messages":errors}))
	quit(int(count==0 or not errors.is_empty()))
