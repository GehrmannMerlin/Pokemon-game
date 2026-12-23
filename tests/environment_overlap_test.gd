extends SceneTree
const Battle = preload("res://scenes/playtest/battle.tscn")
const Roster = preload("res://scripts/playtest/roster.gd")
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL ",label)

func snap(b,label: String) -> void:
	if DisplayServer.get_name() == "headless": return
	for j in 3: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OS.get_environment("TEMP").path_join("overlap-"+label+".png"))

func run() -> void:
	for floor_case in [false,true]:
		for reverse in [false,true]:
			var b = Battle.instantiate()
			root.add_child(b)
			b.set_physics_process(false)
			var left: Array[int] = [383,252]
			var right: Array[int] = [382,255]
			var defaults: Array[int] = []
			b.setup_teams(left,right,Roster.DEFAULT_NATURE,defaults,defaults,
				{383:"ironball"} if reverse else {383:"heatrock"}, {382:"damprock"} if reverse else {382:"ironball"})
			if floor_case:
				b.player.ability_id = 229
				b.enemy.ability_id = 226
			var layer = b.field_effects if floor_case else b.weather_effects
			var state = b.terrain if floor_case else b.weather
			var quick := "grass" if floor_case else "sun"
			var slow := "electric" if floor_case else "rain"
			var lead := slow if reverse else quick
			var winner := quick if reverse else slow
			check(layer.current.is_empty(),"hidden before entry")
			var rng_before: int = b.hit_rng.state
			b.finish_entrance()
			check(b.hit_rng.state == rng_before,"independent tie rolls")
			check(state.kind == winner and state.expires == 3000,"slower side and duration")
			check(layer.current.kind == lead,"faster effect first")
			for tick in [48,74,98,170]:
				while b.frame_number < tick: b.advance(Vector2.ZERO,false,[])
				check(state.kind == winner and state.expires == 3000,"stable winner")
				if tick == 48:
					check(layer.current.kind == lead and layer.current.opacity > 0.4,"visible lead")
				elif tick == 170:
					check(layer.current.kind == winner and layer.outgoing.is_empty(),"settled")
				else:
					check(layer.current.kind == winner and layer.outgoing.kind == lead,"visible overlap")
					if floor_case: check(layer.current.source != layer.outgoing.source,"separate origins")
				if not reverse: await snap(b,("field" if floor_case else "sky")+str(tick))
			# Reverse speeds on re-entry. Test both a cleared field and an
			# existing effect identical to what the faster lead would start.
			b._begin_swap(0,1)
			b._begin_swap(1,1)
			for n in 70: b.advance(Vector2.ZERO,false,[])
			if reverse:
				state.clear()
				for n in 50: b.advance(Vector2.ZERO,false,[])
			b.player_party[0].held_item = "炽热岩石" if reverse else "黑色铁球"
			b.enemy_party[0].held_item = "黑色铁球" if reverse else "潮湿岩石"
			b._begin_swap(0,0)
			b._begin_swap(1,0)
			for n in 70: b.advance(Vector2.ZERO,false,[])
			check(state.kind == lead and state.expires-state.start_frame == 3000,"simultaneous return")
			if reverse:
				check(layer.current.kind == winner,"previously slower now leads")
			else:
				check(layer.outgoing.kind == winner and layer.current.kind == lead,"no duplicate restart")
			for n in 55: b.advance(Vector2.ZERO,false,[])
			check(layer.current.kind == lead,"second pass takeover")
			b.free()
	var tied = Battle.instantiate()
	root.add_child(tied)
	tied.set_physics_process(false)
	var team: Array[int] = [252]
	tied.setup_teams(team,team,Roster.DEFAULT_NATURE)
	tied.finish_entrance()
	var outcomes := {}
	var hit_state: int = tied.hit_rng.state
	tied.environment_rng.seed = 414
	for j in 32:
		var events: Array[Dictionary] = [{"speed":100,"side":0},{"speed":100,"side":1}]
		tied._order_environment_events(events)
		outcomes[events[0].side] = true
	check(outcomes.size() == 2 and tied.hit_rng.state == hit_state,"independent tie break")
	tied.free()
	print("OVERLAP FAILURES ",failures)
	quit(int(failures>0))
