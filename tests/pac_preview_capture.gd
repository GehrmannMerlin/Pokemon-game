extends SceneTree
## Real-battle preview for the eight source-frame reuse candidates.
## Drive the normal player skill slot through Battle.advance(), render the real playtest.
## --dry skips rendering; --baseline allows the original mechanics gaps to be measured without faking them.
const Battle = preload("res://scenes/playtest/battle.tscn")
const Roster = preload("res://scripts/playtest/roster.gd")
const Catalog = preload("res://scripts/save/initial_catalog.gd")
const Learn = preload("res://scripts/save/battle_learnsets.gd")
const Status = preload("res://scripts/playtest/battle_status.gd")
const CASES := [
	[114,"ingrain",275,9], [460,"ice_spinner",861,9], [96,"hypnosis",95,9],
	[94,"hex",506,9], [317,"acid_spray",491,9], [390,"nasty_plot",417,9],
	[306,"rock_tomb",317,9], [154,"reflect",115,9],
]
const CAST_AT := 15
const CASE_TICKS := {"ingrain":195,"ice_spinner":195,"hypnosis":175,"hex":180,"acid_spray":165,"nasty_plot":150,"rock_tomb":150,"reflect":115}
var faults: Array[String] = []
var gaps: Array[String] = []
var fast := false
var baseline := false
var only := ""
var out := ""
var capture_stride := 3
func _initialize() -> void:
	_run.call_deferred()
func ck(test: bool, msg: String, mechanic := false) -> void:
	if test: return
	if mechanic and baseline:
		gaps.append(msg)
		print("PAC_BASELINE_GAP ",msg)
		return
	faults.append(msg)
	printerr("PAC_CAPTURE_ERROR ",msg)
func _run() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a == "--dry": fast = true
		elif a == "--baseline": baseline = true
		elif a.begins_with("--only="): only = a.trim_prefix("--only=")
		elif a.begins_with("--out="): out = a.trim_prefix("--out=")
		elif a.begins_with("--stride="): capture_stride = maxi(1,int(a.trim_prefix("--stride=")))
	AudioServer.set_bus_mute(0,true)
	root.size = Vector2i(896,640)
	var count := 0
	for c in CASES:
		var owner: int = c[0]
		var key: String = c[1]
		var id: int = c[2]
		var target_id: int = c[3]
		if only != "" and not key in only.split(","): continue
		var loadout: Array[String] = [key]
		var valid: Dictionary = Catalog.validate_loadout(owner,loadout)
		var tm: bool = key == "ice_spinner"
		ck(Learn.classification_for(owner,key) == ("tm_locked" if tm else "free"), key+" verified species learnset")
		if not tm: ck(bool(valid.get("ok",false)), key+" legal equipped move: "+str(valid))
		var b = Battle.instantiate()
		root.add_child(b)
		var friends: Array[int] = [owner]
		var foes: Array[int] = [target_id]
		var none: Array[int] = []
		var profs: Array = [{"species_id":owner,"level":100,"moves":{"equipped":loadout}}]
		b.setup_teams(friends,foes,Roster.DEFAULT_NATURE,none,none,{}, {},profs)
		b.finish_entrance()
		b.set_physics_process(false)
		var f = b.player
		var t = b.enemy
		# For TM-only previews, the unsaved fixture uses the authorized learnset entry;
		# no player inventory/save or unlock is modified.
		ck(int(f.move_at(0).get("official_move_id",-1))==id,key+" actual runtime ID")
		var move: Dictionary = f.move_at(0)
		var origin := Vector2(500,640)
		var target := Vector2(1030,625)
		# Legacy melee fallback requires in-reach positioning; after a real dash
		# or ranged definition is added, the fixture naturally uses a distant target.
		if move.kind == "melee" and not (move.has("rush") or move.has("rush_fx") or move.has("dash") or move.has("rush_style")):
			origin = Vector2(740,630)
			target = origin+Vector2(43,-7)
		f.position = origin
		t.position = target
		f.facing = origin.direction_to(target)
		t.facing = -f.facing
		b.hit_rng.seed = 42
		b.condition_rng.seed = 422
		b.crit_rng.seed = 72
		# Test-only fixture for Hex's status-dependent rule via existing status API,
		# not a direct VFX call or fabricated visual/hit receipt.
		if key == "hex":
			ck(Status.apply(b,t,"麻痹",f),"Hex fixture's genuine pre-existing paralysis")
		if key == "ingrain":
			f.hp -= 60
		if key == "ice_spinner":
			b.terrain.queue(f,"electric")
			b._apply_frame_effects()
		b._sync_view()
		b.hud.refresh()
		var hp_before: int = t.hp
		var pp_before: int = f.pp_left[0]
		var actor_before: int = f.hp
		var terrain_before: String = b.terrain.kind
		var stages_before: Dictionary = t.stages.duplicate()
		var own_stages_before: Dictionary = f.stages.duplicate()
		var prev_hp: int = hp_before
		var hit_events: Array = []
		var effects_seen: Dictionary = {}
		var screens_seen: Dictionary = {}
		var event_frames: Dictionary = {}
		var max_dist := 0.0
		var max_proj := 0
		var captures := 0
		if not fast:
			DirAccess.make_dir_recursive_absolute(out+"/"+key)
		for ti in int(CASE_TICKS[key]):
			if not b.impact_beat.step():
				b.advance(Vector2.ZERO,false,[0] if ti == CAST_AT else [])
			if not baseline:
				for e: Dictionary in b._pac.events:
					if int(e.id) == id:
						var event_age: int = b.frame_number-int(e.start)
						if event_age >= 0: event_frames[int(event_age/3)] = true
			max_dist = maxf(max_dist,f.position.distance_to(origin))
			max_proj = maxi(max_proj,b.projectiles.size())
			for e in f.effects.keys(): effects_seen["self:"+str(e)] = true
			for e in t.effects.keys(): effects_seen["foe:"+str(e)] = true
			for wall in b._screens[0].keys(): screens_seen[wall] = maxi(int(screens_seen.get(wall,0)),int(b._screens[0][wall]))
			if t.hp != prev_hp:
				hit_events.append({"tick":ti,"amount":prev_hp-int(t.hp),"hp":t.hp})
				prev_hp = t.hp
			if not fast and ti % capture_stride == 0:
				await process_frame
				await RenderingServer.frame_post_draw
				var im := root.get_texture().get_image()
				ck(im != null and not im.is_empty(),key+" frame available")
				if im != null and not im.is_empty():
					ck(im.save_png("%s/%s/%03d.png" % [out,key,captures]) == OK,key+" frame saved")
				captures += 1
		var pp_after: int = f.pp_left[0]
		ck(pp_before-pp_after == 1,key+" paid one PP")
		if not baseline:
			var frame_count: int = int(b._pac.GROUPS[id][1])
			ck(event_frames.size() == frame_count,key+" native event played all "+str(frame_count)+" source frames: "+str(event_frames.size()))
		match key:
			"ingrain":
				ck(effects_seen.has("self:扎根"), "ingrain actual rooted status",true)
			"ice_spinner":
				ck(hp_before > t.hp, "ice spinner actual HP loss",true)
				ck(terrain_before=="electric" and b.terrain.kind=="", "ice spinner removes terrain",true)
			"hypnosis":
				ck(effects_seen.has("foe:睡眠"),"hypnosis actual sleep",true)
			"hex", "acid_spray", "rock_tomb":
				ck(hp_before > t.hp,key+" actual HP loss",true)
				if key == "acid_spray": ck(t.stages.special_defense == -2, "acid spray SpDef -2",true)
				if key == "rock_tomb": ck(t.stages.speed == -1, "rock tomb Speed -1",true)
			"nasty_plot":
				ck(f.stages.special_attack == 2, "nasty plot SpAtk +2",true)
			"reflect":
				ck(screens_seen.has("反射壁"),"reflect actual screen",true)
		print("PAC_CAPTURE_RECEIPT ",JSON.stringify({
			"key":key,"id":id,"owner":owner,"target":target_id,"tm_fixture":tm,"move_kind":move.kind,
			"pp":[pp_before,pp_after],"enemy_hp":[hp_before,t.hp],"actor_hp":[actor_before,f.hp],
			"hits":hit_events,"actor_stages_before":own_stages_before,"actor_stages_after":f.stages,
			"target_stages_before":stages_before,"target_stages_after":t.stages,"effects_seen":effects_seen,
			"screens_seen":screens_seen,"terrain":[terrain_before,b.terrain.kind],
			"distance":snappedf(max_dist,.1),"projectiles":max_proj,"output_frames":captures,
			"real_event_frame_count":event_frames.size()
		}))
		b.free()
		count += 1
	print("PAC_CAPTURE_COMPLETE ",count," cases, baseline_gaps=",gaps," errors=",faults)
	quit(0 if count > 0 and faults.is_empty() else 1)
