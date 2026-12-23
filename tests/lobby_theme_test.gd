extends SceneTree
## 「绯红纸影」主题回归：亮红实底按钮、深红描边、淡紫面板与文字对比度。

const Paint = preload("res://scripts/lobby/lobby_palette.gd")
const Look = preload("res://scripts/lobby/lobby_skin.gd")

var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_check(Paint.CRIMSON.is_equal_approx(Color("#d61b3c"))
		and Paint.CRIMSON_DARK.is_equal_approx(Color("#b7132e")),
		"Theme reds are sampled from the party page: #D61B3C and #B7132E.")
	_check(Paint.PAPER_WARM.is_equal_approx(Color("#fcfdfa"))
		and Paint.PAPER_LAVENDER.is_equal_approx(Color("#e7e7f5")),
		"Warm paper and pale lavender are shared from the party page.")
	_check(Paint.LIGHT_PANEL.is_equal_approx(Paint.PAPER_LAVENDER)
		and Paint.LIGHT_PANEL_EDGE.is_equal_approx(Color("#c8c1db"))
		and Paint.LIGHT_INK.is_equal_approx(Color("#181014"))
		and Paint.LIGHT_MUTED.is_equal_approx(Color("#5b4f6a")),
		"Battle card and function bar backgrounds use the pale lavender behind the party GIF.")
	_check(Paint.FLAT_BUTTON_HOVER.is_equal_approx(Color("#d92441"))
		and Paint.SELECTED.is_equal_approx(Color("#d61b3c")),
		"Flat option/button fills use #D61B3C and a slightly lighter hover red.")
	_check(Paint.PANEL.is_equal_approx(Color("#2c0b16")) and Paint.ROW.is_equal_approx(Color("#4d1828"))
		and Paint.FOCUS.is_equal_approx(Color("#ffe58a")),
		"Lobby bookkeeping surfaces keep the deep wine tiers and gold focus ring.")
	_check(Paint.SELECTED_HOVER.is_equal_approx(Color("#de2947"))
		and Paint.SELECTED_EDGE.is_equal_approx(Color("#ffa6b4")),
		"Selected rose states keep their hover red and soft edge.")
	_check(Paint.PRIMARY.is_equal_approx(Color("#d61b3c"))
		and Paint.PRIMARY_INK.is_equal_approx(Color("#fff9ec")),
		"The main action uses the light red plate with warm white ink.")
	_check(_contrast(Paint.INK, Paint.PANEL) >= 7.0, "Primary text is bright on deep wine.")
	_check(_contrast(Paint.MUTED, Paint.PANEL) >= 4.5, "Secondary text keeps readable contrast.")
	_check(_contrast(Paint.FAINT, Paint.PANEL) >= 4.5, "Faint helper text keeps readable contrast.")
	_check(_contrast(Paint.WHITE, Paint.SELECTED) >= 4.5
		and _contrast(Paint.WHITE, Paint.SELECTED_HOVER) >= 4.5,
		"Selected option text stays readable.")
	_check(_contrast(Paint.INK, Paint.CRIMSON) >= 4.5
		and _contrast(Paint.INK, Paint.FLAT_BUTTON_HOVER) >= 4.5
		and _contrast(Paint.PRIMARY_INK, Paint.CRIMSON) >= 4.5,
		"Flat red buttons keep warm white labels readable in normal and hover states.")
	_check(_contrast(Paint.LIGHT_INK, Paint.LIGHT_PANEL) >= 7.0
		and _contrast(Paint.LIGHT_MUTED, Paint.LIGHT_PANEL) >= 4.5
		and _contrast(Paint.INK_BLACK, Paint.LIGHT_PANEL) >= 7.0,
		"Lavender panels keep dark ink, muted text and focus rings readable.")
	_check(Paint.PAPER_CARD.is_equal_approx(Color("#ffffff"))
		and Paint.PAPER.is_equal_approx(Color("#fbfafd"))
		and Paint.PAPER_INK.is_equal_approx(Color("#2c1922")),
		"Move editor uses the warm white paper page with deep wine ink.")
	_check(Paint.SILVER_PAGE_TOP.is_equal_approx(Color("#f4f5f8"))
		and Paint.SILVER_PAGE_BOTTOM.is_equal_approx(Color("#e5e1e8")),
		"Move editor backdrop keeps the restrained silver-white gradient.")
	_check(_contrast(Paint.PAPER_INK, Paint.PAPER_CARD) >= 7.0
		and _contrast(Paint.PAPER_MUTED, Paint.PAPER_CARD) >= 4.5
		and _contrast(Paint.PAPER_FAINT, Paint.PAPER) >= 4.0,
		"White move page keeps primary, secondary and minor text readable.")
	_check(Paint.METAL_TOP.is_equal_approx(Color("#df3050"))
		and Paint.METAL_HIGH.is_equal_approx(Color("#d61b3c"))
		and Paint.METAL_LOW.is_equal_approx(Color("#b7132e"))
		and Paint.METAL_REFLECT.is_equal_approx(Color("#cc1833"))
		and _contrast(Paint.WHITE, Paint.METAL_HIGH) >= 4.5
		and _contrast(Paint.WHITE, Paint.METAL_LOW) >= 4.5,
		"Move editor metal buttons reuse the red family with readable white labels.")
	_check(Paint.ROSE_ACCENT.is_equal_approx(Paint.CRIMSON)
		and Paint.ROSE_ACCENT_DARK.is_equal_approx(Paint.CRIMSON_DARK)
		and Paint.ROSE_CARD.is_equal_approx(Paint.PAPER_WARM)
		and Paint.ROSE_PLATE_BOTTOM.is_equal_approx(Paint.PAPER_LAVENDER),
		"Select/name pages share the crimson accent, paper card and lavender stage.")
	# 本轮要求按钮不要渐变：大厅按钮不再调用任何渐变压边，改用纯色填充。
	var lobby_buttons := FileAccess.get_file_as_string("res://scripts/lobby/lobby_button.gd")
	_check(not lobby_buttons.contains("Finish.beveled")
		and not lobby_buttons.contains("ring_gradient")
		and not lobby_buttons.contains("metal_gradient")
		and lobby_buttons.contains("Paint.FLAT_BUTTON_HOVER")
		and lobby_buttons.contains("Paint.CRIMSON"),
		"Lobby buttons use flat red fills without gradient finishes.")
	var lobby_source := FileAccess.get_file_as_string("res://scenes/lobby/player_lobby.gd")
	_check(lobby_source.contains("Paint.LIGHT_PANEL")
		and lobby_source.contains("Paint.LIGHT_INK"),
		"Battle card and function bar use the pale lavender surface with dark ink.")
	var party_source := FileAccess.get_file_as_string("res://scenes/lobby/party_page.gd")
	_check(party_source.contains("Paint.FLAT_BUTTON_HOVER") and party_source.contains("Paint.CRIMSON"),
		"Party page action buttons use flat light-red fills.")
	_check(Look.PANEL.is_equal_approx(Color("#232321")),
		"Other dark flows keep their shared palette; the theme override stays scoped.")
	if failures == 0:
		print("Lobby theme: crimson palette, lavender panels, flat red buttons and contrast verified.")
	quit(0 if failures == 0 else 1)


func _contrast(a: Color, b: Color) -> float:
	var la := _luminance(a)
	var lb := _luminance(b)
	return (maxf(la, lb) + 0.05) / (minf(la, lb) + 0.05)


func _luminance(color: Color) -> float:
	var linear := color.srgb_to_linear()
	return 0.2126 * linear.r + 0.7152 * linear.g + 0.0722 * linear.b


func _check(condition: bool, message: String) -> bool:
	if not condition:
		failures += 1
		push_error(message)
	return condition
