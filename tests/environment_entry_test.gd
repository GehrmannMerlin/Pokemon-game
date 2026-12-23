extends SceneTree
const Battle = preload("res://scenes/playtest/battle.tscn")
const Roster = preload("res://scripts/playtest/roster.gd")
const Entrance = preload("res://scenes/playtest/trainer_entrance.gd")
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL ", label)

func step(b, count: int) -> void:
	for i in count: b.advance(Vector2.ZERO,false,[])

func snapshot(b,label: String) -> void:
	b._sync_view()
	b.hud.refresh()
	for i in 3: await process_frame
	await RenderingServer.frame_post_draw
	var path := OS.get_environment("TEMP").path_join("environment-"+label+".png")
	root.get_texture().get_image().save_png(path)

func run() -> void:
	var b = Battle.instantiate()
	root.add_child(b)
	b.set_physics_process(false)
	var us: Array[int] = [382,252]
	var them: Array[int] = [812,255]
	var skills: Array[int] = [229,0]
	var defaults: Array[int] = []
	b.setup_teams(us,them,Roster.DEFAULT_NATURE,defaults,skills)
	check(b.weather.kind == "" and b.terrain.kind == "","no environment during introduction")
	b._entrance_time = Entrance.release_time(0)+0.01
	b._update_entrance_view()
	check(b.weather.kind == "" and b.terrain.kind == "","wait for both leads")
	b.finish_entrance()
	check(b.field_effects.current.opacity == 0.0 and b.weather_effects.current.opacity == 0.0,"start transparent")
	if DisplayServer.get_name() != "headless":
		for n in [1,24,48,75,120]:
			step(b,n-b.frame_number)
			await snapshot(b,str(n))
		b.terrain.queue(b.player,"electric")
		b._queue_weather(b.enemy,"sun")
		b._apply_frame_effects()
		step(b,32)
		await snapshot(b,"replace")
		step(b,95)
		await snapshot(b,"sun")
		b.free()
		quit(int(failures>0))
		return
	for pass_index in 3:
		print("entry ",pass_index," ",b.player.ability_id," ",b.enemy.ability_id," ",b.weather.kind," ",b.terrain.kind," ",b.frame_number)
		check(b.weather.kind == "rain" and b.terrain.kind == "grass","entry %d" % pass_index)
		check(b.weather.expires == b.terrain.expires and b.weather.expires > b.frame_number + 2900,"fresh duration")
		if pass_index == 2: break
		step(b,24)
		check(b.weather_effects.current.density > 0.0 and b.weather_effects.current.density < 1.0,"rain building")
		check(b.field_effects.current.radius > 0 and b.field_effects.current.radius < b.field_effects.current.reach,"expanding")
		check(b.terrain.origin == b.enemy.position,"anchored at owner")
		step(b,2976)
		check(b.weather.kind == "" and b.terrain.kind == "","expiry")
		check(b.switch_player_to_slot(1),"switch away")
		b._begin_swap(1,1)
		step(b,Entrance.READY+b.SWITCH_COOLDOWN)
		check(b.switch_player_to_slot(0),"switch back")
		b._begin_swap(1,0)
		step(b,Entrance.SOLID-1)
		check(b.weather.kind == "" and b.terrain.kind == "","before materialization")
		step(b,1)
	step(b,Entrance.READY)
	var first_end: int = b.terrain.expires
	b.weather.clear()
	step(b,1)
	check(b.weather.kind == "","no restart while staying in")
	b.switch_left = 0
	check(b.switch_player_to_slot(1),"single side out")
	step(b,b.SWITCH_COOLDOWN)
	check(b.switch_player_to_slot(0),"single side back")
	step(b,Entrance.SOLID)
	check(b.weather.kind == "rain" and b.terrain.expires == first_end,"one side refresh only")
	step(b,Entrance.READY)
	b.enemy.ability_id = 256
	step(b,1)
	b.weather.clear()
	step(b,2)
	check(b.weather.kind == "" and b.player.gas_suppressed,"suppression")
	b.enemy.ability_id = 0
	step(b,1)
	check(b.weather.kind == "rain","suppression lifted")
	b.free()
	b = Battle.instantiate()
	root.add_child(b)
	b.set_physics_process(false)
	b.setup_teams(them,us,Roster.DEFAULT_NATURE,skills)
	b._skip_entrance_requested = true
	b._physics_process(1.0/60)
	check(b.weather.kind == "rain" and b.terrain.kind == "grass","skip intro")
	step(b,3000)
	check(b.switch_player_to_slot(1),"grass holder leaves alone")
	step(b,b.SWITCH_COOLDOWN)
	check(b.switch_player_to_slot(0),"grass holder returns alone")
	step(b,Entrance.SOLID)
	check(b.terrain.kind == "grass" and b.weather.kind.is_empty(),"player grassy surge returns independently")
	step(b,Entrance.READY)
	b.player.hp = 0
	step(b,Entrance.READY+35)
	check(b.player_party_slot == 1,"forced replacement")
	b.free()
	for combination in [[2,"rain",229,"grass"],[45,"sand",227,"psychic"],[70,"sun",228,"fairy"],[117,"snow",226,"electric"]]:
		b = Battle.instantiate()
		root.add_child(b)
		b.set_physics_process(false)
		b.setup_teams(us,them,Roster.DEFAULT_NATURE)
		b.player_party[1].ability_id = combination[0]
		b.enemy_party[1].ability_id = combination[2]
		b.finish_entrance()
		b.player.hp = 0
		b.enemy.hp = 0
		step(b,33+Entrance.SOLID-1)
		check(b.weather.kind == "rain" and b.terrain.kind.is_empty(),"no early replacement")
		step(b,1)
		check(b.weather.kind == combination[1] and b.terrain.kind == combination[3],"forced entry "+combination[1])
		step(b,42)
		check(b.field_effects.current.radius > 0 and b.weather_effects.current.opacity > 0,"visible transition")
		b.free()
	# Let queued transition layers and audio players finish freeing.
	await process_frame
	await process_frame
	print("ENTRY FAILURES ",failures)
	quit(int(failures>0))
