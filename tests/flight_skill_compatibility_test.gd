extends SceneTree
## 飞行状态技能兼容性：可飞行形态在飞行中可用不依赖地面的招式，
## 非飞行形态的跳跃起手与依赖地面的招式维持原限制。
const Battle = preload("res://scenes/playtest/battle.tscn")
const Fighter = preload("res://scenes/playtest/fighter.gd")
const Roster = preload("res://scripts/playtest/roster.gd")

const FLYING_SPECIES := 277   # 大王燕：四个招式原均未标注 aerial
const NON_FLYING_SPECIES := 257

var checks := 0
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, reason: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL: ", reason)


func _battle(id: int) -> Node:
	var b := Battle.instantiate()
	root.add_child(b)
	b.set_physics_process(false)
	b.setup(id, 258)
	b.finish_entrance()
	b.player.ability_id = 0
	b.enemy.ability_id = 0
	b.player.position = Vector2(300, 450)
	b.enemy.position = Vector2(1300, 450)
	b.hit_rng.seed = 11
	b.condition_rng.seed = 11
	return b


func _move(id: String, overrides := {}) -> Dictionary:
	var m: Dictionary = Roster.get_move(id).duplicate()
	m.merge(overrides, true)
	return m


func _predicate_matrix() -> void:
	var b := _battle(FLYING_SPECIES)
	var f = b.player
	var aerial := _move("water_gun")
	var flight_dash := _move("flame_charge")
	var compatible_melee := _move("pluck")
	var compatible_dash := _move("quick_attack")
	var compatible_status := _move("growl")
	var sky_attack := _move("sky_attack")
	var ground_kind := [_move("earthquake"), _move("bulldoze"), _move("muddy_water"), _move("stone_edge"), _move("misty_explosion")]
	var ground_type := [_move("high_horsepower"), _move("drill_run")]
	var slam := _move("body_slam")
	var rooted := [_move("splash"), _move("ingrain", {"status_effect": "ingrain"})]

	# 飞行状态：兼容招式开放，地面依赖招式保持拦截。
	f.flight_state = Fighter.FlightState.FLYING
	for m: Dictionary in [aerial, flight_dash, compatible_melee, compatible_dash, compatible_status, sky_attack]:
		_check(f.can_start_move_at_height(m), "flying species in flight can start %s" % m.name)
		_check(f.is_flight_compatible(m), "flying species flight-compatible: %s" % m.name)
	for m: Dictionary in ground_kind + ground_type + [slam] + rooted:
		_check(not f.can_start_move_at_height(m), "flying species in flight cannot start ground-bound %s" % m.name)
		_check(not f.is_flight_compatible(m), "flying species flight-incompatible: %s" % m.name)
	var flagged := _move("quick_attack", {"flight_incompatible": true})
	_check(not f.can_start_move_at_height(flagged), "explicit flight_incompatible flag blocks")
	# 地面属性变化招式若显式标注 aerial，仍按显式白名单放行。
	_check(f.can_start_move_at_height(_move("sand_attack")), "explicit aerial ground-type move stays allowed")

	# 下降途中仍算离地，沿用同一套兼容规则。
	f.flight_state = Fighter.FlightState.DESCENDING
	_check(f.can_start_move_at_height(compatible_melee), "descending flying species keeps compatible melee")
	_check(not f.can_start_move_at_height(ground_kind[0]), "descending flying species still blocks earthquake")

	# 落地后恢复普通地面规则。
	f.flight_state = Fighter.FlightState.GROUNDED
	for m: Dictionary in [ground_kind[0], ground_type[0], slam, compatible_melee]:
		_check(f.can_start_move_at_height(m), "grounded flying species can start %s" % m.name)
	b.free()

	# 非飞行形态跳跃：原限制不变，仅 aerial 可起手；flight_dash 不生效。
	var b2 := _battle(NON_FLYING_SPECIES)
	var nf = b2.player
	nf.jump_clock = 10
	nf.height = 20.0
	_check(nf.can_start_move_at_height(aerial), "jumping non-flying keeps aerial start")
	for m: Dictionary in [flight_dash, compatible_melee, compatible_dash, compatible_status, ground_kind[0], ground_type[0]]:
		_check(not nf.can_start_move_at_height(m), "jumping non-flying keeps blocking %s" % m.name)
	nf.jump_clock = -1
	nf.height = 0.0
	for m: Dictionary in [compatible_melee, ground_kind[0]]:
		_check(nf.can_start_move_at_height(m), "grounded non-flying can start %s" % m.name)
	# 非飞行形态即使被强制置入飞行状态，也不获得额外兼容权限。
	nf.flight_state = Fighter.FlightState.FLYING
	_check(nf.can_start_move_at_height(aerial) and nf.can_start_move_at_height(flight_dash),
		"non-flying forced flight keeps legacy aerial/flight_dash rule")
	_check(not nf.can_start_move_at_height(compatible_melee), "non-flying forced flight gets no enhanced compatibility")
	b2.free()


func _take_off(b) -> void:
	b.advance(Vector2.ZERO, true, [])
	for tick in 8:
		b.advance(Vector2.ZERO, false, [])


func _runtime_flying_compatible() -> void:
	var b := _battle(FLYING_SPECIES)
	var f = b.player
	_take_off(b)
	_check(f.flight_active() and is_equal_approx(f.height, Fighter.FLIGHT_HEIGHT), "大王燕 takes off into flight")
	var pp_before: int = f.pp_left[0]
	var stamina_before: float = f.stamina
	var move: Dictionary = f.moves[0]
	var expected_stamina: float = stamina_before - float(move.stamina)
	b.advance(Vector2.ZERO, false, [0])
	_check(f.action_slot == 0 and f.flight_active(), "flying species starts non-aerial %s in flight" % move.name)
	_check(is_equal_approx(f.stamina, expected_stamina),
		"flight cast charges the configured stamina once")
	for tick in 90:
		if f.action_slot < 0:
			break
		b.advance(Vector2.ZERO, false, [])
	_check(f.pp_left[0] == pp_before - 1, "flight cast consumes exactly one PP on release")
	b.free()


func _runtime_blocked_ground() -> void:
	var b := _battle(FLYING_SPECIES)
	var f = b.player
	_take_off(b)
	f.moves[0] = _move("earthquake")
	var pp_before: int = f.pp_left[0]
	var stamina_before: float = f.stamina
	b.advance(Vector2.ZERO, false, [0])
	_check(f.action_slot == -1, "flying species cannot start earthquake in flight")
	_check(f.pp_left[0] == pp_before and is_equal_approx(f.stamina, stamina_before),
		"blocked ground move consumes no PP or stamina")
	# 主动降落并落地后，同一格可使用地面招式。
	b.advance(Vector2.ZERO, true, [])
	for tick in 16:
		b.advance(Vector2.ZERO, false, [])
	_check(f.grounded() and not f.flight_active(), "flying species lands after descent")
	b.advance(Vector2.ZERO, false, [0])
	_check(f.action_slot == 0, "landed flying species can start earthquake")
	b.free()


func _runtime_jump_limits() -> void:
	# 力壮鸡（不可飞行）跳跃中：非 aerial 的闪焰冲锋被拦截，火焰喷射可起手。
	var b := _battle(NON_FLYING_SPECIES)
	var f = b.player
	b.advance(Vector2.ZERO, true, [])
	_check(f.jump_clock >= 0 and not f.flight_active(), "non-flying species jumps instead of flying")
	var blocked_slot := -1
	var aerial_slot := -1
	for slot in f.moves.size():
		if f.moves[slot].get("aerial", false):
			if aerial_slot < 0:
				aerial_slot = slot
		elif blocked_slot < 0:
			blocked_slot = slot
	_check(blocked_slot >= 0 and aerial_slot >= 0, "test species has both blocked and aerial moves")
	if blocked_slot >= 0:
		var pp_before: int = f.pp_left[blocked_slot]
		var stamina_before: float = f.stamina
		b.advance(Vector2.ZERO, false, [blocked_slot])
		_check(f.action_slot == -1, "jumping non-flying cannot start non-aerial move")
		_check(f.pp_left[blocked_slot] == pp_before and is_equal_approx(f.stamina, stamina_before),
			"blocked jump move consumes no PP or stamina")
	if aerial_slot >= 0:
		b.advance(Vector2.ZERO, false, [aerial_slot])
		_check(f.action_slot == aerial_slot, "jumping non-flying can still start aerial move")
	b.free()


func _run() -> void:
	_predicate_matrix()
	_runtime_flying_compatible()
	_runtime_blocked_ground()
	_runtime_jump_limits()
	print("FLIGHT SKILL COMPATIBILITY ", checks, " checks, failures=", failures)
	await create_timer(0.2, true, false, true).timeout
	quit(int(failures > 0))
