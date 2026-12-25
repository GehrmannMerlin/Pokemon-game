extends SceneTree
const Battle=preload("res://scenes/playtest/battle.tscn")
const BattleScript=preload("res://scenes/playtest/battle.gd")
const Roster=preload("res://scripts/playtest/roster.gd")
const Status=preload("res://scripts/playtest/battle_status.gd")
var failures:=0
var checks:=0
func _initialize():run.call_deferred()
func ck(ok:bool,label:String):
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL ",label)
func fixture(move_id:String, owner:=6, far:=false):
	var b=Battle.instantiate()
	root.add_child(b)
	b.set_physics_process(false)
	var actual:=owner if ResourceLoader.exists("res://assets/pokemon/sprites/%04d-idle-8dir.png" % owner) else 6
	var p:Array[int]=[actual,7];var e:Array[int]=[9]
	b.setup_teams(p,e,Roster.DEFAULT_NATURE)
	b.finish_entrance()
	b.player.ability_id=0;b.enemy.ability_id=0
	b.player.moves[0]=Roster.get_move(move_id)
	b.player.reset_pp()
	b.player.position=Vector2(500,640) if far else Vector2(800,600)
	b.enemy.position=Vector2(1045,625) if far else Vector2(839,600)
	b.player.facing=b.player.position.direction_to(b.enemy.position)
	b.enemy.facing=-b.player.facing
	b.hit_rng.seed=seed_for(10);b.condition_rng.seed=422;b.crit_rng.seed=72
	return b
func seed_for(threshold:int)->int:
	var rng:=RandomNumberGenerator.new()
	for i in range(1,200):
		rng.seed=i
		if rng.randi_range(1,100)<=threshold:return i
	return 42
func cast(b,ticks:=100)->void:
	b.advance(Vector2.ZERO,false,[0])
	for i in ticks-1:b.advance(Vector2.ZERO,false,[])
func run()->void:
	var b=fixture("inferno",6,true)
	var hp:int=b.enemy.hp
	cast(b)
	ck(b.enemy.hp<hp,"inferno real damage")
	ck(b.enemy.major=="灼伤","inferno guaranteed burn after accuracy hit")
	b.free()
	b=fixture("ancient_power",142,true)
	hp=b.enemy.hp
	cast(b)
	ck(b.enemy.hp<hp,"ancient power damage")
	for k in ["attack","defense","special_attack","special_defense","speed"]:
		ck(int(b.player.stages[k])==1,"ancient power +1 "+k)
	b.free()
	b=fixture("night_shade",92,true)
	hp=b.enemy.hp
	cast(b)
	ck(hp-b.enemy.hp==b.player.battle_level,"night shade actual level damage")
	b.free()
	b=fixture("heavy_slam",143,true)
	hp=b.enemy.hp
	var start:Vector2=b.player.position
	cast(b)
	ck(b.enemy.hp<hp,"heavy slam remote contact damage")
	ck(b.player.position.distance_to(start)>300,"heavy slam tracking movement")
	ck(b.player.pp_spent[0]==1,"heavy slam PP")
	b.free()
	b=fixture("sand_tomb",328,true)
	hp=b.enemy.hp
	cast(b)
	ck(b.enemy.hp<hp,"sand tomb ranged damage")
	ck(b.enemy.effects.has("束缚"),"sand tomb real bind")
	if b.enemy.effects.has("束缚"):
		ck(b.enemy.effects["束缚"]>2000,"sand tomb binding duration")
		ck(b.enemy.pulses["束缚"]>0,"sand tomb periodic timer")
	b.free()
	b=fixture("feather_dance",18,true)
	cast(b)
	ck(b.enemy.stages.attack==-2,"feather dance target atk -2")
	b.free()
	b=fixture("bulk_up",66)
	cast(b)
	ck(b.player.stages.attack==1 and b.player.stages.defense==1,"bulk up atk and def +1")
	b.free()
	b=fixture("tailwind",18)
	var speed:int=b.player.panel[5]
	cast(b)
	ck(b.player.panel[5]==speed*2,"tailwind doubles speed")
	ck(b.player.stages.speed==0,"tailwind distinct from stages")
	# End current member's turn and switch to another team member.
	var reserve=b.player_party[1]
	var reserve_speed:int=reserve.panel[5]
	b._switch_party_member(0,1,Vector2(800,600))
	ck(b.player==reserve and reserve.panel[5]==reserve_speed*2,"tailwind side persists through switch")
	var timer=b.get("_tailwind_until")
	ck(timer is Array and int(timer[0])>b.frame_number,"tailwind side timer")
	if timer is Array:
		b.frame_number=int(timer[0])-1
		b.advance(Vector2.ZERO,false,[])
		ck(reserve.panel[5]==reserve_speed,"tailwind expires exactly")
	b.free()
	print("PAC2 MECHANICS ",checks-failures,"/",checks," passed")
	quit(int(failures>0))
