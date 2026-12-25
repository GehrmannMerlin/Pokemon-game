extends SceneTree
## Verify every selected data-driven PAC route and every exact source PNG, independent of battle rendering.
## This is exhaustive asset/registry verification, not an exhaustive 588-skill gameplay run.
const Defs=preload("res://scripts/playtest/pac_bulk_defs.gd")
const Art=preload("res://scenes/playtest/pac_bulk_art.gd")
const Roster=preload("res://scripts/playtest/roster.gd")
var checks:=0
var errors:Array[String]=[]
func _initialize()->void:
	_run.call_deferred()
func ck(ok:bool,label:String)->void:
	checks+=1
	if not ok:
		errors.append(label)
		printerr("PAC_BULK_MAP_FAIL ",label)
func _run()->void:
	var data:Dictionary=Defs.data()
	var moves:Dictionary=data.get("moves",{})
	var groups:Dictionary=data.get("groups",{})
	ck(not moves.is_empty(),"manifest contains selected move mappings")
	ck(not groups.is_empty(),"manifest contains raw frame groups")
	var previous:=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--before="):previous=a.trim_prefix("--before=")
	var old:Dictionary={}
	if not previous.is_empty():
		var raw=JSON.parse_string(FileAccess.get_file_as_string(previous))
		if raw is Dictionary:old=raw.get("moves",{})
		ck(old.size()==588,"baseline 588 authoritative definitions")
	var refs:Dictionary={}
	var native_count:=0
	var placeholder_count:=0
	var prior_count:=0
	for key:String in moves:
		var spec:Dictionary=Defs.spec(key)
		var actual:Dictionary=Roster.get_move(key)
		ck(not actual.is_empty(),key+" valid roster definition")
		ck(String(actual.get("pac_bulk_key",""))==key,key+" exact adapter route")
		ck(not actual.get("pac_preview",false),key+" no overwrite previous PAC 16")
		if not old.is_empty():
			ck(old.has(key),key+" belongs to baseline formal pool")
			if old.has(key):ck(not old[key].get("pac_preview",false),key+" absent from already integrated previous 16")
		var distinct:Array=[]
		for phase_field:String in ["groups","flight_groups","impact_groups"]:
			var list:Array=spec.get(phase_field,[])
			if phase_field=="groups":ck(not list.is_empty(),key+" at least one explicitly selected source group")
			for raw in list:
				var g:String=str(raw)
				ck(groups.has(g),key+" references manifest source group "+g)
				if groups.has(g):refs[g]=true
				if not distinct.has(g):distinct.append(g)
		if spec.get("mechanics","native")=="native":native_count+=1
		else:placeholder_count+=1
	# Confirm earlier hand-integrated 16 are present and never acquire bulk metadata.
	for key:String in old:
		var before:Dictionary=old[key]
		if before.get("pac_preview",false):
			var after:Dictionary=Roster.get_move(key)
			ck(after.get("pac_preview",false) and not after.has("pac_bulk_key"),key+" prior dedicated PAC route preserved")
			ck(not moves.has(key),key+" excluded from bulk manifest")
			prior_count+=1
	if not old.is_empty():ck(prior_count==16,"all prior PAC 16 counted")
	var art:=Art.new()
	var textures:=0
	var checksums:=0
	var temporal_groups:=0
	var sprite_groups:=0
	for group:String in refs:
		var g:Dictionary=Defs.group(group)
		var expected:int=int(g.get("count",0))
		var files:Array=g.get("files",[])
		ck(expected>0 and files.size()==expected,group+" declared source count matches entries")
		var loaded:Array=art.sequence(group)
		ck(loaded.size()==expected,group+" adapter loaded all declared frames")
		var n:int=mini(files.size(),loaded.size())
		for i in n:
			var f:Dictionary=files[i]
			var name:=String(f.get("frame",""))
			var p: String=Art.ROOT+group+"/"+name
			ck(not name.is_empty() and FileAccess.file_exists(p),group+" source file "+str(i)+" present")
			var tex:Texture2D=loaded[i]
			ck(tex!=null and tex.get_width()>0 and tex.get_height()>0,group+" source file "+str(i)+" decodes natively")
			if tex!=null:
				textures+=1
				var size:Array=f.get("size",[])
				if size.size()==2:ck(int(size[0])==tex.get_width() and int(size[1])==tex.get_height(),group+" exact source dimensions "+str(i))
			var digest:=String(f.get("sha256",""))
			if not digest.is_empty():
				ck(FileAccess.get_sha256(p)==digest,group+" exact bytes "+str(i))
				checksums+=1
		var life:int=art.lifetime(group)
		ck(life>0,group+" valid playback duration")
		if g.get("kind","sequence")=="sprites":
			sprite_groups+=1
		else:
			temporal_groups+=1
			var seen:Dictionary={}
			for age in life:
				var idx:int=art.frame_index(group,age)
				if idx<0 or idx>=expected:
					printerr("bad frame index ",idx)
					continue
				seen[idx]=true
			ck(seen.size()==expected,group+" all source frame indices reached at source FPS")
	print("PAC_BULK_MAP_COMPLETE ",JSON.stringify({"moves":moves.size(),"referenced_groups":refs.size(),"manifest_groups":groups.size(),
		"textures":textures,"sha256_checks":checksums,"temporal_groups":temporal_groups,"sprite_groups":sprite_groups,
		"prior_preserved":prior_count,"native_mechanics_labels":native_count,"other_mechanics_labels":placeholder_count,"checks":checks,"errors":errors.size()}))
	quit(int(not errors.is_empty()))
