extends RefCounted
## Local trial registry. It changes only rendering metadata; original battle
## values, mechanics, PP, types, timing and eligibility remain authoritative.
## The selected third-party frames must not be included in a public export
## until their separate art redistribution rights have been verified.
const PATH := "res://assets/art/pac_bulk/manifest.json"
static var _data:Dictionary={}
static var _loaded:=false

static func data()->Dictionary:
	if not _loaded:
		_loaded=true
		if FileAccess.file_exists(PATH):
			var raw=JSON.parse_string(FileAccess.get_file_as_string(PATH))
			if raw is Dictionary:_data=raw
	return _data

static func spec(key:String)->Dictionary:
	return data().get("moves",{}).get(key,{})

static func group(key:String)->Dictionary:
	return data().get("groups",{}).get(key,{})

static func adapt(key:String,move:Dictionary)->Dictionary:
	if move.is_empty() or move.get("pac_preview",false):return move
	var s:=spec(key)
	if s.is_empty():return move
	var copy:=move.duplicate(true)
	copy["pac_bulk_key"]=key
	copy["pac_bulk_mechanics"]=s.get("mechanics","native")
	# This flag now refers specifically to native artwork, not a mechanics claim.
	copy.erase("placeholder_fx")
	return copy
