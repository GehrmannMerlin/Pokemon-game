extends SceneTree
## Fast geometry/launch contract, complements actual battle fixtures.
const T=preload("res://scenes/playtest/ten_move_runtime.gd")
const D=preload("res://scenes/playtest/bulldoze_area.gd")
const MOVE={"official_move_id":533,"sacred_area":true,"kind":"ground"}
class Actor extends RefCounted:
	var position:=Vector2.ZERO
	var facing:=Vector2.RIGHT
	var height:=0.
	var windup_left:=52
	var pending_cast:Dictionary={}
	var action_power_multiplier:=1.
	func grounded()->bool:return height==0.
class BattleStub extends RefCounted:
	var frame_number:=100
	func _height_contact(a,z)->bool:return absf(a.height-z.height)<20
var count:=0
var failed:=0
func ck(ok:bool,msg:String)->void:
	count+=1
	if not ok:failed+=1;printerr("FAIL ",msg)
func sample(label:String,a0:Vector2,z0:Vector2,a1:Vector2,z1:Vector2,expected:bool)->void:
	var run=T.new();var a:=Actor.new();var z:=Actor.new();var b:=BattleStub.new()
	a.position=a0;z.position=z0;run.start(b,a,z,MOVE)
	var c:=a.pending_cast
	ck(c.ten_center==a0,label+" caster owns warning center")
	ck(c.ten_polygon==T.footprint(a0),label+" launch polygon rooted at caster")
	var dir:Vector2=c.ten_direction
	a.position=a1;z.position=z1
	var strikes:Array[Dictionary]=[]
	run.sword(b,a,z,MOVE,c,strikes)
	ck((strikes.size()==1)==expected,label+" one hit iff within actual caster footprint")
	ck(c.ten_center==a1 and c.ten_polygon==T.footprint(a1),label+" impact follows actual caster")
	ck(c.ten_direction==dir,label+" launch aim not stolen by enemy")
	ck(run.flashes[0].point==a1 and run.flashes[0].polygon==T.footprint(a1),label+" residual area is the same actual hit polygon")
func _initialize()->void:
	var center:Vector2=D.FLOOR.get_center()
	sample("near",center,center+Vector2(280,0),center,center+Vector2(280,0),true)
	sample("far",center,center+Vector2(650,0),center,center+Vector2(650,0),false)
	sample("approach",center,center+Vector2(650,0),center,center+Vector2(280,0),true)
	sample("leave",center,center+Vector2(280,0),center,center+Vector2(650,0),false)
	sample("behind by impact",center,center+Vector2(280,0),center,center-Vector2(260,0),true)
	sample("displaced",center-Vector2(300,0),center+Vector2(110,0),center,center+Vector2(110,0),true)
	print("SACRED SWORD CENTER checks=",count," failures=",failed);quit(1 if failed else 0)
