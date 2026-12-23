extends SceneTree
const Battle = preload("res://scenes/playtest/battle.tscn")
const Roster = preload("res://scripts/playtest/roster.gd")
const Status = preload("res://scripts/playtest/battle_status.gd")
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool,label: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL ",label)

func run() -> void:
	var b = Battle.instantiate()
	root.add_child(b)
	b.set_physics_process(false)
	var team: Array[int] = [252]
	b.setup_teams(team,team,Roster.DEFAULT_NATURE)
	b.finish_entrance()
	var a = b.player
	var f = b.enemy
	var field = b.terrain
	var hits: Array[Dictionary] = []
	b._give_held_item(a,"terrainextender")
	b._give_held_item(f,"electricseed")
	b.weather.start("rain",0)
	var i := 0
	for id in ["electric_terrain","grassy_terrain","misty_terrain","psychic_terrain"]:
		var move := Roster.get_move(id)
		var weather_before: String = b.weather.kind
		b._release_status(a,f,move,hits)
		b._apply_frame_effects()
		check(field.kind == move.type and b.weather.kind == weather_before,"coexist "+id)
		check(field.expires == b.frame_number+4800,"extender")
		check(field.damage(a,f,move) == (1.0 if i==2 else 1.3),"boost")
		b.frame_number += 107
		if "--capture" in OS.get_cmdline_user_args():
			b.feedback_texts.clear()
			b.weather.start(["rain","sun","snow","sand"][i],b.frame_number)
			b.hud.refresh()
			b._sync_view()
			b.weather_effects.queue_redraw()
			b.ground_effects.queue_redraw()
			for j in 4: await process_frame
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("res://docs/"+id+".png")
		match i:
			0:
				check(f.stages.defense == 1,"seed")
				check(not Status.apply(b,f,"睡眠",a),"sleep")
				check(field.prevents(f,"瞌睡"),"yawn")
			1:
				f.hp -= 50
				var hp: int = f.hp
				b.frame_number = field.start_frame+600
				field.step(b)
				check(f.hp == mini(f.panel[0],hp+floori(f.panel[0]/16.0)),"heal")
				check(field.damage(a,f,{"type":"ground","name":"地震"}) == 0.5,"quake")
			2:
				for key in Status.MAJOR+["混乱"]:
					check(not Status.apply(b,f,key,a),key)
				check(field.damage(a,f,{"type":"dragon","name":"龙爪"}) == 0.5,"dragon")
			3:
				check(not b._apply_hit({"source":a,"target":f,"cast":{},"move":Roster.get_move("quick_attack")},false,a.hp),"priority")
				f.ability_id = 26
				check(not field.blocks(a,f,Roster.get_move("quick_attack")),"floating")
		var expiry: int = field.expires
		for sky in ["rain","sun","snow","sand"]:
			b.weather.start(sky,b.frame_number)
			check(field.kind == move.type and field.expires == expiry and b.weather.kind == sky,"independent "+sky+id)
		field.queue(a,move.type)
		field.resolve(b)
		check(field.expires == expiry,"duplicate does not refresh")
		i += 1
	b.weather.step(b.weather.expires)
	check(b.weather.kind == "" and field.kind == "psychic","weather expires alone")
	b.weather.start("snow",b.frame_number+3001)
	b.frame_number = field.expires
	field.step(b)
	check(field.kind == "" and b.weather.kind == "snow","terrain expires alone")
	b.free()
	for dex in [405,389,282,475]:
		b = Battle.instantiate()
		root.add_child(b)
		b.set_physics_process(false)
		team[0] = dex
		b.setup_teams(team,team,Roster.DEFAULT_NATURE)
		b.finish_entrance()
		var slot := 2 if dex == 405 else 3
		var selected = b.player.equipped_move(slot)
		check(selected.has("terrain"),"slot %d" % dex)
		b.weather.start("rain",b.frame_number)
		b.advance(Vector2.ZERO,false,[slot])
		for n in 40: b.advance(Vector2.ZERO,false,[])
		check(b.terrain.kind == selected.get("terrain","missing"),"real cast %d" % dex)
		check(b.terrain.expires-b.terrain.start_frame == 3000,"5 turns")
		check(b.weather.kind == "rain","rain survives cast")
		b.free()
	print("FIELD FAILURES ",failures)
	quit(int(failures>0))
