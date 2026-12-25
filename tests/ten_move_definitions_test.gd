extends SceneTree
const R=preload("res://scripts/playtest/roster.gd")
const CASES={"iron_tail":[231,100,75,15],"iron_head":[442,80,100,15],"hammer_arm":[359,100,90,10],"superpower":[276,120,100,5],"megahorn":[224,120,85,10],"sacred_sword":[533,90,100,15],"rapid_spin":[229,50,100,40],"u_turn":[369,70,100,20],"knock_off":[282,65,100,20],"ice_shard":[420,40,100,30]}
func _initialize():
	var failed:=0
	for k:String in CASES:
		var m:Dictionary=R.get_move(k)
		var expected:String="ground" if k=="sacred_sword" else "projectile" if k=="ice_shard" else "dash"
		if not m.get("ten_move",false) or m.get("kind","")!=expected or [int(m.get("official_move_id",0)),int(m.get("power",0)),int(m.get("accuracy",0)),int(m.get("pp",0))]!=CASES[k] or (expected=="dash" and not m.get("dash_tracking",false)) or m.get("priority",0)!=(1 if k=="ice_shard" else 0):
			failed+=1;printerr("FAIL definition: ",k)
	print("MOVE DEFINITIONS ",10-failed,"/10");quit(1 if failed else 0)
