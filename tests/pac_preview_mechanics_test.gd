extends SceneTree
const Battle=preload("res://scenes/playtest/battle.tscn")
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
func fixture(move_id:String, far:=false):
	var b=Battle.instantiate()
	root.add_child(b)
	b.set_physics_process(false)
	var p:Array[int]=[252,1];var e:Array[int]=[9]
	b.setup_teams(p,e,Roster.DEFAULT_NATURE)
	b.finish_entrance()
	b.player.ability_id=0;b.enemy.ability_id=0
	b.player.moves[0]=Roster.get_move(move_id)
	b.player.reset_pp()
	b.player.position=Vector2(500,640) if far else Vector2(800,600)
	b.enemy.position=Vector2(1045,625) if far else Vector2(839,600)
	b.player.facing=b.player.position.direction_to(b.enemy.position)
	b.enemy.facing=-b.player.facing
	b.hit_rng.seed=42;b.condition_rng.seed=422;b.crit_rng.seed=72
	return b
func cast(b,ticks:=100)->void:
	b.advance(Vector2.ZERO,false,[0])
	for i in ticks-1:b.advance(Vector2.ZERO,false,[])
func run()->void:
	var b=fixture("ingrain")
	var f=b.player
	f.hp-=100
	var injured:int=f.hp
	cast(b)
	ck(f.effects.has("扎根"),"ingrain persistent")
	ck(f.pp_spent[0]==1,"ingrain PP")
	ck(b.switch_trap_reason(0)=="ingrain","ingrain prevents switch")
	ck(not f.can_start_height_action(),"ingrain prevents jump")
	ck(f.hp==injured,"no immediate heal")
	if f.pulses.has("扎根"):
		for i in range(1000):
			if f.hp>injured:break
			Status.tick(b,f,b.enemy)
	ck(f.hp-injured==maxi(1,floori(float(f.panel[0])/16)),"ingrain one native 10-second pulse")
	Status.withdraw(b,f,b.enemy)
	ck(not f.effects.has("扎根") and not f.pulses.has("扎根"),"ingrain cleared on withdrawal")
	b.free()
	b=fixture("hex",true)
	var hex:Dictionary=Roster.get_move("hex")
	ck(preload("res://scenes/playtest/battle.gd")._move_power(b.player,b.enemy,hex,b.player.hp)==65,"hex unconditioned")
	Status.apply(b,b.enemy,"麻痹",b.player)
	ck(preload("res://scenes/playtest/battle.gd")._move_power(b.player,b.enemy,hex,b.player.hp)==130,"hex conditioned")
	b.free()
	b=fixture("acid_spray",true)
	var hp:int=b.enemy.hp
	cast(b)
	ck(b.enemy.hp<hp,"acid damage")
	ck(b.enemy.stages.special_defense==-2,"acid spdef -2")
	b.free()
	b=fixture("rock_tomb",true)
	hp=b.enemy.hp
	cast(b)
	ck(b.enemy.hp<hp,"rock damage")
	ck(b.enemy.stages.speed==-1,"rock speed -1")
	b.free()
	b=fixture("ice_spinner",true)
	b.terrain.queue(b.player,"grass");b._apply_frame_effects()
	hp=b.enemy.hp
	cast(b)
	ck(b.enemy.hp<hp,"ice long distance hit")
	ck(b.terrain.kind=="","ice removes grass")
	ck(b.player.pp_spent[0]==1,"ice PP")
	b.free()
	b=fixture("nasty_plot")
	cast(b)
	ck(b.player.stages.special_attack==2,"plot boosts")
	b.free()
	b=fixture("reflect")
	cast(b)
	ck(b._screens[0].has("反射壁") and int(b._screen_totals[0].get("反射壁"))==3000,"reflect duration 50s")
	b.free()
	print("PAC MECHANICS ",checks-failures,"/",checks," passed")
	quit(int(failures>0))
