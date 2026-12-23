extends SceneTree

const AREA := "res://scenes/playtest/bulldoze_area.gd"
const Layout = preload("res://scenes/playtest/arena_art.gd")
const Art = preload("res://scenes/playtest/bulldoze_art.gd")
const Technique = preload("res://scenes/playtest/close_technique_effect.gd")
const Battle = preload("res://scenes/playtest/battle.tscn")
const Roster = preload("res://scripts/playtest/roster.gd")
const FLOOR := Layout.FLOOR
const CENTER := FLOOR.position + FLOOR.size * 0.5
const EDGE := Vector2(CENTER.x, FLOOR.position.y)
const CORNER := FLOOR.position

var failures := 0


class PlanView:
	func screen_point(point: Vector2) -> Vector2:
		return point


func _initialize() -> void:
	run.call_deferred()


func run() -> void:
	if not ResourceLoader.exists(AREA):
		printerr("Missing caster-centered Bulldoze area")
		quit(1)
		return
	var area := load(AREA)
	var move := {"close_vfx": "bulldoze", "reach": 340.0}
	check(area.reach({"reach": 70.0}, CORNER) == 70.0 and area.reach({}, CORNER) == 0.0,
		"must not alter other moves")
	for x: float in [0.0, 69.5, 250.0, 340.0, FLOOR.size.x * 0.5, FLOOR.size.x]:
		for y: float in [0.0, 41.25, 250.0, 339.0, FLOOR.size.y * 0.5, FLOOR.size.y]:
			var point := CORNER + Vector2(x, y)
			var radius: float = area.reach(move, point)
			var fx: Dictionary = area.project(PlanView.new(), point, radius)
			fx.merge({"ground": point, "origin": point + Vector2.RIGHT * 10,
				"radius": radius, "scale": 1.0, "phase": "windup", "progress": 0.5})
			var warning := Art.geometry(fx)
			if warning.is_empty():
				check(false, "no warning at " + str(point))
				continue
			# Measure the actual painted area independently of the reach solver.
			var fraction := polygon_area(warning[0].points) / FLOOR.get_area()
			check(fraction >= 0.25 and fraction < 0.26, str([point, radius, fraction]))
			if point in [CENTER, EDGE, CORNER]:
				print("Bulldoze ", point, " r=", radius, " visible=", fraction * 100, "%")
			check_draw(warning, point)
			fx.phase = "cast"
			for progress: float in [0.0, 0.38, 0.8]:
				fx.progress = progress
				var stomp := Art.geometry(fx)
				check_draw(stomp, point)
				if progress == 0.0:
					check(stomp[0].points == warning[0].points, "cast and warning differ")
	if not "--pure" in OS.get_cmdline_user_args():
		for dusk in [false, true]:
			for point: Vector2 in [CENTER, EDGE, CORNER]:
				for extra: float in [0.0, 1.0]:
					test_battle(area, dusk, point, extra)
	print("bulldoze_area: ", failures, " failed")
	# Allow the dummy audio driver to drain voices from the last battle.
	await create_timer(0.5).timeout
	quit(int(failures > 0))


func polygon_area(points: PackedVector2Array) -> float:
	var twice := 0.0
	for i in points.size():
		twice += points[i - 1].cross(points[i])
	return absf(twice) * 0.5


func check_draw(ops: Array, point: Vector2) -> void:
	for op in ops:
		if Geometry2D.triangulate_polygon(op.points).is_empty():
			check(false, "undrawable shape near " + str(point))
			return
		for vertex: Vector2 in op.points:
			if not FLOOR.grow(0.01).has_point(vertex):
				check(false, "outside court at " + str(vertex))
				return


func test_battle(area: Script, dusk: bool, point: Vector2, extra: float) -> void:
	var b := Battle.instantiate()
	b.get_node("Arena").dusk = dusk
	root.add_child(b)
	b.set_physics_process(false)
	b.setup(34, 252)
	b.finish_entrance()
	var move: Dictionary = Roster.get_move("bulldoze")
	var radius: float = area.reach(move, point)
	var slot: int = b.player.species.moves.find("bulldoze")
	b.player.position = point
	b.player.facing = Vector2.RIGHT
	b.enemy.position = point + Vector2.RIGHT * (radius + extra)
	b.player.ability_id = 0
	b.enemy.ability_id = 0
	b.hit_rng.seed = 0
	b.condition_rng.seed = 0
	var before: int = b.enemy.hp
	var warned := false
	var cast := false
	for tick in 24:
		b.advance(Vector2.ZERO, false, [slot] if tick == 2 else [])
		while b.impact_beat.step(): pass
		if tick == 10:
			var windup := Technique.windup(b.player, move, b.frame_number)
			warned = check_projection(b.world_view, windup, radius, point)
		for burst in b.bursts:
			if burst.get("style") == "bulldoze" and burst.phase == "cast" and burst.left == burst.max:
				cast = tick == 16 and check_projection(b.world_view, burst, radius, point)
	var hit := extra == 0.0
	check(warned and cast and before - b.enemy.hp == (19 if hit else 0)
		and b.enemy.stages.speed == (-1 if hit else 0), str(["battle", dusk, point, radius, extra]))
	b.free()


func check_projection(view, data: Dictionary, radius: float, point: Vector2) -> bool:
	if data.is_empty() or data.reach != radius or data.ground_point != point:
		return false
	var fx := Technique.project(view, data)
	if fx.rim.size() != 48 or fx.get("court", []).size() != 4:
		return false
	for i in 48:
		var expected: Vector2 = view.screen_point(point + Vector2.from_angle(i * TAU / 48.0) * radius)
		if not fx.rim[i].is_equal_approx(expected):
			return false
	for op in Art.geometry(fx):
		for vertex: Vector2 in op.points:
			if not Geometry2D.is_point_in_polygon(vertex.move_toward(view.screen_point(CENTER), 0.1), fx.court):
				return false
	return true


func check(passed: bool, message: String) -> void:
	if not passed:
		if failures < 10: printerr(message)
		failures += 1
