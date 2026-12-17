extends SceneTree

const Battle = preload("res://scenes/playtest/battle.tscn")
var checks := 0
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(test_result: bool, label: String) -> void:
	checks += 1
	if not test_result:
		failures += 1
		printerr("FAIL ", label)


func _battle():
	var b = Battle.instantiate()
	root.add_child(b)
	b.set_physics_process(false)
	var attackers: Array[int] = [276]
	var defenders: Array[int] = [252]
	b.setup_teams(attackers, defenders)
	b.finish_entrance()
	b.player.position = Vector2(430,650)
	b.enemy.position = Vector2(1400,610)
	return b


func _run() -> void:
	var b = _battle()
	var scout_hp: int = b.enemy.hp
	var attacker_hp: int = b.player.hp
	var pp: int = b.player.pp_left[0]
	var peak := 0.0
	var morph_max := 0.0
	var hidden_during_travel := false
	var projected_lift := 0.0
	var genuine_damage_ticks := 0
	var impact_cues := 0
	var old_hp := scout_hp
	var moved := false
	var remained_grounded := true
	var oldest_impact := 0
	for frame in range(150):
		b.advance(Vector2.ZERO, false, [0] if frame == 0 else [], Vector2.DOWN if frame in range(32,65) else Vector2.ZERO)
		var lift := float(b.player.get("brave_bird_lift")) if b.player.get("brave_bird_lift") != null else 0.0
		var morph := float(b.player.get("brave_bird_morph")) if b.player.get("brave_bird_morph") != null else 0.0
		peak = maxf(peak, lift)
		morph_max = maxf(morph_max, morph)
		var above: Vector2 = b.world_view.screen_point(b.player.position, lift)
		var floor: Vector2 = b.world_view.screen_point(b.player.position, 0.0)
		projected_lift = maxf(projected_lift, floor.y-above.y)
		var moved_now: bool = b.player.position.distance_to(Vector2(430,650)) > 20.0
		moved = moved or moved_now
		var proxy: Sprite3D = b.world_view.sprite_for(b.player)
		hidden_during_travel = hidden_during_travel or (moved_now and morph >= 0.995 and not proxy.visible)
		genuine_damage_ticks += 1 if b.enemy.hp < old_hp else 0
		old_hp = b.enemy.hp
		remained_grounded = remained_grounded and b.player.height <= 0.01
		for event in b._six_events:
			if event.id == 413 and event.phase == &"hit":
				if int(event.start) == b.frame_number: impact_cues += 1
				oldest_impact = maxi(oldest_impact, b.frame_number-int(event.start))
	_check(peak >= 190.0 and projected_lift > 40.0,"high visible leap at actual arena projection")
	_check(morph_max >= 0.99 and hidden_during_travel and moved,"line bird fully replaces sprite on actual tracking path")
	_check(remained_grounded,"presentation does not change the real contact height")
	_check(genuine_damage_ticks == 1 and b.enemy.hp < scout_hp and b.player.pp_left[0] == pp-1,"tracks a moving target and commits one hit/PP")
	_check(b.player.hp == attacker_hp-maxi(1,roundi((scout_hp-b.enemy.hp)/3.0)),"recoil remains one third of actual damage")
	_check(morph_max > 0.0 and b.world_view.sprite_for(b.player).visible,"attacker reappears after contact")
	_check(impact_cues == 1 and oldest_impact >= 29,"one extended impact on true contact")
	await create_timer(0.45).timeout
	b.free()
	await process_frame
	print("Brave Bird cinematic: %d checks, %d failures" % [checks, failures])
	quit(failures)
