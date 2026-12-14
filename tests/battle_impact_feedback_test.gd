extends SceneTree

const BATTLE_SCENE = preload("res://scenes/playtest/battle.tscn")
const ROSTER = preload("res://scripts/playtest/roster.gd")

var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await _check_light_hit(255, "scratch", 39.0)
	await _check_light_hit(258, "water_gun", 740.0)
	await _check_impact_stop(false)
	await _check_impact_stop(true)
	var ordinary := _liquidation(false, false)
	var broken := _liquidation(true, false)
	var dodged := _liquidation(false, true)
	_check(ordinary > 0.0 and broken > ordinary and broken < 2.0 * ordinary and is_zero_approx(dodged),
		"Water impact shakes toward the target, breaking stamina hits harder, and a dodge stays steady.")
	_delayed_break()
	_clash(false)
	_clash(true)
	await _stream_clash()
	if failures == 0:
		print("Battle impact feedback checks passed.")
	quit(0 if failures == 0 else 1)


func _battle(player_id: int, opponent_id: int) -> Node:
	var battle := BATTLE_SCENE.instantiate()
	root.add_child(battle)
	battle.set_physics_process(false)
	battle.setup(player_id, opponent_id)
	battle.finish_entrance()
	return battle


func _camera_offset(battle: Node) -> Vector2:
	return Vector2(battle.world_camera.h_offset, battle.world_camera.v_offset)


func _check_impact_stop(broken: bool) -> void:
	var battle := _battle(255, 252)
	battle.player.position = Vector2(420, 500)
	battle.enemy.position = Vector2(459, 500)
	var contact: Vector2 = battle.enemy.position
	var contact_height: float = battle.enemy.height + 26.0 * battle.enemy.sprite_scale
	# Keep this fixture instant. Scratch now has a locked approach, tested separately.
	battle.player.moves[0] = ROSTER.get_move("pound")
	if broken:
		battle.enemy.stamina = 0.1
	battle.advance(Vector2.ZERO, false, [0])
	var stop_count := 6 if broken else 2
	var frame: int = battle.frame_number
	var position: Vector2 = battle.enemy.position
	var overlay := battle.get_node_or_null("Interface/ImpactBeat")
	_check(overlay != null, "The battle has a contact flash layer.")
	for tick in stop_count:
		battle._physics_process(1.0 / 60.0)
		_check(battle.frame_number == frame and battle.enemy.position == position,
			"Impact stop holds the battle clock and both positions.")
		if overlay != null:
			_check(not overlay.visible, "The flash waits until the hit stop ends.")
	battle._physics_process(1.0 / 60.0)
	_check(battle.frame_number == frame + 1, "Simulation resumes immediately after the short hit stop.")
	if overlay != null:
		_check(overlay.visible and overlay.contact_point == contact
			and is_equal_approx(overlay.contact_height, contact_height),
			"The post-stop flash converges at the target's pre-retreat contact point.")
	await create_timer(0.35).timeout
	battle.free()


func _check_light_hit(player_id: int, move_id: String, distance: float) -> void:
	var battle := _battle(player_id, 252)
	battle.player.position = Vector2(420, 500)
	battle.enemy.position = battle.player.position + Vector2(distance, 0)
	var rest := _camera_offset(battle)
	var hp: int = battle.enemy.hp
	var move := ROSTER.get_move(move_id).duplicate()
	move.accuracy = 100
	battle.player.moves[0] = move
	battle.advance(Vector2.ZERO, false, [0])
	for tick in 80:
		if battle.enemy.hp < hp:
			break
		_check(_camera_offset(battle).is_equal_approx(rest), move_id + " keeps the camera steady before contact.")
		battle.advance(Vector2.ZERO, false, [])
	var offset := _camera_offset(battle) - rest
	_check(battle.enemy.hp < hp and battle.enemy.hit_pose_clock == 0 and offset.x > 0.0 and offset.length() < 13.0,
		move_id + " starts a light directional jolt and the hit pose on the actual damage frame.")
	for tick in 6:
		battle.advance(Vector2.ZERO, false, [])
	_check(_camera_offset(battle).is_equal_approx(rest) and battle.enemy.hit_pose_clock < 4
		and battle.enemy.hit_retreat_left == 17, move_id + " keeps the contact pose while the retreat still advances.")
	await create_timer(0.35).timeout
	battle.free()


func _liquidation(break_stamina: bool, dodge: bool) -> float:
	var battle := _battle(260, 254)
	battle.player.position = Vector2(400, 500)
	battle.enemy.position = Vector2(900, 500)
	var rest := _camera_offset(battle)
	var hp: int = battle.enemy.hp
	if break_stamina:
		battle.enemy.stamina = 0.1
		battle.enemy.recovery_delay = 90
	var slot := -1
	for index in battle.player.moves.size():
		if battle.player.moves[index].get("dash_style") == "liquidation":
			slot = index
			break
	if slot < 0:
		_check(false, "Swampert has the Liquidation move.")
		battle.free()
		return 0.0
	battle.advance(Vector2.ZERO, false, [slot])
	for tick in 90:
		if battle.player.action_slot < 0:
			break
		var shift: bool = dodge and battle.frame_number + 1 == battle.player.lock_dash_strike_frame - 4
		battle.advance(Vector2.ZERO, false, [], Vector2.DOWN if shift else Vector2.ZERO, [], false, false, shift)
	var offset := (_camera_offset(battle) - rest).x
	_check((battle.enemy.hp == hp) == dodge, "Liquidation uses the actual contact frame for Shift.")
	_check((battle.enemy.break_left > 0) == break_stamina, "The hit crosses the stamina threshold only in the break fixture.")
	if not break_stamina and not dodge:
		var hit_frame: int = battle.frame_number
		for tick in 4:
			battle._physics_process(1.0 / 60.0)
		_check(battle.frame_number == hit_frame and not battle.impact_beat.visible,
			"Heavy damage holds four physical steps before the flash.")
		for tick in 6:
			battle.advance(Vector2.ZERO, false, [])
		_check(battle.enemy.hit_pose_clock < 4 and battle.enemy.hit_retreat_left == 17,
			"The first hit pose lasts longer while retreat advances every frame.")
	if dodge:
		var missed_frame: int = battle.frame_number
		battle._physics_process(1.0 / 60.0)
		_check(battle.frame_number == missed_frame + 1 and not battle.impact_beat.visible,
			"Shift avoids both the hit stop and the flash.")
	for tick in 20:
		battle.advance(Vector2.ZERO, false, [])
	_check(_camera_offset(battle).is_equal_approx(rest), "The camera returns to its baseline.")
	battle.free()
	return offset


func _clash(tied: bool) -> void:
	var battle := _battle(252, 258)
	battle.player.position = Vector2(300, 560)
	battle.enemy.position = Vector2(1500, 560)
	var rest := _camera_offset(battle)
	var attack := ROSTER.get_move("energy_ball").duplicate()
	attack.windup = 0.0
	attack.accuracy = 100
	var reply := attack.duplicate()
	if not tied:
		reply.type = "water"
	battle.player.moves[2] = attack
	battle.enemy.moves[2] = reply
	battle.enemy.panel[5] = battle.player.panel[5]
	battle.advance(Vector2.ZERO, false, [2], Vector2.ZERO, [2])
	for tick in 35:
		if not battle.ranged_clashes.is_empty():
			break
		battle.advance(Vector2.ZERO, false, [])
	if battle.ranged_clashes.is_empty():
		_check(false, "The two shots collide in the test fixture.")
		battle.free()
		return
	_check(battle._move_audio.clash_voices.size() == 1, "Identical shots share a voice.")
	# 同一轮两组弹体同时结算也只播放一次。
	battle.ranged_clashes.append(battle.ranged_clashes[0].duplicate())
	_check_clash_shake(battle, rest, tied)
	battle.free()


func _delayed_break() -> void:
	var battle := _battle(255, 260)
	battle.player.moves[0] = ROSTER.get_move("pound")
	battle.player.position = Vector2(800, 500)
	battle.enemy.position = Vector2(839, 500)
	var rest := _camera_offset(battle)
	var hp: int = battle.enemy.hp
	battle.advance(Vector2.ZERO, false, [], Vector2.ZERO, [0])
	battle.enemy.stamina = 0.1
	battle.enemy.recovery_delay = 90
	battle.advance(Vector2.ZERO, false, [0])
	var contact_shake := (_camera_offset(battle) - rest).length()
	_check(battle.enemy.hp < hp and is_zero_approx(battle.enemy.stamina) and battle.enemy.break_left == 0
		and contact_shake > 0.0 and contact_shake < 13.0,
		"A hit that empties stamina during an armored lunge gives only the light contact shake.")
	for tick in 65:
		if battle.enemy.break_left > 0:
			break
		battle.advance(Vector2.ZERO, false, [])
	_check(battle.enemy.break_left > 0 and (_camera_offset(battle) - rest).x > 0.0,
		"Delayed break still shakes in the direction of the hit that emptied stamina.")
	battle.free()


func _stream_clash() -> void:
	var battle := _battle(658, 255)
	battle.player.position = Vector2(260, 620)
	battle.enemy.position = Vector2(1440, 620)
	var pump: Dictionary = battle.player.moves[3].duplicate()
	pump.accuracy = 100
	battle.player.moves[3] = pump
	var rest := _camera_offset(battle)
	battle.advance(Vector2.ZERO, false, [3])
	for tick in 90:
		if not battle.ranged_clashes.is_empty():
			break
		var fire: bool = battle.player.windup_left == 12
		battle.advance(Vector2.ZERO, false, [], Vector2.ZERO, [2] if fire else [])
	if battle.ranged_clashes.is_empty():
		_check(false, "Hydro Pump clashes with Flamethrower.")
	else:
		var voices: Array = battle._move_audio.clash_voices.duplicate()
		_check(voices.size() == 2, "Two different move recordings play during a clash.")
		var tracks := []
		for voice in voices:
			_check(voice.playing and voice.bus == &"SFX", "Clash uses the SFX bus.")
			tracks.append(voice.stream.resource_path.get_file())
		_check("hydro_pump.wav" in tracks and "flamethrower.wav" in tracks, "Clash matches both moves.")
		_check_clash_shake(battle, rest, false)
		await create_timer(0.15).timeout
		for voice in voices:
			_check(not is_instance_valid(voice), "Clash voice released after resolution.")
		var hp: int = battle.enemy.hp
		for tick in 60:
			if battle.enemy.hp < hp:
				break
			battle.advance(Vector2.ZERO, false, [])
		_check(battle.enemy.hp < hp and _camera_offset(battle).distance_to(rest) >= 10.0,
			"Hydro Pump keeps its distinct contact shock when it subsequently deals damage.")
	# Let the longest stream and queued audio cleanup finish before tearing down the scene.
	await create_timer(1.25).timeout
	battle.free()


func _check_clash_shake(battle: Node, rest: Vector2, tied: bool) -> void:
	var opening := _camera_offset(battle).distance_to(rest)
	var quiet_frames := 0
	var pulse_frames := 0
	for age in range(1, 150):
		battle.advance(Vector2.ZERO, false, [])
		if age < 12:
			continue
		var magnitude := _camera_offset(battle).distance_to(rest)
		if is_zero_approx(magnitude):
			quiet_frames += 1
		elif magnitude < opening:
			pulse_frames += 1
	var hp: int = battle.enemy.hp
	battle.advance(Vector2.ZERO, false, [])
	var finish := _camera_offset(battle) - rest
	var bursts := []
	for child in battle.get_children():
		if child is AudioStreamPlayer and child.playing and "/clash/" in child.stream.resource_path:
			bursts.append(child.stream.resource_path.get_file())
	_check(bursts == ["tie.wav" if tied else "decisive.wav"], "One result-specific explosion per clash: %s" % [bursts])
	_check(opening > 0.0 and pulse_frames >= 6 and quiet_frames > 90,
		"Clash has an opening jolt and several small pulses with quiet intervals.")
	_check(battle.ranged_clashes.is_empty() and finish.length() > opening and (tied or finish.x > 0.0),
		"Clash exits on time and gives a stronger finishing jolt in the winner's direction.")
	_check(battle.enemy.hp == hp, "The clash burst precedes any follow-up damage.")


func _check(passed: bool, message: String) -> void:
	if not passed:
		failures += 1
		print("FAIL: ", message)
