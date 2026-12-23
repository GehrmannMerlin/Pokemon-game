extends SceneTree
## 图鉴专属布局回归：去掉查看详情按钮与滚动提示，信息下移，立绘放大并保持水平居中。

const SELECTION_SCENE := preload("res://scenes/playtest/selection.tscn")
const Selection = preload("res://scenes/playtest/selection.gd")

var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var page: Control = SELECTION_SCENE.instantiate()
	page.dex_only = true
	page.show_launcher_return = true
	root.add_child(page)
	await process_frame
	page.set_process(false)
	_check(page.find_child("OpenDetails", true, false) == null,
		"Dex page has no 查看详情 button.")
	_check(not _has_label(page, "旋转左侧的精灵球滚动列表"),
		"Dex page has no ball-rotation hint.")
	_check(page._number_label.position.y == 380.0 and page._name_label.position.y == 402.0
		and page._types_holder.position.y == 452.0,
		"Pokémon info follows the enlarged portrait farther down the stage.")
	var expected_zooms := {252: 5, 254: 4, 6: 3, 493: 4, 249: 2}
	for id: int in expected_zooms:
		page.select_fighter(id)
		await process_frame
		var sprite: TextureRect = page.find_child("DexSprite", true, false)
		var meta: Dictionary = page._meta.get(id, {})
		var zoom: int = expected_zooms[id]
		_check(sprite.size == Vector2(float(meta.w) * zoom, float(meta.h) * zoom),
			"Sprite #%d uses the enlarged dex zoom." % id)
		_check(is_equal_approx(sprite.position.x + sprite.size.x * 0.5, Selection.STAGE_AREA.size.x * 0.5),
			"Sprite #%d stays horizontally centered in the stage." % id)
		_check(sprite.position.y >= Selection.DEX_SPRITE_BOX.position.y
			and sprite.position.y + sprite.size.y <= Selection.DEX_SPRITE_BOX.end.y + 0.01,
			"Sprite #%d fits the enlarged dex portrait box." % id)
		_check(page.find_child("OpenDetails", true, false) == null,
			"Sprite #%d keeps the simplified dex stage." % id)
	await _check_regular_selection_layout()
	page.queue_free()
	await process_frame
	if failures == 0:
		print("Dex layout: simplified footer, downward info and enlarged centered portraits verified.")
	quit(0 if failures == 0 else 1)


func _check_regular_selection_layout() -> void:
	# 非图鉴选人页仍保留原尺寸、滚动提示与查看详情入口。
	var page: Control = SELECTION_SCENE.instantiate()
	root.add_child(page)
	await process_frame
	_check(page.find_child("OpenDetails", true, false) != null,
		"Regular selection page keeps its 查看详情 button.")
	_check(_has_label(page, "旋转左侧的精灵球滚动列表"),
		"Regular selection page keeps its ball-rotation hint.")
	_check(page._number_label.position.y == 352.0 and page._name_label.position.y == 374.0
		and page._types_holder.position.y == 420.0,
		"Regular selection page keeps the original info layout.")
	page.queue_free()


func _has_label(parent: Node, text: String) -> bool:
	for node: Node in parent.find_children("*", "Label", true, false):
		if (node as Label).text == text:
			return true
	return false


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)
