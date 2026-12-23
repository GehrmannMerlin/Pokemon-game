extends SceneTree
## 图鉴属性主题回归：18 种属性的背景、纹样与选中行必须使用同一属性色，侧栏保持炭黑。

const SELECTION_SCENE := preload("res://scenes/playtest/selection.tscn")
const Selection = preload("res://scenes/playtest/selection.gd")

var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var page: Control = SELECTION_SCENE.instantiate()
	page.team_mode = true
	page.show_launcher_return = true
	root.add_child(page)
	var initial_team: Array[int] = [254]
	page.set_team(initial_team)
	await process_frame
	_check_palette()
	var seen := {}
	for id: int in page._order:
		if id == Selection.Plates.ARCEUS:
			continue
		var type := String(page._entries[id].types[0])
		if seen.has(type):
			continue
		page.select_fighter(id)
		_check_type_theme(page, type, "primary %s (#%d)" % [type, id])
		seen[type] = true
	# 飞行系没有以它为主属性的普通条目，用阿尔宙斯切换石板补全 18 种检查。
	page.select_fighter(Selection.Plates.ARCEUS)
	for plate: String in Selection.Plates.TYPES:
		page.weather_items[Selection.Plates.ARCEUS] = plate
		page.call("_refresh_team")
		var type := String(Selection.Plates.element(plate))
		_check_type_theme(page, type, "plate %s" % plate)
		seen[type] = true
	_check(seen.size() == 18, "Dex theme checks cover all 18 types.")
	page.queue_free()
	await process_frame
	if failures == 0:
		print("Dex theme: 18 type backgrounds, icons, selected rows and charcoal panels verified.")
	quit(0 if failures == 0 else 1)


func _check_palette() -> void:
	_check(Selection.PANEL_FILL.is_equal_approx(Color("#292d2e")), "Dex panels use charcoal #292d2e.")
	_check(Selection.ROW_FILL.is_equal_approx(Color("#34393b"))
		and Selection.ROW_EDGE.is_equal_approx(Color("#404749"))
		and Selection.ROW_HOVER.is_equal_approx(Color("#495154")),
		"Dex list rows use the original charcoal tiers.")
	_check(Selection.DIAL_INK.is_equal_approx(Color("#faf8f1"))
		and Selection.DIAL_MUTED.is_equal_approx(Color("#c4ccce")),
		"Dex panel text uses the original warm white and cool gray.")


func _check_type_theme(page: Control, type: String, context: String) -> void:
	var accent: Color = Selection.TYPE_ART.color(type)
	var backdrop: ShaderMaterial = page.get("_backdrop")
	var style: StyleBoxFlat = page.get("_selection_style")
	var row: Button = page._rows[page.selected_id]
	_check(backdrop.shader == Selection.BACKDROP, "%s uses the dex backdrop shader." % context)
	_check(backdrop.get_shader_parameter("type_color").is_equal_approx(accent),
		"%s background uses its type color." % context)
	_check(backdrop.get_shader_parameter("type_icon") == Selection.TYPE_ART.icon(type),
		"%s background uses its repeating type icon." % context)
	_check(style.bg_color.is_equal_approx(accent), "%s selected row uses its type color." % context)
	_check(style.border_width_left == 0 and style.border_width_right == 0
		and style.border_width_top == 0 and style.border_width_bottom == 0,
		"%s selected row is filled without a separate border." % context)
	_check(row.get_theme_stylebox("normal") == style and row.get_theme_stylebox("hover") == style,
		"%s selected row keeps its type color on hover." % context)


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)
