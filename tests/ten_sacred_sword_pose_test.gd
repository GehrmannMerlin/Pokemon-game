extends SceneTree
## Contract: fixed caster-relative hilt and giant sword forming in front of the actor;
## no sky spawn, target-relative telegraph, or independent flying sword.
const FILE="res://scenes/playtest/ten_sacred_sword_art.gd"
var errors:Array[String]=[]
var checks:=0
func ck(b:bool,why:String)->void:
	checks+=1
	if not b:errors.append(why);push_error(why)
func _initialize()->void:call_deferred("_run")
func _run()->void:
	var art:=load(FILE)
	ck(art.has_method("blade_pose"),"Sprite sword pose is not exposed for spatial checks.")
	if not errors.is_empty():quit(1);return
	for j in 8:
		var ground:=Vector2(420,390);var src:=ground+Vector2(0,-19);var w:=Vector2.from_angle(j*TAU/8.)
		var f:=w*Vector2(126,69);var side:=w.orthogonal()*Vector2(126,69);var v:=f.normalized()
		var ctx:={"center_ground":ground,"forward_ground":ground+f,"side_ground":ground+side}
		var fore:=v
		var early:Dictionary=art.blade_pose(src,ground,v,.35,0.12,"warn",ctx)
		var charged:Dictionary=art.blade_pose(src,ground,v,.35,1.0,"warn",ctx)
		ck(early.guard.distance_to(src)<24,"Initial energy is not by the actor #"+str(j))
		ck(charged.guard.distance_to(charged.tip)>42,"Not a giant blade #"+str(j))
		ck(early.guard.distance_to(early.tip)<charged.guard.distance_to(charged.tip)*.55,"Sword pops in #"+str(j))
		var prev:Dictionary={}
		var p0:=Vector2.ZERO
		for n in 17:
			var progress:=float(n)/16.
			var pose:Dictionary=art.blade_pose(src,ground,v,.35,progress,"swing",ctx)
			var held:Vector2=pose.pommel
			ck(held.distance_to(src)<=16 and (held-src).dot(fore)>-1.,"Detached hilt #"+str(j)+"/"+str(n))
			var delta:Vector2=pose.tip-pose.guard
			ck(delta.length()>40,"Blade lost its body while swinging.")
			ck((pose.tip-src).dot(fore)>0,"Thrown behind actor during slash.")
			if not prev.is_empty():ck(pose.tip.distance_to(prev.tip)<29,"Discontinuous sword teleport.")
			if n==0:p0=pose.tip
			if n==16:ck(pose.tip.distance_to(p0)>70,"No broad slash across the forward direction.")
			prev=pose
		var after:Dictionary=art.blade_pose(src,ground,v,.35,0.0,"after",ctx)
		ck(after.tip.distance_to(prev.tip)<.5 and after.pommel.distance_to(prev.pommel)<.5,"Blade teleports when settling.")
	print("SACRED CONTACT GEOMETRY: ",checks," checks / ",errors.size()," failures")
	quit(0 if errors.is_empty() else 1)
