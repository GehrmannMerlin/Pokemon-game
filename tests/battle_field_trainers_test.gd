extends SceneTree
## 场边侧身行走图目录：所有无尽 NPC、旧对手与玩家佑树都有可加载的侧帧与脚底锚点。

const Field = preload("res://scripts/playtest/battle_field_trainer_catalog.gd")
const EndlessTrainers = preload("res://scripts/playtest/endless_trainer_catalog.gd")
const TrainerCatalog = preload("res://scripts/playtest/trainer_catalog.gd")

var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_check(Field.count() == 180, "Field catalog contains the player and all 179 endless NPCs (%d)." % Field.count())
	var all_ok := true
	for name_key: String in Field.names():
		var entry := Field.for_profile({"name": name_key})
		if entry.is_empty():
			all_ok = false
			continue
		var texture: Texture2D = entry.texture
		var frame_size: Vector2 = entry.frame_size
		if texture == null or texture.get_size() != frame_size:
			all_ok = false
			continue
		var bbox: Rect2i = entry.bbox
		var foot: Vector2 = entry.foot_anchor
		if bbox.size.x <= 0 or bbox.size.y <= 0 or foot.x < float(bbox.position.x) \
				or foot.x > float(bbox.end.x) or foot.y != float(bbox.end.y):
			all_ok = false
		if String(entry.source_facing) != "left":
			all_ok = false
		if frame_size != Vector2(16, 32) and frame_size != Vector2(32, 32):
			all_ok = false
	_check(all_ok, "Every field sprite loads with a valid side-on cell, bbox, foot anchor and left-facing source.")
	var missing_endless: Array[String] = []
	for asset: Dictionary in EndlessTrainers.all():
		if Field.for_profile(asset).is_empty():
			missing_endless.append(String(asset.get("name", "")))
	_check(missing_endless.is_empty(), "Every endless NPC portrait has a matching field sprite (%s)." % ", ".join(missing_endless))
	var missing_legacy: Array[String] = []
	for asset: Dictionary in TrainerCatalog.all():
		if Field.for_profile(asset).is_empty():
			missing_legacy.append(String(asset.get("name", "")))
	_check(missing_legacy.is_empty(), "Every legacy animated opponent has a matching field sprite.")
	_check(Field.for_profile({"name": "不存在的训练家"}).is_empty(), "Unknown trainer names fall back without throwing.")
	var brendan := Field.for_profile({"name": "佑树"})
	var iono := Field.for_profile({"name": "奇树"})
	_check(not brendan.is_empty() and String(brendan.file).ends_with("/sprites/brendan.png")
		and brendan.frame_size == Vector2(16, 32), "Player 佑树 uses the 16×32 overworld side frame.")
	_check(not iono.is_empty() and String(iono.file).ends_with("/sprites/iono.png")
		and float(iono.pixel_size) > 0.0, "Archive NPC 奇树 uses the extracted side-view sprite.")
	if failures == 0:
		print("Battle field trainer catalog passed: 180 side-view sprites, all portraits matched, valid anchors.")
	quit(0 if failures == 0 else 1)


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)
