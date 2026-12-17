extends SceneTree

const Battle = preload("res://scenes/playtest/battle.tscn")
const Roster = preload("res://scripts/playtest/roster.gd")
const Area = preload("res://scenes/playtest/bulldoze_area.gd")
var failures := 0
var checks := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL ", label)


func _fixture():
	var b = Battle.instantiate()
	root.add_child(b)
	b.set_physics_process(false)
	var ours: Array[int] = [334, 258]
	var foes: Array[int] = [252, 255]
	b.setup_teams(ours, foes)
	b.finish_entrance()
	b.player.position = Vector2(450, 600)
	b.enemy.position = Vector2(1200, 600)
	return b


func _equip(b, key: String) -> void:
	# Plug registry moves into a fixed fixture. Inputs and release use real battle.advance.
	b.player.moves = b.player.moves.duplicate()
	b.player.moves[0] = Roster.get_move(key)
	b.player.reset_pp(true)
	b.player.stamina = b.player.max_stamina


func _frames(b, n: int) -> void:
	for i in n:
		b.advance(Vector2.ZERO, false, [])


func _cast(b) -> void:
	b.advance(Vector2.ZERO, false, [0])


func _hit(b, move: String, force_special := false) -> Dictionary:
	var m := Roster.get_move(move).duplicate()
	m.accuracy = 0
	if force_special: m.category = "special"
	var event := {"source":b.enemy,"target":b.player,"move":m,"toward_impact":Vector2.LEFT}
	b._apply_hit(event, false, b.enemy.hp)
	return event


func _run() -> void:
	var b = _fixture()
	_equip(b, "heal_pulse")
	b.player.hp = 20
	b.enemy.hp = 20
	var pp: int = b.player.pp_left[0]
	_cast(b)
	_frames(b, 60)
	_check(b.player.hp == 20 + floori(b.player.panel[0] * 0.25), "Heal Pulse heals caster once in singles")
	_check(b.enemy.hp == 20 and b.player.pp_left[0] == pp - 1, "Does not heal enemy, consumes one PP")
	b.free()

	b = _fixture()
	_equip(b, "aqua_ring")
	b.player.hp = 10
	var start: int = b.frame_number
	_cast(b)
	while b.player.last_move != "水流环" and b.frame_number < start + 60: _frames(b,1)
	_check(b.player.hp == 10, "Aqua Ring does not heal on cast")
	_frames(b, 179)
	_check(b.player.hp == 10, "Aqua Ring waits 3 seconds")
	_frames(b, 1)
	_check(b.player.hp == 10 + floori(b.player.panel[0] / 16.0), "First Aqua Ring tick")
	_frames(b, 541)
	_check(b.player.hp == 10 + floori(b.player.panel[0] / 16.0) * 4, "Aqua Ring heals four ticks")
	b.free()

	b = _fixture()
	_equip(b, "roost")
	b.player.hp = 10
	_cast(b)
	_frames(b, 10)
	_check(not b.player.battle_types.has("flying") and b.player.hp == 10, "Roost removes Flying while resting, not HP early")
	_frames(b, 50)
	_check(b.player.battle_types.has("flying") and b.player.hp == 10 + floori(b.player.panel[0] * 0.50), "Roost completes and restores Flying")
	b.free()
	b = _fixture()
	_equip(b, "roost")
	b.player.hp = 20
	_cast(b)
	_frames(b, 10)
	b.advance(Vector2.ZERO, false, [], Vector2.ZERO, [], false, true)
	_frames(b, 60)
	_check(b.player.hp == 20 and b.player.battle_types.has("flying"), "Shift cancels Roost without recovery")
	b.free()

	b = _fixture()
	_equip(b, "light_screen")
	_cast(b)
	while not b._screens[0].has("光墙") and b.frame_number < 90: _frames(b,1)
	_check(b._screens[0].get("光墙",0) == 3000, "Light Screen runs for 50 seconds at 60 ticks")
	_check(_hit(b,"tackle",true).get("light_screen_mitigated",false), "Special hit genuinely reduced")
	_check(not _hit(b,"tackle").get("light_screen_mitigated",false), "Physical attack has no screen response")
	b.free()

	b = _fixture()
	_equip(b, "protect")
	_cast(b)
	_frames(b, 7)
	var hp: int = b.player.hp
	var st: float = b.player.stamina
	_check(_hit(b,"tackle").get("protected",false) and b.player.hp == hp and b.player.stamina == st, "Protect blocks damage and stamina effects")
	_frames(b, 28)
	_hit(b,"tackle")
	_check(b.player.hp < hp, "Protect expires, does not block late hit")
	b.free()
	await _edges()
	print("FIVE STATUS runtime: ",checks," checks; ",failures," failed")
	await create_timer(0.2,true,false,true).timeout
	quit(int(failures != 0))


func _edges() -> void:
	var b = _fixture()
	var bounds: Rect2 = b.FLOOR
	var target := bounds.get_area() * 0.25
	for center: Vector2 in [bounds.get_center(), bounds.position, bounds.end,
			Vector2(bounds.position.x, bounds.get_center().y), bounds.position + Vector2(81,201)]:
		var r := Area.quarter_radius(center)
		_check(absf(Area.covered_area(center,r) - target) < 1.0, "clipped quarter area exactly at " + str(center))
	b.free()

	b = _fixture()
	_equip(b, "heal_pulse")
	b.player.hp = 20
	b.enemy.hp = 30
	b.enemy.position = b.player.position + Vector2(118.0, 0.0)
	_cast(b)
	while b._status_waves.is_empty() and b.frame_number < 60: _frames(b,1)
	_check(b.player.hp == 20, "Heal Pulse waits for travel, not immediate")
	_check(b._status_waves.size() == 1, "three ripples use a single scheduled heal")
	_frames(b, 26)
	_check(b.player.hp == 20 and b.enemy.hp == 30, "no change on frame before pulse receipt")
	_frames(b, 1)
	_check(b.player.hp > 20 and b.enemy.hp == 30, "heal only living allies even if opponent is in circle")
	b.free()

	b = _fixture()
	_equip(b, "aqua_ring")
	b.player.hp = 10
	_cast(b)
	_frames(b, 18)
	var previous = b.player
	var start: Vector2 = previous.position
	for i in 30:
		b.advance(Vector2.UP, false, [])
	_check(start.distance_to(previous.position) > 50.0 and b._status_aqua.has(previous), "Aqua Ring permits movement")
	_check(b.switch_player_to_slot(1), "Aqua Ring permits ordinary switching")
	_frames(b, 200)
	_check(not b._status_aqua.has(previous) and previous.hp == 10, "Aqua Ring doesn't heal while on bench")
	b.free()

	b = _fixture()
	_equip(b, "roost")
	b.player.hp = 20
	b.player.start_height_action(b.frame_number)
	_frames(b,15)
	_check(b.player.height > 0.0,"airborne fixture")
	_cast(b)
	_frames(b,2)
	_check(not b.player.roost_grounded and b.player.battle_types.has("flying"), "Airborne Roost does not remove Flying before grounding")
	_frames(b,70)
	_check(b.player.battle_types.has("flying") and b.player.hp > 20, "Airborne Roost executes after touchdown")
	b.free()

	b = _fixture()
	_equip(b, "protect")
	_cast(b)
	_frames(b,7)
	var start_guard: Vector2 = b.player.position
	for i in 5: b.advance(Vector2.UP, true, [], Vector2.ZERO, [], false, true)
	_check(b.player.position.is_equal_approx(start_guard) and b.player.dodge_clock < 0 and b.player.height == 0.0, "can't move, jump or Shift inside Protect")
	_check(not b.can_switch_party(), "no active switch during guard")
	var hp: int = b.player.hp
	var pierce: Dictionary = _hit(b, "feint")
	_check(not pierce.get("protected",false) and b.player.hp < hp, "Feint penetrates Protect")
	_check(not _hit(b, "tackle").get("protected",false), "Feint also ends block window")
	_check(b.player.cooldown_totals[0] == 480, "Protect fixed 8 second retrigger")
	b.free()

	b = _fixture()
	_equip(b, "light_screen")
	_cast(b)
	_frames(b,20)
	b.enemy.ability_id = 151
	_check(not _hit(b,"tackle",true).get("light_screen_mitigated",false), "Infiltrator ignores the screen")
	b.enemy.ability_id = 0
	_check(_hit(b,"brick_break").get("shattered",false) and not b._screens[0].has("光墙"), "Brick Break genuinely removes screen")
	b.free()
