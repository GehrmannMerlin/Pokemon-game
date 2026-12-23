extends SceneTree
## 自由对战训练家登场专项回归：素材目录、独立抽签、时间轴、镜头、跳过、身份一致。

const Catalog = preload("res://scripts/playtest/trainer_catalog.gd")
const Entrance = preload("res://scenes/playtest/trainer_entrance.gd")
const BattleScene = preload("res://scenes/playtest/battle.tscn")
const MainScene = preload("res://scenes/playtest/main.tscn")
const ArenaLayout = preload("res://scenes/playtest/arena_art.gd")

const ENTRANCE_PORTRAIT_HEIGHT := 24.0
const ENTRANCE_PORTRAIT_FRACTION := 0.64

var failures: Array[String] = []
var checks := 0


func _initialize() -> void:
	run.call_deferred()


func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures.append(label)


func approx(a: float, b: float, tolerance := 0.001) -> bool:
	return absf(a - b) <= tolerance


func run() -> void:
	_check_catalog()
	_check_rng()
	await _check_steven_timeline()
	await _check_short_and_long()
	await _check_manual_overrides()
	await _check_skip_phases()
	await _check_rematch_cycle()
	print("Trainer entrance checks: %d, failures: %d" % [checks, failures.size()])
	for failure in failures:
		printerr("FAIL: ", failure)
	quit(0 if failures.is_empty() else 1)


func _has_cjk(text: String) -> bool:
	for index in text.length():
		var code := text.unicode_at(index)
		if code >= 0x4E00 and code <= 0x9FFF:
			return true
	return false


func _check_catalog() -> void:
	var assets := Catalog.all()
	check(assets.size() == 86, "candidate pool exposes all 86 action sheets")
	check(Catalog.person_count() == 83, "candidate pool groups into 83 independent people")
	var ids := {}
	var styles_by_person := {}
	for entry: Dictionary in assets:
		var id := String(entry.id)
		ids[id] = true
		styles_by_person[entry.person_key] = int(styles_by_person.get(entry.person_key, 0)) + 1
		check(Catalog.is_valid(entry), "%s runtime texture loads and matches dimensions" % id)
		var name := String(entry.name)
		check(not name.is_empty() and (name == "N" or _has_cjk(name)),
			"%s uses a Chinese display name (%s)" % [id, name])
		check(not name.contains("（") and not name.contains("(") and not name.contains("_"),
			"%s display name has no archive description" % id)
		var fs: Vector2i = entry.frame_size
		var count := int(entry.frame_count)
		var texture := Catalog.texture_for(entry)
		check(texture != null and texture.get_width() == fs.x * count and texture.get_height() == fs.y,
			"%s slice size matches %d x %d frames" % [id, fs.x, count])
		var bbox: Rect2i = entry.bbox
		check(bbox.position.x >= 0 and bbox.position.y >= 0 and bbox.end.x <= fs.x and bbox.end.y <= fs.y
			and bbox.size.x > 0 and bbox.size.y > 0, "%s union bbox stays inside one frame" % id)
		var anchor: Vector2 = entry.anchor_in_bbox
		check(anchor.x >= 0.0 and anchor.x <= float(bbox.size.x) and anchor.y > 0.0 and anchor.y <= float(bbox.size.y),
			"%s foot anchor stays inside the cropped union" % id)
		var start := int(entry.action_start)
		var end := int(entry.action_end)
		var hold := int(entry.hold_frame)
		check(start >= 0 and end < count and start <= end and hold >= 0 and hold < count,
			"%s action and hold frame indices are inside the source strip" % id)
		check(int(entry.banner_frame) >= 0 and int(entry.banner_frame) < count
			and int(entry.edge_frame) >= 0 and int(entry.edge_frame) < count,
			"%s banner and edge frame indices are valid" % id)
		var played := int(entry.action_frame_count)
		check(played == end - start + 1, "%s played frame count matches action range" % id)
		var expected_duration := maxf(float(played) / 10.0, 0.8)
		check(approx(float(entry.action_duration), expected_duration, 0.0005),
			"%s action duration matches its played frame count" % id)
		# 逐帧切片范围、透明像素存在性和重复帧保留（不按图像去重）。
		var image := texture.get_image()
		if image != null:
			var all_frames_non_empty := true
			for frame in range(count):
				var region := Rect2i(frame * fs.x + bbox.position.x, bbox.position.y, bbox.size.x, bbox.size.y)
				var used := image.get_region(region).get_used_rect()
				if used.size.x <= 0 or used.size.y <= 0:
					all_frames_non_empty = false
					break
			check(all_frames_non_empty, "%s every source frame has opaque pixels" % id)
		else:
			check(false, "%s texture image is readable" % id)
		var first_atlas := Catalog.atlas_for_frame(entry, start, true)
		var last_atlas := Catalog.atlas_for_frame(entry, end, true)
		check(first_atlas.region.position.x == start * fs.x + bbox.position.x
			and first_atlas.region.size == Vector2(bbox.size)
			and last_atlas.region.position.x == end * fs.x + bbox.position.x,
			"%s atlas regions start at the configured action frames" % id)
	check(ids.size() == 86, "all asset IDs are unique")
	check(int(styles_by_person.get("Bianca", 0)) == 2 and int(styles_by_person.get("Cheren", 0)) == 2
		and int(styles_by_person.get("Giovanni", 0)) == 2, "multi-style people share one draw key")
	check(styles_by_person.size() == 83, "person keys collapse style variants")
	var player := Catalog.player()
	check(String(player.name) == "佑树" and int(player.frame_count) == 1
		and Catalog.texture_for(player).get_size() == Vector2(64, 64)
		and String(player.file).ends_with("/brendan.png"), "player is the single-frame Brendan portrait")
	check(FileAccess.file_exists("res://docs/reference/eeveeexpo_1667_animated_trainer_intros/.gdignore"),
		"reference archive keeps its .gdignore")
	# 所有候选动作帧都直接来自归档 PNG，不共享别的角色素材文件。
	for entry: Dictionary in assets:
		check(FileAccess.file_exists(String(entry.source_path)), "%s keeps its archived source path" % entry.id)


func _check_rng() -> void:
	seed(20261221)
	var expected := randi()
	seed(20261221)
	var rng := Catalog.make_rng(99173)
	for index in 40:
		Catalog.draw(rng, "", "")
	check(randi() == expected, "trainer draw does not consume the global RNG stream")

	# 83 人等概率；同人多造型共享人物权重：Bianca 总占比接近单人，每个造型约一半。
	var sample := Catalog.make_rng(424242)
	var person_counts := {}
	var style_counts := {}
	for index in 6000:
		var picked := Catalog.draw(sample, "", "")
		person_counts[picked.person_key] = int(person_counts.get(picked.person_key, 0)) + 1
		style_counts[picked.id] = int(style_counts.get(picked.id, 0)) + 1
	check(person_counts.size() == 83, "every independent person can be drawn")
	var expected_per_person := 6000.0 / 83.0
	var bianca_total := int(person_counts.get("Bianca", 0))
	var bianca_bw := int(style_counts.get("POKEMONTRAINER_Bianca", 0))
	var bianca_bw2 := int(style_counts.get("POKEMONTRAINER_Bianca2", 0))
	check(bianca_total >= int(expected_per_person * 0.55) and bianca_total <= int(expected_per_person * 1.55),
		"Bianca's two styles share one person weight (total %d, expected %.1f)" % [bianca_total, expected_per_person])
	check(bianca_bw + bianca_bw2 == bianca_total
		and absf(float(bianca_bw - bianca_bw2)) <= maxf(12.0, bianca_total * 0.45),
		"Bianca's two styles are drawn evenly inside the person (%d / %d)" % [bianca_bw, bianca_bw2])
	var min_count := 6000
	var max_count := 0
	for key in person_counts.keys():
		min_count = min(min_count, int(person_counts[key]))
		max_count = max(max_count, int(person_counts[key]))
	check(min_count > expected_per_person * 0.4 and max_count < expected_per_person * 1.7,
		"person draw counts stay near uniform (%d..%d)" % [min_count, max_count])

	var avoid := Catalog.make_rng(777)
	for index in 300:
		var previous := "CHAMPION_Steven" if index % 2 == 0 else "Bianca"
		var picked := Catalog.draw(avoid, previous, "")
		check(picked.person_key != previous, "rematch draw avoids the previous person %s" % previous)
	var forced := Catalog.draw(avoid, "", "CHAMPION_Cynthia")
	check(String(forced.id) == "CHAMPION_Cynthia" and String(forced.name) == "竹兰",
		"forced trainer ID is honored for acceptance")


func _spawn_battle(trainer_id: String, team0: Array[int] = [65802, 1], team1: Array[int] = [257, 255]):
	var battle = BattleScene.instantiate()
	battle.opponent_trainer_id = trainer_id
	root.add_child(battle)
	battle.set_physics_process(false)
	battle.setup_teams(team0, team1)
	return battle


func _at(battle, time: float) -> void:
	battle._entrance_time = time
	battle._update_entrance_view()


func _camera_exact_overview(battle, overview: Transform3D, offset: Vector2) -> bool:
	var camera: Camera3D = battle.world_camera
	return camera.transform.is_equal_approx(overview) and Vector2(camera.h_offset, camera.v_offset).is_equal_approx(offset) \
		and is_equal_approx(camera.fov, 46.0)


func _check_steven_timeline() -> void:
	var battle = _spawn_battle("CHAMPION_Steven")
	await process_frame
	var camera: Camera3D = battle.world_camera
	var overview := camera.transform
	var overview_offset := Vector2(camera.h_offset, camera.v_offset)
	var profile: Dictionary = battle._opponent_trainer_profile
	var entrance = battle._trainer_entrance
	check(String(profile.id) == "CHAMPION_Steven" and String(profile.name) == "大吾"
		and int(profile.frame_count) == 11 and approx(float(entrance.action_duration), 1.10)
		and approx(float(entrance.total_duration), 7.84),
		"Steven sample uses 11 frames, A=1.10 and a 7.84s opening")
	check(entrance.player_name() == "佑树" and entrance.opponent_name() == "大吾",
		"banner names come from actual trainer identities")
	var expected_spans := {
		"banner_in": [0.0, 0.84], "banner_hold": [0.84, 1.42], "banner_out": [1.42, 1.78],
		"push_in": [1.78, 2.08], "action": [2.08, 3.18], "enemy_hold": [3.18, 3.38],
		"whip": [3.38, 3.54], "player_closeup": [3.54, 4.34], "pull_back": [4.34, 4.74],
		"arena_hold": [4.74, 4.84], "throw_player": [4.84, 5.74], "player_burst": [5.74, 6.39],
		"throw_enemy": [6.39, 7.29], "enemy_burst": [7.29, 7.84],
	}
	var spans: Dictionary = entrance.phase_bounds()
	var spans_ok := true
	for span_name: String in expected_spans.keys():
		var actual: Array = spans[span_name]
		var expected: Array = expected_spans[span_name]
		spans_ok = spans_ok and approx(float(actual[0]), float(expected[0])) and approx(float(actual[1]), float(expected[1]))
	check(spans_ok and spans.size() == expected_spans.size(), "Steven timeline matches every storyboard beat")
	check(approx(Entrance.release_time(0, 1.10), 5.74) and approx(Entrance.release_time(1, 1.10), 7.29)
		and approx(Entrance.total_duration_for(1.10), 7.84), "Steven throw releases and finish match the spec")

	var player_sprite: Sprite3D = battle.world_view.get_node("PlayerTrainer")
	var enemy_sprite: Sprite3D = battle.world_view.get_node("OpponentTrainer")
	var player_proxy: Sprite3D = battle.world_view.sprite_for(battle.player)
	var enemy_proxy: Sprite3D = battle.world_view.sprite_for(battle.enemy)
	check(player_sprite.texture.atlas.resource_path.ends_with("/assets/trainers/entrance/brendan.png")
		and enemy_sprite.texture.atlas.resource_path.ends_with("/assets/trainers/entrance/opponents/CHAMPION_Steven.png"),
		"battle sidelines use Brendan and the drawn opponent's runtime PNG")
	check(player_sprite.texture_filter == BaseMaterial3D.TEXTURE_FILTER_NEAREST
		and enemy_sprite.texture_filter == BaseMaterial3D.TEXTURE_FILTER_NEAREST
		and player_sprite.billboard == BaseMaterial3D.BILLBOARD_ENABLED,
		"trainer sprites keep nearest-neighbor billboard rendering")
	check(approx(player_sprite.pixel_size * float(battle._player_trainer_profile.visible_height), ENTRANCE_PORTRAIT_HEIGHT)
		and approx(enemy_sprite.pixel_size * float(profile.visible_height), ENTRANCE_PORTRAIT_HEIGHT),
		"Entrance portraits use the reduced 24-unit visible world height for the stadium-scale framing")
	check(player_sprite.offset.is_equal_approx(Vector2(-battle._player_trainer_profile.anchor_in_bbox.x, 0.0))
		and enemy_sprite.offset.is_equal_approx(Vector2(-profile.anchor_in_bbox.x, 0.0)),
		"trainer sprite offsets use the fixed foot anchor instead of -64")
	var player_field: Sprite3D = battle.world_view.get_node("PlayerFieldTrainer")
	var enemy_field: Sprite3D = battle.world_view.get_node("OpponentFieldTrainer")
	check(not player_field.visible and not enemy_field.visible,
		"side-view field sprites stay hidden while the entrance portraits are on camera")
	check(entrance.visible and not player_proxy.visible and not enemy_proxy.visible,
		"opening starts on banners with both fighters hidden")

	var starting_hp: int = battle.player.hp
	var starting_position: Vector2 = battle.player.position
	_at(battle, 0.50)
	check(entrance.phase() == "banner_in" and _camera_exact_overview(battle, overview, overview_offset)
		and not player_proxy.visible and not enemy_proxy.visible, "banners slide in over the overview")
	_at(battle, 1.00)
	check(entrance.phase() == "banner_hold" and enemy_sprite.texture.region.position.x == float(profile.bbox.position.x),
		"banner hold keeps the opponent's banner frame static")
	_at(battle, 1.60)
	check(entrance.phase() == "banner_out" and _camera_exact_overview(battle, overview, overview_offset),
		"banner exit reveals the arena without moving the camera early")
	_at(battle, 1.92)
	check(entrance.phase() == "push_in" and not camera.transform.is_equal_approx(overview)
		and entrance.enemy_action_frame() == 0, "camera pushes toward the opponent before any action frame")
	_at(battle, 2.20)
	check(entrance.phase() == "action" and entrance.enemy_action_frame() == 1
		and is_equal_approx(camera.fov, 10.0),
		"action starts at 2.08 with frame 1 after one 0.10s slot on the telephoto close-up camera")

	var foot_world: Vector3 = battle.world_view.world_point(battle.TRAINER_EDGES[1], 0.0)
	var foot_screen := camera.unproject_position(foot_world)
	var portrait_fraction := ENTRANCE_PORTRAIT_FRACTION
	check(absf(foot_screen.x - 896.0 * 0.50) < 1.5
		and absf(foot_screen.y - 640.0 * (0.5 + portrait_fraction * 0.5)) < 1.5,
		"enemy focus centers Steven with feet at 82%% screen height (got %s)" % foot_screen)
	var top_screen := camera.unproject_position(foot_world + Vector3(0.0, ENTRANCE_PORTRAIT_HEIGHT, 0.0))
	check(absf((foot_screen.y - top_screen.y) / 640.0 - portrait_fraction) < 0.012,
		"enemy close-up magnifies the 24-unit portrait to the 64%% reference share of screen height")
	var enemy_step_x := float(ArenaLayout.STAND_OPENING.end.x) + 20.0
	var enemy_step_foot := camera.unproject_position(Vector3(enemy_step_x, 0.0, 598.0))
	var enemy_step_top := camera.unproject_position(Vector3(enemy_step_x, 31.0, 598.0))
	check(absf(enemy_step_foot.y - enemy_step_top.y) > absf(foot_screen.y - top_screen.y),
		"The first spectator step behind the opponent looks taller on screen than the whole portrait")
	# 动作段逐帧检查：0..10 全部命中且顺序保留，不重排重复帧。
	var visited: Array[int] = []
	for frame in range(11):
		var mid := 2.08 + (float(frame) + 0.5) * 1.10 / 11.0
		_at(battle, mid)
		visited.append(entrance.enemy_action_frame())
		var fs := int(profile.frame_size.x)
		var bbox: Rect2i = profile.bbox
		check(enemy_sprite.texture.region.position.is_equal_approx(
			Vector2(frame * fs + bbox.position.x, bbox.position.y)),
			"Steven action slot %d draws source frame %d" % [frame, frame])
		if frame > 0:
			check(foot_screen.distance_to(camera.unproject_position(foot_world)) < 0.01,
				"foot anchor stays fixed during Steven action frame %d" % frame)
	check(visited == [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10],
		"Steven action visits all 11 frames in order")
	_at(battle, 3.10)
	check(entrance.enemy_action_frame() == 10, "Steven reaches his pointing pose before the hold")
	_at(battle, 3.28)
	check(entrance.phase() == "enemy_hold" and entrance.enemy_action_frame() == 10
		and enemy_sprite.texture.region.position.x == float(10 * int(profile.frame_size.x) + profile.bbox.position.x),
		"last frame holds for 0.20s without bouncing back")
	_at(battle, 3.35)
	check(entrance.phase() == "enemy_hold" and _camera_exact_overview(battle, overview, overview_offset) == false
		and not camera.transform.is_equal_approx(overview), "enemy hold remains on the focused camera")

	_at(battle, 3.46)
	check(entrance.phase() == "whip" and _camera_exact_overview(battle, overview, overview_offset) == false,
		"0.16s whip moves the camera across the court")
	_at(battle, 3.60)
	var player_foot_world: Vector3 = battle.world_view.world_point(battle.TRAINER_EDGES[0], 0.0)
	var player_foot := camera.unproject_position(player_foot_world)
	var start_scale := lerpf(0.94, 1.0, smoothstep(0.0, Entrance.PLAYER_PUSH, 0.06))
	var player_head := camera.unproject_position(player_foot_world + Vector3(0.0, ENTRANCE_PORTRAIT_HEIGHT, 0.0))
	check(entrance.phase() == "player_closeup" and absf(player_foot.x - 896.0 * 0.50) < 1.5
		and absf(player_foot.y - 640.0 * (0.5 + portrait_fraction * start_scale * 0.5)) < 1.5
		and absf((player_foot.y - player_head.y) / 640.0 - portrait_fraction * start_scale) < 0.012,
		"whip ends on centered Brendan with the in-progress push-in scale")
	_at(battle, 3.95)
	player_foot = camera.unproject_position(player_foot_world)
	var player_head_full := camera.unproject_position(player_foot_world + Vector3(0.0, ENTRANCE_PORTRAIT_HEIGHT, 0.0))
	check(absf((player_head_full.y - player_foot.y) / -640.0 - portrait_fraction) < 0.012
		and absf(player_foot.x - 896.0 * 0.50) < 1.5
		and absf(player_foot.y - 640.0 * (0.5 + portrait_fraction * 0.5)) < 1.5
		and entrance.enemy_action_frame() == 10,
		"Brendan close-up pushes in 6% and holds without limb motion")
	var player_step_x := float(ArenaLayout.STAND_OPENING.position.x) - 20.0
	var player_step_foot := camera.unproject_position(Vector3(player_step_x, 0.0, 598.0))
	var player_step_top := camera.unproject_position(Vector3(player_step_x, 31.0, 598.0))
	check(absf(player_step_foot.y - player_step_top.y) > absf(player_foot.y - player_head_full.y),
		"The first spectator step behind the player is taller on screen than the whole portrait")
	_at(battle, 4.20)
	check(entrance.phase() == "player_closeup" and enemy_sprite.texture.region.position.x
		== float(int(profile.edge_frame) * int(profile.frame_size.x) + profile.bbox.position.x),
		"opponent returns to the edge pose after their close-up")

	_at(battle, 4.45)
	check(entrance.phase() == "pull_back" and not _camera_exact_overview(battle, overview, overview_offset),
		"pull-back is still returning from the close-up")
	_at(battle, 4.75)
	check(entrance.phase() == "arena_hold" and _camera_exact_overview(battle, overview, overview_offset)
		and battle._entrance_camera_active == false and entrance.clock < entrance.first_throw(),
		"overview is restored exactly before the first throw")
	check(player_field.visible and enemy_field.visible
		and not player_sprite.visible and not enemy_sprite.visible,
		"pulling back to the overview swaps both trainers to their side-view map sprites immediately")
	check(not player_proxy.visible and not enemy_proxy.visible, "no fighter appears before the first throw")
	_at(battle, 4.83)
	check(not player_proxy.visible and not enemy_proxy.visible, "fighters remain hidden until the throw window opens")

	_at(battle, 5.10)
	check(player_proxy.visible == false and enemy_proxy.visible == false and entrance.phase() == "throw_player",
		"first throw is in flight and no fighter has landed yet")
	_at(battle, 5.73)
	check(player_proxy.visible == false and enemy_proxy.visible == false, "player fighter stays hidden right before release")
	_at(battle, 5.75)
	check(player_proxy.visible and not enemy_proxy.visible
		and battle._entrance_cry.stream.resource_path.ends_with("/0658.mp3"),
		"player fighter appears only after their own release and plays their cry")
	_at(battle, 6.50)
	check(player_proxy.visible and enemy_proxy.visible == false, "second throw is in flight while only the player is out")
	_at(battle, 7.30)
	check(player_proxy.visible and enemy_proxy.visible
		and battle._entrance_cry.stream.resource_path.ends_with("/0257.mp3"),
		"enemy fighter appears after their own release and plays their cry")
	_at(battle, 7.80)
	check(battle.is_showing_entrance() and entrance.phase() == "enemy_burst"
		and battle.frame_number == 0 and battle.player.hp == starting_hp
		and battle.player.position == starting_position, "combat stays frozen through the 7.84s opening")
	battle._physics_process(0.05)
	check(not battle.is_showing_entrance() and not entrance.visible
		and battle.frame_number == 0 and battle.player.hp == starting_hp
		and battle.player.position == starting_position,
		"finishing the opening does not advance the battle")
	check(_camera_exact_overview(battle, overview, overview_offset) and not battle._entrance_camera_active,
		"finish restores exact overview camera and offsets")
	check(player_proxy.visible and enemy_proxy.visible
		and enemy_sprite.texture.region.position.x == float(int(profile.edge_frame) * int(profile.frame_size.x) + profile.bbox.position.x)
		and player_sprite.texture.atlas.resource_path.ends_with("/assets/trainers/entrance/brendan.png"),
		"finish restores both sideline poses and identities")
	check(player_field.visible and enemy_field.visible
		and not player_sprite.visible and not enemy_sprite.visible,
		"the side-view map sprites remain in place when the entrance finishes")
	check(not battle.hud.skill_buttons[0].disabled, "skill controls unlock when the entrance finishes")
	# 换人演出沿用同一个敌方身份。
	battle._physics_process(1.0 / 60.0)
	check(battle.frame_number == 1, "first normal simulation frame runs after the entrance")
	battle.finish_entrance()
	battle.switch_player_to_slot(1)
	check(not battle._trainer_entrance.swaps[0].is_empty(), "player switch still starts the existing ball overlay")
	for step in 25:
		battle._physics_process(1.0 / 60.0)
	check(enemy_sprite.texture.atlas.resource_path.ends_with("/assets/trainers/entrance/opponents/CHAMPION_Steven.png"),
		"switch animation keeps the same opponent trainer art")
	battle.free()
	await process_frame


func _check_short_and_long() -> void:
	var bertha = _spawn_battle("ELITEFOUR_Bertha", [252], [257])
	await process_frame
	var short_entrance: Node = bertha._trainer_entrance
	check(int(bertha._opponent_trainer_profile.frame_count) == 3
		and approx(float(short_entrance.action_duration), 0.80)
		and approx(float(short_entrance.total_duration), 7.54)
		and approx(Entrance.release_time(0, 0.80), 5.44)
		and approx(Entrance.release_time(1, 0.80), 6.99),
		"shortest Bertha strip (3 frames) uses A=0.80 and 7.54s total")
	var bertha_cam: Camera3D = bertha.world_camera
	var bertha_overview := bertha_cam.transform
	_at(bertha, 4.53)
	check(short_entrance.phase() == "arena_hold" and bertha_cam.transform.is_equal_approx(bertha_overview)
		and short_entrance.clock < short_entrance.first_throw(), "Bertha overview is restored before 4.54s throw")
	_at(bertha, 5.43)
	check(not bertha.world_view.sprite_for(bertha.player).visible, "Bertha first fighter still hidden at 5.43s")
	_at(bertha, 5.45)
	check(bertha.world_view.sprite_for(bertha.player).visible and not bertha.world_view.sprite_for(bertha.enemy).visible,
		"Bertha first release happens at 5.44s")
	_at(bertha, 7.00)
	check(bertha.world_view.sprite_for(bertha.enemy).visible, "Bertha second release happens at 6.99s")
	_at(bertha, 7.53)
	check(bertha.is_showing_entrance(), "Bertha opening still active at 7.53s")
	bertha._physics_process(0.02)
	check(not bertha.is_showing_entrance(), "Bertha opening ends at 7.54s")
	bertha.free()
	await process_frame

	var bianca = _spawn_battle("POKEMONTRAINER_Bianca", [252], [257])
	await process_frame
	var long_entrance: Node = bianca._trainer_entrance
	var bianca_profile: Dictionary = bianca._opponent_trainer_profile
	check(String(bianca_profile.name) == "白露" and int(bianca_profile.frame_count) == 48
		and approx(float(long_entrance.action_duration), 4.80)
		and approx(float(long_entrance.total_duration), 11.54),
		"longest Bianca strip (48 frames) uses its full A=4.80 and 11.54s total")
	var first_button: Button = bianca.hud.skill_buttons[0]
	for frame in range(48):
		var mid := 2.08 + (float(frame) + 0.5) * 4.80 / 48.0
		_at(bianca, mid)
		check(long_entrance.enemy_action_frame() == frame, "Bianca plays source frame %d in order" % frame)
	_at(bianca, 6.86)
	check(long_entrance.phase() == "action" and long_entrance.enemy_action_frame() == 47,
		"Bianca action lasts through every one of her 48 frames (until 6.88s)")
	_at(bianca, 6.98)
	check(long_entrance.phase() == "enemy_hold" and long_entrance.enemy_action_frame() == 47,
		"Bianca holds last frame after the long action")
	_at(bianca, 8.60)
	check(bianca.is_showing_entrance() and first_button.disabled, "longest opening is not cut at the Steven 7.84s mark")
	bianca._entrance_time = 11.55
	bianca._physics_process(0.0)
	check(not bianca.is_showing_entrance() and not first_button.disabled, "longest opening finishes at 11.54s")
	battle_free(bianca)
	await process_frame


func battle_free(node) -> void:
	node.free()


func _check_manual_overrides() -> void:
	var expectations := {
		"LEADER_Burgh": [16, 16, 16, 6, 16],
		"LEADER_Elesa2": [12, 12, 12, 8, 12],
		"SUBWAYBOSS_Emmet": [12, 12, 12, 0, 12],
		"SUBWAYBOSS_Ingo": [12, 12, 12, 0, 12],
		"ELITEFOUR_Shauntal": [17, 17, 17, 0, 17],
		"LEADER_Gardenia": [13, 13, 13, 3, 13],
		"LEADER_Brycen": [19, 19, 19, 0, 19],
	}
	for id: String in expectations.keys():
		var entry := Catalog.by_id(id)
		var values: Array = expectations[id]
		check(int(entry.banner_frame) == values[0] and int(entry.edge_frame) == values[1]
			and int(entry.hold_frame) == values[2] and int(entry.action_start) == values[3]
			and int(entry.action_end) == values[4] and not String(entry.manual_override).is_empty(),
			"%s keeps its manually reviewed banner/edge/action frames" % id)
	# Elesa2 的实际播放帧从 8 到 12，切片偏移仍指向原条带。
	var elesa = _spawn_battle("LEADER_Elesa2", [252], [257])
	await process_frame
	var entrance = elesa._trainer_entrance
	check(String(elesa._opponent_trainer_profile.name) == "小菊儿"
		and approx(float(entrance.action_duration), 0.80) and approx(float(entrance.total_duration), 7.54),
		"Elesa2 uses the five complete frames (8-12) on a 0.80s action")
	var seen: Array[int] = []
	for step in 5:
		_at(elesa, 2.08 + (float(step) + 0.5) * 0.80 / 5.0)
		seen.append(entrance.enemy_action_frame())
	check(seen == [8, 9, 10, 11, 12], "Elesa2 plays frames 8..12 without the occluded source frames")
	var elesa_sprite: Sprite3D = elesa.world_view.get_node("OpponentTrainer")
	check(elesa_sprite.texture.region.position.x == float(12 * 200 + elesa._opponent_trainer_profile.bbox.position.x),
		"Elesa2 edge/banner frame is the complete final pose")
	elesa.free()
	await process_frame


func _check_skip_phases() -> void:
	var phases := {
		"banner": 0.60,
		"enemy_action": 2.50,
		"player_closeup": 3.90,
		"pull_back": 4.45,
		"throw_player": 5.20,
		"throw_enemy": 6.60,
	}
	for label: String in phases.keys():
		var battle = _spawn_battle("CHAMPION_Steven")
		await process_frame
		var camera: Camera3D = battle.world_camera
		var overview := camera.transform
		var offset := Vector2(camera.h_offset, camera.v_offset)
		var entrance = battle._trainer_entrance
		var depth := 4 if label == "enemy_action" or label == "throw_player" else 0
		_at(battle, float(phases[label]))
		var space := InputEventKey.new()
		space.physical_keycode = KEY_SPACE
		space.pressed = true
		battle._unhandled_key_input(space)
		check(battle._skip_entrance_requested, "skip input is accepted during %s" % label)
		battle._physics_process(1.0 / 60.0)
		check(not battle.is_showing_entrance() and not entrance.visible
			and battle.frame_number == 0 and battle.world_view.sprite_for(battle.player).visible
			and battle.world_view.sprite_for(battle.enemy).visible,
			"skip during %s lands directly in ready combat without advancing frames" % label)
		check(_camera_exact_overview(battle, overview, offset) and not battle._entrance_camera_active,
			"skip during %s clears the entrance camera" % label)
		check(entrance.swaps[0].is_empty() and entrance.swaps[1].is_empty(),
			"skip during %s leaves no swap overlay behind" % label)
		var enemy_sprite: Sprite3D = battle.world_view.get_node("OpponentTrainer")
		var profile: Dictionary = battle._opponent_trainer_profile
		check(enemy_sprite.texture.region.position.x
			== float(int(profile.edge_frame) * int(profile.frame_size.x) + profile.bbox.position.x)
			and enemy_sprite.rotation.is_zero_approx(), "skip during %s restores the edge pose" % label)
		var voices_quiet: bool = not battle._entrance_cry.playing
		for voice in battle._entrance_voices:
			voices_quiet = voices_quiet and (not is_instance_valid(voice) or not voice.playing)
		check(voices_quiet and battle._entrance_voices.is_empty(),
			"skip during %s stops pending entrance voices" % label)
		check(not battle.hud.skill_buttons[0].disabled, "skip during %s unlocks controls" % label)
		battle._physics_process(1.0 / 60.0)
		check(battle.frame_number == 1, "combat runs immediately after skipping during %s" % label)
		battle.free()
		await process_frame
	# 开场第一帧直接跳过。
	var quick = _spawn_battle("CHAMPION_Cynthia")
	await process_frame
	var quick_camera: Camera3D = quick.world_camera
	var quick_overview := quick_camera.transform
	quick._skip_entrance_requested = true
	quick._physics_process(1.0 / 60.0)
	check(not quick.is_showing_entrance() and quick_camera.transform.is_equal_approx(quick_overview)
		and quick.frame_number == 0 and quick.world_view.sprite_for(quick.enemy).visible,
		"immediate skip at clock zero restores combat cleanly")
	quick.free()
	await process_frame


func _check_rematch_cycle() -> void:
	var game = MainScene.instantiate()
	root.add_child(game)
	game.player_id = 252
	game.opponent_id = 257
	game.forced_opponent_trainer_id = ""
	await process_frame
	var previous_person := ""
	var chosen_people: Array[String] = []
	var chosen_ids: Array[String] = []
	var chosen_names: Array[String] = []
	for round_index in 12:
		game._show_battle()
		await process_frame
		var battle = game.current_view
		battle.set_physics_process(false)
		var profile: Dictionary = battle._opponent_trainer_profile
		var entrance = battle._trainer_entrance
		var id := String(profile.id)
		var person := String(profile.person_key)
		check(String(battle.opponent_trainer_id) == id and String(game.opponent_trainer_id) == id,
			"round %d keeps one opponent identity from main to battle" % round_index)
		check(round_index == 0 or person != previous_person,
			"round %d avoids the previous opponent person" % round_index)
		check(entrance.opponent_profile.id == profile.id and entrance.opponent_name() == String(profile.name),
			"round %d banner uses the drawn opponent" % round_index)
		check(entrance.player_name() == "佑树"
			and battle.world_view.get_node("PlayerTrainer").texture.atlas.resource_path.ends_with("/brendan.png"),
			"round %d keeps Brendan as the player trainer" % round_index)
		var enemy_sprite: Sprite3D = battle.world_view.get_node("OpponentTrainer")
		check(enemy_sprite.texture.atlas.resource_path.ends_with("/opponents/%s.png" % id)
			and battle.world_view.get_node("PlayerTrainer").texture_filter == BaseMaterial3D.TEXTURE_FILTER_NEAREST,
			"round %d sideline art matches the banner identity" % round_index)
		check(float(battle._trainer_entrance.total_duration) > 7.5 and float(battle._trainer_entrance.total_duration) <= 11.54,
			"round %d duration adapts to the drawn action" % round_index)
		chosen_people.append(person)
		chosen_ids.append(id)
		chosen_names.append(String(profile.name))
		previous_person = person
		# 窗口/焦点变化或跳过都不会重新抽签。
		var camera: Camera3D = battle.world_camera
		battle._fit_arena_camera()
		check(battle._opponent_trainer_profile.id == profile.id and String(battle.opponent_trainer_id) == id,
			"round %d keeps identity after a camera refit" % round_index)
		battle.finish_entrance()
		check(not battle.is_showing_entrance() and battle.world_view.get_node("OpponentTrainer").texture.atlas.resource_path.ends_with("/opponents/%s.png" % id),
			"round %d keeps sideline identity through combat" % round_index)
		if round_index < 11:
			battle.rematch_requested.emit()
			await process_frame
	var distinct := {}
	for person in chosen_people:
		distinct[person] = true
	check(distinct.size() >= 8, "12 consecutive rematches visibly rotate opponents (%d distinct people)" % distinct.size())
	print("Rematch trainers: ", ", ".join(chosen_names))
	print("Rematch IDs: ", ", ".join(chosen_ids))
	game.queue_free()
	await process_frame

	# 同种子独立随机源产生可复现的抽取序列，说明随机源独立于战斗。
	var a := Catalog.make_rng(20261221)
	var b := Catalog.make_rng(20261221)
	var same := true
	for index in 20:
		var left: Dictionary = Catalog.draw(a, "", "")
		var right: Dictionary = Catalog.draw(b, "", "")
		same = same and left.id == right.id
	check(same, "independent trainer RNG is reproducible with an explicit seed")
