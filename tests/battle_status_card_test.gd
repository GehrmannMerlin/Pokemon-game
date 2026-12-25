extends SceneTree
## Exercise the real battle font, roster, mirrored coordinates and gauge fills.
const HUD = preload("res://scenes/playtest/battle_hud.gd")
const Roster = preload("res://scripts/playtest/roster.gd")
const Gender = preload("res://scripts/pokemon_gender.gd")
const UI = preload("res://scripts/ui/ui_kit.gd")

var checks := 0
var failures := 0

func check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		if failures < 12:
			printerr("FAIL: ", message)

func reflected(a: Rect2, width: float) -> Rect2:
	return Rect2(width - a.end.x, a.position.y, a.size.x, a.size.y)

func inside(a: Rect2, b: Rect2) -> bool:
	return a.position.x >= b.position.x - 0.01 and a.end.x <= b.end.x + 0.01 \
		and a.position.y >= b.position.y - 0.01 and a.end.y <= b.end.y + 0.01

func _initialize() -> void:
	var hud: Variant = HUD.new()
	hud.font = HUD.PIXEL_FONT.duplicate()
	hud.font.antialiasing = TextServer.FONT_ANTIALIASING_NONE
	hud.font.hinting = TextServer.HINTING_NONE
	hud.font.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
	var ash := Roster.get_species(65802)
	check(String(ash.name) == "小智版甲贺忍蛙", "actual long-form roster entry")
	var has_layout: bool = hud.has_method("_status_slots")
	var native_left: Rect2
	if has_layout:
		native_left = hud._status_bounds(896.0, false)
	else:
		native_left = Rect2(Vector2(HUD.STATUS_MARGIN, HUD.STATUS_TOP), HUD.STATUS_SIZE)
	check(native_left.size.x >= 310 and native_left.size.x <= 340, "widen both 272px cards moderately at 896")
	var old_available: float = native_left.size.x - HUD.CONTENT_OUTER - HUD.CONTENT_INSET
	var old_text: String = String(ash.name) + "  " + Gender.MALE
	if not has_layout:
		check(hud.font.get_string_size(old_text, HORIZONTAL_ALIGNMENT_LEFT, -1, HUD.SIZE_MID).x <= old_available,
			"actual native Ash name and gender fit inside the field")
		check(false, "separate fixed name and gender slots; mirrored bars and badge order")
	else:
		_verify(hud)
	hud.free()
	print("HUD_CARD checks=", checks, " failures=", failures)
	quit(1 if failures else 0)

func _verify(hud: Variant) -> void:
	var species: Array = Roster.all().duplicate()
	for id in [65802,49701]:
		var hidden := Roster.get_species(id)
		if hidden and hidden not in species: species.append(hidden)
	check(species.size() >= 536, "includes actual roster plus transformed Ash/shiny forms")
	for width in [640.0,720.0,896.0,1280.0]:
		var left: Rect2 = hud._status_bounds(width, false)
		var right: Rect2 = hud._status_bounds(width, true)
		check(reflected(left,width).is_equal_approx(right), "card mirror at %d" % width)
		check(left.size.y == 80 and left.position == Vector2(20,12), "height/margins unchanged")
		var lane := Rect2(left.end.x + 6, 0, right.position.x - left.end.x - 12, 100)
		for count in [1,2]:
			for i in count:
				var timer: Rect2 = hud._timer_bounds(width,count,i)
				check(inside(timer,lane), "weather / terrain reserve")
				if i > 0:
					var prior: Rect2 = hud._timer_bounds(width,count,0)
					check(not timer.intersects(prior), "two timers do not overlap")
		var a: Dictionary = hud._status_slots(left, false)
		var b: Dictionary = hud._status_slots(right, true)
		for key in ["portrait","name","gender","detail","hp","stamina","hp_label","stamina_label"]:
			check(inside(a[key],left) and inside(b[key],right), "%s in panel" % key)
			check(reflected(a[key],width).is_equal_approx(b[key]), "%s exact horizontal mirror" % key)
		check(a.portrait.end.x <= a.name.position.x and a.name.end.x+4 <= a.gender.position.x, "separate fixed header fields")
		for key in ["hp","stamina"]:
			for ratio in [0.0,0.01,0.2,0.45,0.8,1.0]:
				var p: Rect2 = hud._fill_rect(a[key], ratio, false)
				var e: Rect2 = hud._fill_rect(b[key], ratio, true)
				check(reflected(p,width).is_equal_approx(e) and inside(p,a[key]) and inside(e,b[key]),"value/ghost mirrored")
				check(is_equal_approx(p.position.x,a[key].position.x) and is_equal_approx(e.end.x,b[key].end.x),"fill endpoints fixed")
				check(is_zero_approx(p.size.x) == is_zero_approx(ratio),"empty/KO vs remaining")
		for id in 2:
			var slot_l: Rect2 = hud._type_slot(a.detail, 41.0, id, 2, false)
			var slot_r: Rect2 = hud._type_slot(b.detail, 41.0, id, 2, true)
			check(reflected(slot_l,width).is_equal_approx(slot_r) and inside(slot_l,a.detail), "same type slot mirrored, badge not flipped")
		for entry: Dictionary in species:
			var name := String(entry.name)
			var fit: Dictionary = hud._fit_status_name(name,a.name.size.x)
			var ink: float = hud.font.get_string_size(fit.text,HORIZONTAL_ALIGNMENT_LEFT,-1.0,fit.size).x
			check(ink <= a.name.size.x + 0.01 and (width < 896 or fit.text == name), "unclipped roster: %s" % name)
			if entry == Roster.get_species(65802) and width >= 896:
				check(fit.size == 24 and fit.text == name, "Ash retains native title size")
		var excess: Dictionary = hud._fit_status_name("这是非常非常非常非常长的测试昵称长到无法放进名字栏",a.name.size.x)
		check(hud.font.get_string_size(excess.text,HORIZONTAL_ALIGNMENT_LEFT,-1.0,excess.size).x <= a.name.size.x, "pathological nickname stays inside")
		_verify_gender_icon(hud,a.gender,b.gender,width)
	print("HUD_CARD roster=",species.size(), " + four logical viewport widths, both sides")


# Exact original party icon stencil and color, not recolored font glyphs.
func _verify_gender_icon(hud: Variant, left: Rect2, right: Rect2, width: float) -> void:
	var ui: Variant = UI
	if not ui.has_method("gender_icon_data") or not hud.has_method("_gender_icon_bounds"):
		check(false, "battle must reuse the existing colored party pixel icons")
		return
	var male: Array = ["00111", "00011", "00101", "01100", "10010", "10010", "01100"]
	var female: Array = ["01110", "10001", "10001", "01110", "00100", "11111", "00100"]
	for alias in ["male", "♂", "female", "♀"]:
		var data: Dictionary = ui.gender_icon_data(alias)
		var is_male: bool = Gender.canonical(alias) == Gender.MALE
		check(data.get("pixels",[]) == (male if is_male else female), "original party silhouette: " + alias)
		check(data.get("color",Color.TRANSPARENT) == (Color("#2554df") if is_male else Color("#d61027")), "original party color: " + alias)
	for missing in ["", "genderless", "?", null]:
		check(ui.gender_icon_data(missing).is_empty(), "no invented gender symbol")
	var a: Rect2 = hud._gender_icon_bounds(left)
	var b: Rect2 = hud._gender_icon_bounds(right)
	check(a.size == Vector2(20,28) and b.size == a.size, "same party pixel scale")
	check(inside(a,left) and inside(b,right), "gender icons fit their dedicated slots")
	check(a.get_center().is_equal_approx(left.get_center()) and b.get_center().is_equal_approx(right.get_center()), "gender icon centered at fixed slot")
	check(reflected(a,width).is_equal_approx(b), "gender icon positions mirrored without reversing artwork")
