extends SceneTree
## Real game simulation. Each drawn frame represents three genuine engine simulation
## ticks. The GIF is played at 20 Hz, while all omitted waiting ticks execute normally.
const Battle=preload("res://scenes/playtest/battle.tscn")
const Roster=preload("res://scripts/playtest/roster.gd")
const Catalog=preload("res://scripts/save/initial_catalog.gd")
const CASES := [[3,"vine_whip",22,9],[389,"giga_drain",202,9],[3,"leech_seed",73,143],
	[812,"wood_hammer",452,9],[6,"fire_spin",83,143],[395,"whirlpool",250,143]]
const CAST_AT:=21
const TICKS:=168
const STEP_DRAW:=3
var errors:Array[String]=[]
var fast:=false
func _initialize():
	_run.call_deferred()
func ck(ok:bool,msg:String)->void:
	if not ok:
		errors.append(msg)
		printerr("CAPTURE_ERROR ",msg)
func _run():
	fast="--dry" in OS.get_cmdline_user_args()
	root.size=Vector2i(896,640)
	var index:=0
	for c in CASES:
		if not fast: await process_frame
		var owner:int=c[0];var key:String=c[1];var id:int=c[2]
		var equipped:Array[String]=[key]
		var load:Dictionary=Catalog.validate_loadout(owner,equipped)
		ck(load.get("ok",false),key+" legal free route "+str(load))
		if not load.get("ok",false): break
		var b=Battle.instantiate();root.add_child(b)
		var players:Array[int]=[owner];var opponents:Array[int]=[c[3],260];var ab:Array[int]=[]
		b.setup_teams(players,opponents,Roster.DEFAULT_NATURE,ab,ab,{},{},[{"species_id":owner,"level":100,"moves":{"equipped":equipped}}])
		b.finish_entrance();b.set_physics_process(false)
		var f=b.player;var t=b.enemy
		for seed in range(1,256):
			b.hit_rng.seed=seed
			if b.hit_rng.randi_range(1,100)<=65:
				b.hit_rng.seed=seed;break
		b.condition_rng.seed=42;b.crit_rng.seed=311
		var orig:=Vector2(540,638);var goal:=Vector2(1160,600)
		match id:
			22: goal=Vector2(1120,669)
			202: orig=Vector2(480,690);goal=Vector2(1230,585)
			73: orig=Vector2(550,610);goal=Vector2(1100,648)
			452: goal=Vector2(1115,682)
			83: orig=Vector2(510,665);goal=Vector2(1160,593)
			250: orig=Vector2(550,645);goal=Vector2(1200,660)
		f.position=orig;t.position=goal;f.facing=orig.direction_to(goal);t.facing=-f.facing
		if id in [202,73]:
			# Legitimate fixture of an injured user, not a fabricated recovery event.
			f.hp=maxi(1,f.hp-240)
		b._sync_view();b.hud.refresh()
		var pre_hp:int=t.hp;var pre_user:int=f.hp;var pre_pp:int=f.pp_left[0]
		var last_hp:int=t.hp;var last_user:int=f.hp
		var contact:=-1;var contact_tick:=-1;var applied_frame:=-1
		var status:="寄生种子" if id==73 else "束缚" if id in [83,250] else ""
		var damage:Array=[];var changes:Array=[];var phases:Array[String]=[];var pulse_phases:Array[String]=[]
		var start:=Engine.get_frames_drawn();var n:=0
		var caster_px:Vector2=b.world_view.screen_point(f.position,14)
		var target_px:Vector2=b.world_view.screen_point(t.position,14)
		var shown_caster_px:=caster_px
		for ti in TICKS:
			var movement:=Vector2.ZERO
			if id in [22,452] and ti>=12 and ti<60:movement=Vector2.UP*.57
			if id in [83,250] and ti>=112 and ti<149:movement=Vector2.DOWN*.67
			if not b.impact_beat.step():
				b.advance(Vector2.ZERO,false,[0] if ti==CAST_AT else [],movement)
			if t.hp!=last_hp:
				damage.append({"ti":ti,"simulation":b.frame_number,"delta":t.hp-last_hp,"hp":t.hp})
				last_hp=t.hp
				if contact<0:contact=ti;contact_tick=b.frame_number
			if f.hp!=last_user:
				changes.append({"ti":ti,"simulation":b.frame_number,"delta":f.hp-last_user,"hp":f.hp})
				last_user=f.hp
			if status!="" and t.effects.has(status) and applied_frame<0:
				applied_frame=b.frame_number
				if contact<0:contact=ti;contact_tick=b.frame_number
			for fx in b._field_moves.flashes:
				if int(fx.id)==id and not String(fx.phase) in phases:phases.append(String(fx.phase))
			if contact==ti:
				target_px=b.world_view.screen_point(t.position,14)
				shown_caster_px=b.world_view.screen_point(f.position,14)
			if not fast and ti%STEP_DRAW==0:
				n+=1;await process_frame
		ck(f.pp_left[0]==pre_pp-1,key+" PP")
		ck(int(f.move_at(0).get("official_move_id",-1))==id,key+" correct move")
		ck(contact>=0,key+" authentic contact")
		ck((id==73 and damage.is_empty()) or (id!=73 and damage.size()==1 and t.hp<pre_hp),key+" actual damage "+str(damage))
		if id==202:ck(f.hp>pre_user and "drain" in phases,key+" genuine healing return receipt")
		if id==452:ck(f.hp<pre_user and "recoil" in phases,key+" genuine recoil receipt")
		if status!="":ck(t.effects.has(status) and b._field_moves.attached.get(t,{}).has(status),key+" native status and dedicated attachment present")
		if id in [83,250]:ck(b.voluntary_switch_block_reason(1)=="bind",key+" actual trap")
		var hp_impact:int=t.hp;var hp_user_impact:int=f.hp
		var p_start:=-1;var p_len:=0;var delta_t:=0;var delta_f:=0;var pulse_frame:=-1
		var pulse_px:=target_px
		if applied_frame>=0:
			var skip:=0
			# DO NOT assign timer/pulses fields. Every missing simulation tick executes
			# the game's normal frame loop, only the rendering of dead time is omitted.
			while int(t.pulses.get(status,-1))>18 and skip<620:
				if not b.impact_beat.step():
					b.advance(Vector2.ZERO,false,[],Vector2.ZERO)
				skip+=1
			ck(t.pulses.get(status,-1)==18,key+" true clock elapsed")
			b._sync_view()
			p_start=Engine.get_frames_drawn();var before_t:int=t.hp;var before_f:int=f.hp
			for step in 78:
				if not b.impact_beat.step():
					b.advance(Vector2.ZERO,false,[],Vector2.ZERO)
				for fx in b._field_moves.flashes:
					if int(fx.id)==id and not String(fx.phase) in pulse_phases:pulse_phases.append(String(fx.phase))
				if t.hp<before_t and pulse_frame<0:
					pulse_frame=b.frame_number
					pulse_px=b.world_view.screen_point(t.position,14)
				if not fast and step%STEP_DRAW==0:
					p_len+=1;await process_frame
			delta_t=t.hp-before_t;delta_f=f.hp-before_f
			ck(delta_t<0 and pulse_frame-applied_frame==600,key+" first 10-second real tick, frame "+str(pulse_frame-applied_frame))
			ck(f.pp_left[0]==pre_pp-1,key+" auto pulse no extra PP")
			if id==73:ck(delta_f>0 and "drain" in pulse_phases,key+" auto drain really healed using shared return art")
			if id in [83,250]:ck("tick" in pulse_phases,key+" real automatic tick visual")
		print("CAPTURE_RECEIPT ",JSON.stringify({"case":index,"key":key,"id":id,"source":owner,"target":int(c[3]),
			"start_frame":start,"initial_drawn":n,"impact_tick":contact,"actual_contact_frame":contact_tick,
			"initial_hp":pre_hp,"after_hit_hp":hp_impact,"initial_user_hp":pre_user,"after_hit_user_hp":hp_user_impact,
			"damage":damage,"user_change":changes,"phases":phases,"pulse_phases":pulse_phases,"before_pp":pre_pp,"after_pp":int(f.pp_left[0]),
			"applied_frame":applied_frame,"pulse_frame":pulse_frame,"pulse_start":p_start,"pulse_drawn":p_len,
			"pulse_hp":delta_t,"pulse_user_hp":delta_f,"caster":[caster_px.x,caster_px.y],
			"impact_source":[shown_caster_px.x,shown_caster_px.y],"target_px":[target_px.x,target_px.y],"pulse_px":[pulse_px.x,pulse_px.y]}))
		b.free();index+=1
	print("CAPTURE_COMPLETE cases=",index," errors=",errors)
	quit(0 if errors.is_empty() and index==CASES.size() else 1)
