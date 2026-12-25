extends SceneTree
const Roster=preload("res://scripts/playtest/roster.gd")
var errors:=0
var checks:=0
func ck(ok:bool,msg:String)->void:
	checks+=1
	if not ok:
		errors+=1
		printerr("FAIL ",msg)
func _initialize()->void:
	for key in ["inferno","ancient_power","night_shade","heavy_slam","sand_tomb","feather_dance","bulk_up","tailwind"]:
		ck(Roster.get_move(key).get("pac_preview",false),key+" local preview flag")
	var m:=Roster.get_move("inferno")
	ck(m.get("ailment","")=="灼伤" and int(m.get("effect_chance",0))==100,"inferno applies burn on successful hit")
	m=Roster.get_move("night_shade")
	ck(m.get("fixed_level_damage",false),"night shade actual level damage")
	m=Roster.get_move("heavy_slam")
	ck(m.kind=="dash" and m.get("locked_dash",false) and m.get("dash_tracking",false),"heavy slam tracking dash")
	m=Roster.get_move("sand_tomb")
	ck(m.kind=="projectile" and m.get("ailment","")=="束缚" and m.get("primary_ailment",false),"sand tomb projectile and bind")
	m=Roster.get_move("tailwind")
	ck(m.get("status_effect","")=="tailwind" and m.get("self_stages",{}).is_empty(),"tailwind side effect not stage")
	print("PAC2 DEFS ",checks-errors,"/",checks)
	quit(int(errors>0))
