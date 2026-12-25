extends SceneTree
const B=preload("res://scenes/playtest/battle.tscn")
const R=preload("res://scripts/playtest/roster.gd")
const Clash=preload("res://scenes/playtest/ranged_clash_effect.gd")
const KEYS=["dark_pulse","water_pulse","dragon_pulse"]
var checks:=0
var failures:=0
var out:=""
func _initialize()->void: run.call_deferred()
func check(ok:bool,s:String)->void:
	checks+=1
	if not ok: failures+=1; printerr("FAIL ",s)
func frame(b, name:String)->void:
	if DisplayServer.get_name()=="headless" or out.is_empty():return
	b._sync_view();b.hud.refresh()
	for i in 2:await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join(name+".png"))
func equip(f,k:String)->void:
	var m:=R.get_move(k)
	f.moves[0]=m; f.pp_left[0]=int(m.pp);f.pp_max[0]=int(m.pp)
func fixture(k:String):
	var b=B.instantiate()
	root.add_child(b);b.set_physics_process(false);b.setup(658,143);b.finish_entrance()
	b.player.position=Vector2(330,560);b.enemy.position=Vector2(1430,560)
	b.player.ability_id=0;b.enemy.ability_id=0
	equip(b.player,k)
	for i in 100:
		b.hit_rng.seed=i
		if b.hit_rng.randi_range(1,100)<70:b.hit_rng.seed=i;break
	return b
func run()->void:
	if DisplayServer.get_name()!="headless":
		root.size=Vector2i(896,640)
		if OS.get_cmdline_user_args().size():out=OS.get_cmdline_user_args()[0];DirAccess.make_dir_recursive_absolute(out)
	await process_frame
	for k: String in KEYS:
		var m:=R.get_move(k)
		check(m.pulse_frames.resource_path.ends_with(k.get_slice("_",0)+"-pulse-type-rings.png"),k+" dedicated palette")
		check(Clash._is_sustained(m),k+" sustained clash marker")
		var b=fixture(k);var pp:int=b.player.pp_left[0];var hp:int=b.enemy.hp;var hit:=false;var flight:=false
		for i in 120:
			while b.impact_beat.step():pass
			b.advance(Vector2.ZERO,false,[0] if i==2 else [],Vector2.ZERO)
			for shot in b.projectiles:
				if shot.source==b.player and not flight and shot.position.distance_to(b.player.position)>430:
					flight=true;await frame(b,k+"_flight")
			if b.enemy.hp<hp and not hit:
				hit=true;await frame(b,k+"_hit")
		check(hit and flight,k+" actual flight and damage")
		check(b.player.pp_left[0]==pp-1,k+" PP decremented once")
		b.free();await process_frame
		b=fixture(k);equip(b.enemy,"dark_pulse")
		var held:=0
		for i in 260:
			while b.impact_beat.step():pass
			b.advance(Vector2.ZERO,false,[0] if i==2 else [],Vector2.ZERO,[0] if i==2 else [])
			if not b.ranged_clashes.is_empty():
				held+=1
				if held==36:await frame(b,k+"_clash")
		check(held==b.RANGED_CLASH_FRAMES,k+" 150 clash frames")
		b.free();await process_frame
	for k in ["disarming_voice","vacuum_wave"]:
		check(not R.get_move(k).has("pulse_frames") and R.get_move(k).get("voice_vacuum_speed",false),k+" independent art, not a pulse-family move")
	print("PULSE PALETTES: ",checks," checks ",failures," failures")
	quit(1 if failures else 0)
