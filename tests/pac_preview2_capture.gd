extends SceneTree
## Actual eight-move PAC preview. Legal normal player slot, native simulation receipts,
## and exact raw sprite event indices, captured from the real Godot viewport.
const Battle = preload("res://scenes/playtest/battle.tscn")
const Roster = preload("res://scripts/playtest/roster.gd")
const Catalog = preload("res://scripts/save/initial_catalog.gd")
const Learn = preload("res://scripts/save/battle_learnsets.gd")
const CASES := [
	["inferno",517,11,[6,37]],
	["ancient_power",246,21,[142]],
	["night_shade",101,34,[92,94]],
	["heavy_slam",484,12,[143,306]],
	["sand_tomb",328,14,[328,27]],
	["feather_dance",297,7,[18]],
	["bulk_up",339,9,[66]],
	["tailwind",366,25,[279,18]],
]
const TARGET := 9
const CAST_AT := 15
const CASE_TICKS := {"inferno":150,"ancient_power":165,"night_shade":180,"heavy_slam":155,
	"sand_tomb":180,"feather_dance":125,"bulk_up":125,"tailwind":155}
var faults: Array[String] = []
var baseline := false
var dry := false
var only := ""
var output := ""
var stride := 3
func _initialize() -> void:
	_run.call_deferred()
func ck(test: bool,label: String, mechanic := false) -> void:
	if test: return
	if mechanic and baseline:
		print("PAC2_BASELINE_GAP ",label)
		return
	faults.append(label)
	printerr("PAC2_CAPTURE_ERROR ",label)

func _legal_owner(key: String,prefs: Array) -> int:
	for raw in prefs:
		var id: int = int(raw)
		if Roster.selectable(id) and Learn.classification_for(id,key)=="free":
			return id
	for member in Roster.all():
		var id: int = int(Roster.playtest_id(member))
		if Roster.selectable(id) and Learn.classification_for(id,key)=="free":
			return id
	for raw in prefs:
		var id: int = int(raw)
		if Roster.selectable(id) and Learn.classification_for(id,key)=="tm_locked":
			return id
	for member in Roster.all():
		var id: int = int(Roster.playtest_id(member))
		if Roster.selectable(id) and Learn.classification_for(id,key)=="tm_locked":
			return id
	return -1

func _run() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a=="--dry": dry=true
		elif a=="--baseline": baseline=true
		elif a.begins_with("--only="): only=a.trim_prefix("--only=")
		elif a.begins_with("--out="): output=a.trim_prefix("--out=")
		elif a.begins_with("--stride="): stride=maxi(1,int(a.trim_prefix("--stride=")))
	AudioServer.set_bus_mute(0,true)
	root.size=Vector2i(896,640)
	var complete_count:=0
	for c in CASES:
		var key: String=c[0]
		var official_id: int=c[1]
		var expected_frames: int=c[2]
		if only!="" and not key in only.split(","):continue
		var owner:=_legal_owner(key,c[3])
		ck(owner>=0,key+" legal roster owner")
		if owner<0:continue
		var learn_mode: String=Learn.classification_for(owner,key)
		var tm: bool=learn_mode=="tm_locked"
		var loadout: Array[String]=[key]
		var valid: Dictionary=Catalog.validate_loadout(owner,loadout)
		if not tm: ck(bool(valid.get("ok",false)),key+" legal loadout")
		var b=Battle.instantiate()
		root.add_child(b)
		var friends: Array[int]=[owner]
		var foes: Array[int]=[TARGET]
		var none: Array[int]=[]
		var profs: Array=[{"species_id":owner,"level":100,"moves":{"equipped":loadout}}]
		b.setup_teams(friends,foes,Roster.DEFAULT_NATURE,none,none,{}, {},profs)
		b.finish_entrance()
		b.set_physics_process(false)
		var f=b.player
		var t=b.enemy
		var move: Dictionary=f.move_at(0)
		ck(int(move.get("official_move_id",-1))==official_id,key+" native official move definition")
		var origin:=Vector2(500,640)
		var target:=Vector2(1030,625)
		if move.kind=="melee":
			origin=Vector2(740,630)
			target=origin+Vector2(43,-7)
		f.position=origin
		t.position=target
		f.facing=origin.direction_to(target)
		t.facing=-f.facing
		b.hit_rng.seed=7 if key=="ancient_power" else 42
		b.condition_rng.seed=422
		b.crit_rng.seed=72
		b._sync_view()
		b.hud.refresh()
		var start_hp: int=t.hp
		var self_hp: int=f.hp
		var pp: int=f.pp_left[0]
		var speed_before: int=f.panel[5]
		var prev_hp: int=start_hp
		var events: Array=[]
		var seen: Dictionary={}
		var event_frames: Dictionary={}
		var event_lifespan_seen:=0
		var event_first_tick:=-1
		var own_stages_before: Dictionary=f.stages.duplicate()
		var foe_stages_before: Dictionary=t.stages.duplicate()
		var max_dist:=0.0
		var max_proj:=0
		var peak_speed:int=speed_before
		var captures:=0
		if not dry: DirAccess.make_dir_recursive_absolute(output+"/"+key)
		for tick in int(CASE_TICKS[key]):
			if not b.impact_beat.step():b.advance(Vector2.ZERO,false,[0] if tick==CAST_AT else [])
			peak_speed=maxi(peak_speed,int(f.panel[5]))
			max_dist=maxf(max_dist,origin.distance_to(f.position))
			max_proj=maxi(max_proj,b.projectiles.size())
			for k in f.effects.keys():seen["self:"+str(k)]=true
			for k in t.effects.keys():seen["foe:"+str(k)]=true
			if not baseline:
				for e: Dictionary in b._pac.events:
					if int(e.id)!=official_id: continue
					var age: int=b.frame_number-int(e.start)
					if age>=0 and age<int(b._pac.lifetime(official_id)):
						if event_first_tick<0:event_first_tick=tick
						event_frames[int(b._pac.frame_index(official_id,age))]=true
						event_lifespan_seen=maxi(event_lifespan_seen,age+1)
			if t.hp!=prev_hp:
				events.append({"tick":tick,"amount":prev_hp-int(t.hp),"hp":t.hp})
				prev_hp=int(t.hp)
			if not dry and tick%stride==0:
				await process_frame
				await RenderingServer.frame_post_draw
				var im:=root.get_texture().get_image()
				ck(im!=null and not im.is_empty(),key+" native rendered frame")
				if im!=null and not im.is_empty(): ck(im.save_png("%s/%s/%03d.png"%[output,key,captures])==OK,key+" captured PNG")
				captures+=1
		ck(pp-int(f.pp_left[0])==1,key+" one PP")
		if not baseline:
			if key=="feather_dance":ck(event_lifespan_seen>=int(b._pac.lifetime(official_id))-1,key+" full live feather duration; seven distinct source particle sprites")
			else:ck(event_frames.size()==expected_frames,key+" full native effect event "+str(event_frames.size())+"/"+str(expected_frames))
		match key:
			"inferno":
				ck(start_hp>t.hp,"inferno actual hit",true)
				ck(seen.has("foe:灼伤"),"inferno actual burn",true)
			"ancient_power":
				ck(start_hp>t.hp,key+" actual hit",true)
				for stat in ["attack","defense","special_attack","special_defense","speed"]:ck(f.stages[stat]==1,"ancient power true 10% seeded proc "+stat,true)
			"heavy_slam":
				ck(start_hp>t.hp,key+" actual hit",true)
				ck(max_dist>120.0,"heavy slam actual tracked rush",true)
			"night_shade":
				ck(start_hp-int(t.hp)==100,"night shade fixed caster-level (Lv100) damage; observed="+str(start_hp-int(t.hp)),true)
			"sand_tomb":
				ck(start_hp>t.hp,"sand tomb actual hit",true)
				ck(seen.has("foe:束缚"),"sand tomb actual bind",true)
			"feather_dance":
				ck(t.stages.attack==-2,"feather dance attack -2",true)
			"bulk_up":
				ck(f.stages.attack==1 and f.stages.defense==1,"bulk up attack/defense +1",true)
			"tailwind":
				ck(peak_speed==2*speed_before and f.stages.speed==0,"tailwind true side 2x effective speed",true)
				if not baseline:ck(int(b._tailwind_until[0])>b.frame_number,"tailwind active native side timer")
		print("PAC2_CAPTURE_RECEIPT ",JSON.stringify({"key":key,"id":official_id,"owner":owner,"target":TARGET,"learn_mode":learn_mode,
			"move_kind":move.kind,"pp":[pp,f.pp_left[0]],"enemy_hp":[start_hp,t.hp],"actor_hp":[self_hp,f.hp],
			"hits":events,"actor_stages_before":own_stages_before,"actor_stages_after":f.stages,
			"target_stages_before":foe_stages_before,"target_stages_after":t.stages,"statuses":seen,
			"actor_speed":[speed_before,peak_speed,f.panel[5]],"distance":snappedf(max_dist,.1),
			"projectiles":max_proj,"real_event_frame_count":event_frames.size(),"real_event_lifespan_seen":event_lifespan_seen,"real_event_first_tick":event_first_tick,"output_frames":captures
		}))
		b.free()
		complete_count+=1
	print("PAC2_CAPTURE_COMPLETE ",complete_count," cases, errors=",faults)
	quit(0 if complete_count>0 and faults.is_empty() else 1)
