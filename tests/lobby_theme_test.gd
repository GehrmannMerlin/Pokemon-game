extends SceneTree
## 大厅「宝可梦蓝金」主题回归：深钴蓝面板、宝可梦蓝选中态、冠军金主操作及文字对比度。

const Paint = preload("res://scripts/lobby/lobby_palette.gd")
const Look = preload("res://scripts/lobby/lobby_skin.gd")

var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_check(Paint.PANEL.is_equal_approx(Color("#1b2c66")) and Paint.ROW.is_equal_approx(Color("#2d4690")),
		"Lobby panels use the deep cobalt-blue tiers instead of near-black.")
	_check(Paint.SELECTED.is_equal_approx(Color("#3b4cca"))
		and Paint.SELECTED_HOVER.is_equal_approx(Color("#495ce2")),
		"Expanded mode selection uses Pokémon Blue instead of terracotta.")
	_check(Paint.PRIMARY.is_equal_approx(Color("#ffcb05"))
		and Paint.PRIMARY_INK.is_equal_approx(Color("#16245a")),
		"The main action uses Pokémon brand yellow with deep blue ink.")
	_check(Paint.PRIMARY_TOP.is_equal_approx(Color("#ffe978"))
		and Paint.PRIMARY_UPPER.is_equal_approx(Color("#ffc73f"))
		and Paint.PRIMARY_LOWER.is_equal_approx(Color("#ffab25"))
		and Paint.PRIMARY_LOWER_LIGHT.is_equal_approx(Color("#ffd451"))
		and Paint.PRIMARY_LIP.is_equal_approx(Color("#b46a1e")),
		"Gold buttons keep the two-band reflection gradient and amber bevel.")
	_check(Paint.SELECTED_EDGE.is_equal_approx(Color("#a9b8ff"))
		and Paint.FOCUS.is_equal_approx(Color("#ffe788")),
		"Selection and focus edges use soft periwinkle and warm light rings.")
	_check(Paint.OPTION_TOP.is_equal_approx(Color("#3c59b7"))
		and Paint.OPTION_BOTTOM.is_equal_approx(Color("#223a80"))
		and Paint.OPTION_HOVER_TOP.is_equal_approx(Color("#4d6cd4"))
		and Paint.OPTION_HOVER_BOTTOM.is_equal_approx(Color("#2e4c9f")),
		"Secondary buttons, slots and menu options use the upper-lit cobalt gradient.")
	_check(_contrast(Paint.INK, Paint.PANEL) >= 7.0, "Primary text is bright on deep cobalt.")
	_check(_contrast(Paint.MUTED, Paint.PANEL) >= 4.5, "Secondary text keeps readable contrast.")
	_check(_contrast(Paint.FAINT, Paint.PANEL) >= 4.5, "Faint helper text keeps readable contrast.")
	_check(_contrast(Paint.WHITE, Paint.SELECTED) >= 4.5, "Selected mode text stays readable.")
	_check(_contrast(Paint.PRIMARY_INK, Paint.PRIMARY) >= 4.5, "Main action text stays readable.")
	_check(_contrast(Paint.PRIMARY_INK, Paint.PRIMARY_HOVER) >= 4.5, "Hovered main action text stays readable.")
	_check(_contrast(Paint.PRIMARY_INK, Paint.PRIMARY_TOP) >= 4.5
		and _contrast(Paint.PRIMARY_INK, Paint.PRIMARY_LOWER) >= 4.5,
		"Metallic highlight and lower reflection stay readable under the blue ink.")
	_check(_contrast(Paint.INK, Paint.OPTION_TOP) >= 4.5
		and _contrast(Paint.MUTED, Paint.OPTION_BOTTOM) >= 4.5,
		"Upgraded option backgrounds keep primary and secondary text readable.")
	_check(Paint.PAPER_CARD.is_equal_approx(Color("#ffffff"))
		and Paint.PAPER.is_equal_approx(Color("#f7f9ff"))
		and Paint.PAPER_INK.is_equal_approx(Color("#192653")),
		"Move editor uses the white paper page with deep-blue ink.")
	_check(Paint.SILVER_PAGE_TOP.is_equal_approx(Color("#f4f6f8"))
		and Paint.SILVER_PAGE_BOTTOM.is_equal_approx(Color("#e0e5ea")),
		"Move editor backdrop uses the silver-white metallic gradient.")
	_check(Paint.METAL_TOP.is_equal_approx(Color("#5a79ec"))
		and Paint.METAL_HIGH.is_equal_approx(Color("#4b68df"))
		and Paint.METAL_LOW.is_equal_approx(Color("#2d46b5"))
		and Paint.METAL_REFLECT.is_equal_approx(Color("#4464d8")),
		"Move editor buttons use the four-stop cobalt metal reflection.")
	_check(_contrast(Paint.PAPER_INK, Paint.PAPER_CARD) >= 7.0
		and _contrast(Paint.PAPER_MUTED, Paint.PAPER_CARD) >= 4.5
		and _contrast(Paint.PAPER_FAINT, Paint.PAPER) >= 4.0,
		"White move page keeps primary, secondary and minor text readable.")
	_check(_contrast(Paint.WHITE, Paint.METAL_HIGH) >= 4.5
		and _contrast(Paint.WHITE, Paint.METAL_LOW) >= 4.5
		and _contrast(Paint.WHITE, Paint.METAL_TOP) >= 3.0,
		"Blue metal buttons keep white labels readable across the reflection.")
	_check(Look.PANEL.is_equal_approx(Color("#232321")),
		"Other dark flows keep their shared palette; the theme override is lobby-scoped.")
	if failures == 0:
		print("Lobby theme: cobalt panels, Pokémon Blue selection, brand-yellow action and contrast verified.")
	quit(0 if failures == 0 else 1)


func _contrast(a: Color, b: Color) -> float:
	var la := _luminance(a)
	var lb := _luminance(b)
	return (maxf(la, lb) + 0.05) / (minf(la, lb) + 0.05)


func _luminance(color: Color) -> float:
	var linear := color.srgb_to_linear()
	return 0.2126 * linear.r + 0.7152 * linear.g + 0.0722 * linear.b


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)
