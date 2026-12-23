extends SceneTree
const Main = preload("res://scenes/playtest/main.tscn")
const Battle = preload("res://scenes/playtest/battle.tscn")
const Roster = preload("res://scripts/playtest/roster.gd")
var errors := 0

func _initialize() -> void:
	run.call_deferred()

func verify(ok: bool,label: String) -> void:
	if not ok:
		errors += 1
		printerr("FAIL ",label)

func fixture(id: String,sky: String,far := false):
	var b = Battle.instantiate()
	root.add_child(b)
	b.set_physics_process(false)
	var ids: Array[int] = [252]
	b.setup_teams(ids,ids,Roster.DEFAULT_NATURE)
	b.finish_entrance()
	b.player.ability_id = 0
	b.enemy.ability_id = 0
	b.player.moves[0] = Roster.get_move(id)
	b.player.reset_pp()
	b.player.position = b.FLOOR.position+Vector2(30,30) if far else Vector2(800,600)
	b.enemy.position = b.FLOOR.end-Vector2(30,30) if far else Vector2(839,600)
	b.terrain.queue(b.player,sky)
	b._apply_frame_effects()
	b.weather.start("rain",0)
	return b

func cast(b) -> void:
	b.advance(Vector2.ZERO,false,[0])
	for i in 100: b.advance(Vector2.ZERO,false,[])

func run() -> void:
	var main = Main.instantiate()
	root.add_child(main)
	for key in [KEY_F8,KEY_F9,KEY_F10]:
		var event := InputEventKey.new()
		event.pressed = true
		event.keycode = key
		main._unhandled_key_input(event)
		var trial = main.current_view
		trial.set_physics_process(false)
		trial.finish_entrance()
		for f in trial.player_party + trial.enemy_party:
			for move in f.moves: verify(not move.is_empty(),"trial loadout")
		verify(trial.terrain.kind == ("" if key == KEY_F10 else "electric"),"entry %s" % key)
		trial.advance(Vector2.ZERO,false,[0])
		if DisplayServer.get_name() != "headless":
			trial._sync_view()
			trial.hud.refresh()
			for i in 4: await process_frame
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("user://terrain-trial-%s.png" % key)
			print("preview ",ProjectSettings.globalize_path("user://terrain-trial-%s.png" % key))
		for j in 70: trial.advance(Vector2.ZERO,false,[])
		main._show_selection()
	main.free()
	var b = fixture("electric_terrain","electric")
	var a = b.player
	var t = b.terrain
	var base: int = a.panel[5]
	verify(is_equal_approx(t.stat_factor(a,"special_attack",289),4.0/3.0),"hadron")
	verify(t.adapt(a,b.enemy,Roster.get_move("psyblade")).power == 120,"blade")
	verify(t.adapt(a,b.enemy,Roster.get_move("rising_voltage")).power == 140,"voltage")
	b.enemy.ability_id = 26
	verify(t.adapt(a,b.enemy,Roster.get_move("rising_voltage")).power == 70,"floating target")
	b.enemy.ability_id = 0
	a.ability_id = 26
	verify(t.adapt(a,b.enemy,Roster.get_move("psyblade")).power == 120,"air blade")
	verify(t.adapt(a,b.enemy,Roster.get_move("terrain_pulse")).type == "normal","air pulse")
	a.ability_id = 207
	t.sync(b)
	verify(a.panel[5] == 2*base,"surfer")
	a.ability_id = 250
	t.sync(b)
	verify(a.battle_types == ["electric"] and a.panel[5] == base,"mimic")
	a.ability_id = 282
	a.stages.speed = 6
	b._update_effective_speed(a)
	t.sync(b)
	verify(a.quark_stat == "speed" and a.panel[5] == 6*base,"quark")
	t.remove(b)
	verify(a.quark_stat == "" and a.panel[5] == 4*base,"quark end")
	b._give_held_item(a,"boosterenergy")
	t.sync(b)
	verify(a.booster_active and a.held_item == "","booster")
	a.ability_id = 306
	t.stellar_form_entered(b,a)
	verify(b.weather.kind == "" and t.kind == "","zero")
	b.free()
	for pair in [["rising_voltage","electric"],["terrain_pulse","grass"],["expanding_force","psychic"],["nature_power","electric"],["secret_power","grass"],["psyblade","electric"],["grassy_glide","grass"],["misty_explosion","fairy"],["ice_spinner","grass"],["steel_roller","grass"],["defog","grass"],["floral_healing","grass"],["camouflage","psychic"]]:
		var id: String = pair[0]
		b = fixture(id,pair[1],id in ["rising_voltage","terrain_pulse","expanding_force","nature_power","secret_power"])
		if id == "floral_healing": b.enemy.hp = 1
		if id == "defog": b._set_screen(b.enemy,"反射壁")
		cast(b)
		match id:
			"defog": verify(b.enemy.stages.evasion == -1 and b._screens[1].is_empty(),"defog")
			"floral_healing": verify(b.enemy.hp == 1+roundi(b.enemy.panel[0]*2.0/3),"heal")
			"camouflage": verify(b.player.battle_types == ["psychic"],"camouflage")
			_: verify(b.enemy.hp < b.enemy.panel[0],id+" damage")
		if id in ["defog","steel_roller","ice_spinner"]:
			verify(b.terrain.kind == "" and b.weather.kind == "rain",id+" clears only terrain")
		if id == "misty_explosion": verify(b.player.hp == 0,"self KO")
		b.free()
	for pair in [["max_lightning","electric"],["max_overgrowth","grass"],["max_mindstorm","psychic"],["max_starfall","fairy"],["genesis_supernova","psychic"],["splintered_stormshards",""],["wind_rage",""]]:
		b = fixture(pair[0],"electric" if pair[1] != "electric" else "grass",true)
		cast(b)
		verify(b.terrain.kind == pair[1] and b.weather.kind == "rain",pair[0])
		b.free()
	b = fixture("grassy_glide","grass")
	verify(b.terrain.stat_factor(b.player,"defense",179) == 1.5,"pelt")
	verify(b.terrain.priority(b.player,b.player.moves[0]) == 1,"glide priority")
	verify(b.terrain.adapt(b.player,b.enemy,Roster.get_move("terrain_pulse")).power == 100,"pulse")
	b.free()
	b = fixture("ice_spinner","electric")
	b.enemy.ability_id = 269
	cast(b)
	verify(b.terrain.kind == "","spinner removes terrain on contact")
	b.free()
	b = fixture("quick_attack","electric")
	b.enemy.ability_id = 269
	cast(b)
	verify(b.terrain.kind == "grass","seed sower")
	b.free()
	b = fixture("misty_explosion","fairy")
	b.enemy.ability_id = 6
	cast(b)
	verify(b.player.hp == b.player.panel[0],"damp")
	b.free()
	b = fixture("steel_roller","")
	cast(b)
	verify(b.enemy.hp == b.enemy.panel[0],"roller fails")
	b.free()
	print("TERRAIN COMBOS FAILURES ",errors)
	quit(int(errors>0))
