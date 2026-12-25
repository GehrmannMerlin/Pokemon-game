extends SceneTree
## Real battle scene hits, item state, substitutes, actual recall and native roster API.
const B = preload("res://scenes/playtest/battle.tscn")
const R = preload("res://scripts/playtest/roster.gd")
const I = preload("res://scripts/playtest/held_items.gd")
var checks := 0
var errors := 0
func _initialize()->void: run.call_deferred()
func ck(ok:bool,n:String)->void:
	checks+=1
	if not ok: errors+=1;printerr("FAIL #229/282/369: ",n)
func setup():
	var b=B.instantiate()
	root.add_child(b);b.set_physics_process(false)
	var a:Array[int]=[9,7,260];var e:Array[int]=[260,9];var ids:Array[int]=[]
	b.setup_teams(a,e,R.DEFAULT_NATURE,ids,ids,{},{});b.finish_entrance()
	b.enemy.ability_id=0;b.player.ability_id=0;b.crit_rng.seed=321
	return b
func hit(b,k:String,source=null,dodged:=false)->Dictionary:
	if source==null:source=b.player
	var target=b.enemy if source==b.player else b.player
	var h={"source":source,"target":target,"move":R.get_move(k).duplicate(true),"cast":{},"toward_impact":Vector2.RIGHT}
	b._apply_hit(h,false,source.hp,dodged)
	return h
func tick(b,n:=1)->void:
	for i in n:
		while b.impact_beat.step():pass
		b.advance(Vector2.ZERO,false,[],Vector2.ZERO,[],false)
func run()->void:
	var b=setup()
	if not b.get("_ten_secondary"):
		ck(false,"native battle has no ten-move resolver");b.free();quit(1);return
	var x=b._ten_secondary
	var m=R.get_move("knock_off")
	var target=b.enemy;var source=b.player
	b._give_held_item(target,"leftovers")
	var snap={}
	ck(x.power_factor(target,m,snap)==1.5,"removable activates power")
	target.ability_id=60;ck(x.power_factor(target,m,{})==1.5,"sticky hold does not negate bonus")
	hit(b,"knock_off");ck(I.normalize_id(target.held_item)=="leftovers","living Sticky Hold retains item")
	target.hp=target.panel[0];source.ability_id=104;hit(b,"knock_off")
	ck(target.held_item=="" and x.power_factor(target,m,{})==1,"Mold Breaker removes")
	b._give_held_item(target,"leftovers");target.ability_id=0;target.substitute_hp=500
	var hp:int=target.hp
	hit(b,"knock_off");ck(target.hp==hp and target.substitute_hp<500 and I.normalize_id(target.held_item)=="leftovers","substitute not disarmed")
	target.substitute_hp=0;var t=target.species.duplicate(true);t.id=493;target.species=t
	b._give_held_item(target,"flameplate")
	ck(x.power_factor(target,m,{})==1.0,"Arceus plate no power boost")
	hit(b,"knock_off");ck(I.normalize_id(target.held_item)=="flameplate","Arceus cannot lose bound plate")
	b.free()
	b=setup();source=b.player;target=b.enemy
	b._hazards[0]={"spikes":3,"stealth_rock":1,"toxic_spikes":2,"not_a_hazard":2};b._hazards[1]={"spikes":1}
	source.effects["寄生种子"]=900;source.pulses["寄生种子"]=566
	source.effects["束缚"]=700;source.pulses["束缚"]=505;source.bind_slow=30;source.bound_frames=100
	source.effects["黑色目光"]=333
	hit(b,"rapid_spin",null,true)
	ck(source.effects.has("束缚") and source.stages.speed==0 and b._hazards[0].size()==4,"dodge no cleanup nor speed")
	target.substitute_hp=500;hit(b,"rapid_spin");b._apply_frame_effects()
	ck(target.substitute_hp<500 and not source.effects.has("束缚") and not source.effects.has("寄生种子") and source.bound_frames==0 and not source.pulses.has("寄生种子"),"real sub hit clears existing native bind, seed, timers")
	ck(b._hazards[0]=={"not_a_hazard":2} and b._hazards[1]=={"spikes":1} and source.effects.has("黑色目光"),"only own supported hazards cleared")
	ck(int(source.stages.speed)==1,"one speed stage, not two")
	b.free()
	b=setup();x=b._ten_secondary;source=b.player;target=b.enemy
	hit(b,"u_turn",null,true);x.tick(b);ck(not x.has_choice(b),"dodged attack does not pivot")
	source.effects["束缚"]=600;b.switch_left=999
	hit(b,"u_turn");x.tick(b)
	ck(x.has_choice(b) and b.can_switch_party() and b._trainer_entrance.swaps[0].is_empty(),"player chooses rather than automatic")
	ck(not b.switch_player_to_slot(0) and x.has_choice(b),"invalid slot does not spend pivot")
	ck(b.switch_player_to_slot(2) and b._trainer_entrance.swaps[0].get("slot",-1)==2,"valid native switch bypasses voluntary cooldown and bind")
	tick(b,135);ck(b.player==b.player_party[2] and b.player!=source,"actual roster change after native recall")
	b.free()
	b=setup();x=b._ten_secondary;source=b.player
	for f in b.player_party:
		if f!=source:f.hp=0
	hit(b,"u_turn");x.tick(b)
	ck(not x.has_choice(b) and b._trainer_entrance.swaps[0].is_empty(),"no eligible bench -> hit only")
	b.free()
	b=setup();x=b._ten_secondary;target=b.enemy
	hit(b,"u_turn",target);x.tick(b);ck(not x.has_choice(b) and b._trainer_entrance.swaps[1].get("slot",-1)==1,"AI uses actual roster, does not ask player")
	b.free()
	b=setup();x=b._ten_secondary;target=b.enemy;source=b.player
	b._status_guards[target]={"start":0,"until":9999,"locked_until":9999,"hit":-10,"direction":Vector2.LEFT}
	b._give_held_item(target,"leftovers");b._hazards[0]={"spikes":1}
	var gh:int=target.hp
	hit(b,"rapid_spin");hit(b,"knock_off");hit(b,"u_turn");x.tick(b)
	ck(gh==target.hp and not x.has_choice(b) and b._hazards[0]=={"spikes":1} and I.normalize_id(target.held_item)=="leftovers","native guard blocks all three outcomes")
	b.free()
	b=setup();x=b._ten_secondary;source=b.player;target=b.enemy
	b._give_held_item(target,"ejectbutton");hit(b,"u_turn");b._resolve_item_swaps();x.tick(b)
	ck(not x.has_choice(b) and b._trainer_entrance.swaps[1].get("slot",-1)==1,"Eject Button's completed native switch supersedes U-turn")
	b.free()
	b=setup();x=b._ten_secondary;source=b.player;target=b.enemy
	b._give_held_item(target,"redcard");hit(b,"u_turn");b._resolve_item_swaps();x.tick(b)
	ck(not x.has_choice(b) and not b._trainer_entrance.swaps[0].is_empty(),"Red Card resolves instead of a second choice")
	b.free()
	b=setup();x=b._ten_secondary;source=b.player;target=b.enemy
	target.hp=1;hit(b,"u_turn");x.tick(b)
	ck(x.has_choice(b),"KOing the foe with remaining bench still grants pivot")
	b.free()
	b=setup();x=b._ten_secondary;source=b.player;target=b.enemy
	b._give_held_item(target,"leftovers");target.ability_id=84
	hit(b,"knock_off")
	ck(target.held_item=="" and target.unburden_active,"true item loss engages Unburden")
	var drops:=0
	for e in b.held_item_event_log:
		if e.get("cause","")=="knock_off_removed":drops+=1
	hit(b,"knock_off")
	var drops2:=0
	for e in b.held_item_event_log:
		if e.get("cause","")=="knock_off_removed":drops2+=1
	ck(drops==1 and drops2==1,"one true drop event, no second fake item")
	b.free()

	b=setup();source=b.player;target=b.enemy
	source.ability_id=125
	source.effects["寄生种子"]=900;source.effects["束缚"]=700
	b._hazards[0]={"spikes":1}
	target.substitute_hp=500
	hit(b,"rapid_spin");b._apply_frame_effects()
	ck(target.substitute_hp<500 and source.effects.has("束缚") and source.effects.has("寄生种子") and b._hazards[0].has("spikes") and int(source.stages.speed)==0,"Sheer Force boosted hit vs substitute suppresses speed and cleanup")
	target.substitute_hp=0
	var hh:int=target.hp
	var h:Dictionary=hit(b,"rapid_spin")
	b._queue_hit_stages(h);b._apply_frame_effects()
	ck(target.hp<hh and source.effects.has("束缚") and source.effects.has("寄生种子") and b._hazards[0].has("spikes") and int(source.stages.speed)==0,"Sheer Force boosted body hit suppresses speed and cleanup")
	b.free()
	print("TEN SECONDARY: ",checks," checks, ",errors," failures")
	quit(0 if errors==0 else 1)
