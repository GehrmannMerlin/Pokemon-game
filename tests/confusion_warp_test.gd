extends SceneTree
## Validate the active Sprite3D, not the hidden 2D pose or a VFX duplicate.
const Battle = preload("res://scenes/playtest/battle.tscn")
const Fighter = preload("res://scenes/playtest/fighter.gd")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var failures := 0
	for mode in ["hit", "status", "swap", "dodge", "dark", "substitute", "hyper_beam"]:
		if not _play(mode):
			failures += 1
		await process_frame
	# Allow the last battle's mixer voices and music duck timer to retire.
	await create_timer(.20, true, false, true).timeout
	print("CONFUSION WARP failures=", failures)
	quit(int(failures != 0))


func _play(mode: String) -> bool:
	var battle := Battle.instantiate()
	root.add_child(battle)
	battle.set_physics_process(false)
	var team: Array[int] = [384 if mode == "hyper_beam" else 64]
	var rivals: Array[int] = [252, 258]
	battle.setup_teams(team, rivals)
	battle.finish_entrance()
	var user: Fighter = battle.player
	var target: Fighter = battle.enemy
	var slot: int = user.species.moves.find("hyper_beam" if mode == "hyper_beam" else "confusion")
	user.position = Vector2(225, 370)
	target.position = Vector2(1500, 370)
	user.ability_id = 0
	target.ability_id = 0
	if mode == "dark": target.changed_type = "dark"
	if mode == "substitute": target.substitute_hp = 990
	battle.hit_rng.seed = 0
	battle.condition_rng.seed = 0 if mode == "hit" else 6
	var actor: Sprite3D = battle.world_view.sprite_for(target)
	var source: Sprite3D = battle.world_view.sprite_for(user)
	var release := -1
	var warped_frames := 0
	var impacts := 0
	var halos := 0
	var valid := true
	for tick in 99:
		var dodge := mode == "dodge" and release >= 0 and tick == release + 26
		var hp := target.hp
		battle.advance(Vector2.ZERO, false, [slot] if tick == 3 else [],
			Vector2.DOWN if dodge else Vector2.ZERO, [], false, false, dodge)
		if release == -1 and not battle.projectiles.is_empty(): release = tick
		if target.hp < hp: impacts += 1
		var event := {}
		for burst in battle.bursts:
			if burst.kind == "lb_confused" and burst.left == burst.max: halos += 1
			if burst.kind == "lb_hit" and burst.style == "confusion" and burst.victim == target:
				event = burst
		var mat := actor.material_override as ShaderMaterial
		valid = valid and source.material_override == null and actor.texture == target.frame
		valid = valid and (mat != null) == (not event.is_empty() and target.visible)
		if mat != null:
			valid = valid and mat.get_shader_parameter("pose_atlas") == target.frame.atlas
			valid = valid and mat.get_shader_parameter("cell_origin") == target.frame.region.position
			valid = valid and is_equal_approx(mat.get_shader_parameter("progress"), 1.0 - float(event.left) / event.max)
			warped_frames += 1
			if mode == "swap" and warped_frames == 4:
				battle._switch_party_member(1, 1, target.position)
				valid = valid and actor.material_override == null and not actor.visible and battle.enemy != target
		if target != battle.enemy:
			valid = valid and battle.world_view.sprite_for(battle.enemy).material_override == null
		while battle.impact_beat.step(): pass
	var expected := 18 if mode in ["hit", "status"] else (4 if mode == "swap" else 0)
	valid = valid and warped_frames == expected and actor.material_override == null
	valid = valid and impacts == int(expected > 0 or mode == "hyper_beam")
	valid = valid and halos == int(mode in ["status", "swap"])
	print("Warp ", mode, " impacts=", impacts, " frames=", warped_frames, " halos=", halos, " valid=", valid)
	battle.free()
	return valid
