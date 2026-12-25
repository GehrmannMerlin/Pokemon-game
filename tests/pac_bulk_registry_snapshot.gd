extends SceneTree
## Snapshot actual saved-battle learnset union's authoritative move definitions.
const Roster=preload("res://scripts/playtest/roster.gd")
const Learn=preload("res://scripts/save/battle_learnsets.gd")
func _initialize()->void:
	_run.call_deferred()
func clean(v:Variant)->Variant:
	match typeof(v):
		TYPE_DICTIONARY:
			var a:Dictionary={}
			var keys:Array=v.keys()
			keys.sort_custom(func(x,y):return str(x)<str(y))
			for k in keys:a[str(k)]=clean(v[k])
			return a
		TYPE_ARRAY:
			var a:Array=[]
			for x in v:a.append(clean(x))
			return a
		TYPE_OBJECT:
			if v==null:return null
			if v is Resource:return {"resource_path":v.resource_path,"class":v.get_class()}
			return {"class":v.get_class()}
		TYPE_VECTOR2,TYPE_VECTOR2I,TYPE_VECTOR3,TYPE_VECTOR3I,TYPE_VECTOR4,TYPE_COLOR,TYPE_RECT2,TYPE_RECT2I,TYPE_TRANSFORM2D,TYPE_TRANSFORM3D,TYPE_BASIS,TYPE_STRING_NAME,TYPE_NODE_PATH:
			return str(v)
		TYPE_PACKED_BYTE_ARRAY,TYPE_PACKED_INT32_ARRAY,TYPE_PACKED_INT64_ARRAY,TYPE_PACKED_FLOAT32_ARRAY,TYPE_PACKED_FLOAT64_ARRAY,TYPE_PACKED_STRING_ARRAY,TYPE_PACKED_VECTOR2_ARRAY,TYPE_PACKED_VECTOR3_ARRAY,TYPE_PACKED_COLOR_ARRAY:
			var a:Array=[]
			for x in v:a.append(clean(x))
			return a
		_:return v
func _run()->void:
	var dest:=""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):dest=a.trim_prefix("--out=")
	if dest.is_empty():printerr("missing --out");quit(1);return
	var owners:=0
	var keys:Dictionary={}
	for species:Dictionary in Roster.all():
		var id:int=Roster.playtest_id(species)
		if not Roster.selectable(id):continue
		var pool:Dictionary=Learn.pool_for(id)
		if pool.is_empty():continue
		owners+=1
		for field in ["free","tm_locked"]:
			for key in pool.get(field,[]):keys[str(key)]=true
	var sorted:Array=keys.keys();sorted.sort()
	var moves:Dictionary={}
	var errors:=0
	for key:String in sorted:
		var d:Dictionary=Roster.get_move(key)
		if d.is_empty():
			printerr("REGISTRY_MISSING ",key)
			errors+=1
			continue
		moves[key]=clean(d)
	var data:Dictionary={"owners":owners,"union_count":keys.size(),"moves":moves}
	var f:=FileAccess.open(dest,FileAccess.WRITE)
	if f==null:printerr("cannot write ",dest);quit(1);return
	f.store_string(JSON.stringify(data,"\t",true,true));f.close()
	print("PAC_ALL_SNAPSHOT owners=",owners," moves=",moves.size()," errors=",errors)
	quit(int(errors!=0))
