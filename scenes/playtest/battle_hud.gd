extends Control
## 战斗内 HUD：双方状态卡、天气、技能按钮、招式横幅、伤害数字与结算面板。
##
## 状态与操作区使用暖灰底，头像保留队伍色，技能和播报保留属性色。

const Roster = preload("res://scripts/playtest/roster.gd")
const HeldItems = preload("res://scripts/playtest/held_items.gd")
const Gender = preload("res://scripts/pokemon_gender.gd")
const TypeArt = preload("res://scripts/playtest/type_art.gd")
const Look := preload("res://scripts/lobby/lobby_skin.gd")
const UI = preload("res://scripts/ui/ui_kit.gd")
const PIXEL_FONT = preload("res://assets/fonts/fusion-pixel/fusion-pixel-12px-proportional-zh_hans.ttf")

signal exit_requested
signal rematch_requested
signal skill_requested(slot: int)
signal launcher_requested
signal party_switch_requested(slot: int)

class SkillButton extends Button:
	func _has_point(point: Vector2) -> bool:
		var center := size * 0.5
		return point.distance_squared_to(center) <= center.x * center.x


# 字号阶梯固定三档，全部是 12 的整数倍，像素字体放大后不发虚。
const Abilities = preload("res://scripts/playtest/ability_registry.gd")
const Tempo = preload("res://scripts/playtest/tempo_abilities.gd")
const SIZE_SMALL := 12
const SIZE_MID := 24
const SIZE_BIG := 36

const INK := Look.INK
const MUTED := Look.MUTED
const FIELD_INK := Look.INK
const FIELD_MUTED := Look.MUTED
const FIELD_GOLD := Look.GOLD_SOFT
const FIELD_LOW := Color("#ff998a")
const GOLD := Color("#ffd76a")
const PANEL_FILL := Color("#252522fa")
const PANEL_EDGE := Look.LINE
const PANEL_SHADE := Color("#131312")
const HP_TRACK := Color("#454740")
const STAMINA_TRACK := Color("#50463b")
const HP_FULL := Color("#35b56a")
const HP_MID := Color("#f0b429")
const HP_LOW := Color("#e5484d")
const HP_GHOST := Color("#f7b4ae")
const STAMINA := Color("#f2a93b")
const OUTLINE := Look.BG

const KEY_LABELS := ["U", "I", "O", "P"]
const WEATHER_LABELS := {
	"sun": ["晴天", Color("#d97706")],
	"rain": ["雨天", Color("#1877e6")],
	"sand": ["沙暴", Color("#a16207")],
	"snow": ["下雪", Color("#0891b2")],
}
const SKILL_RADIUS := 20.0
const SKILL_SPACING := 86.0
const SKILL_CENTER_INSET := 55.0
const TYPE_ICON_SIZE := Vector2(24, 24)
const STATUS_SIZE := Vector2(324, 80)
const GENDER_SLOT_WIDTH := 26.0
const NAME_GAP := 6.0
const CENTER_PAD := 6.0
const STATUS_TOP := 12.0
const STATUS_MARGIN := 20.0
const PORTRAIT_RADIUS := 25.0
const PORTRAIT_CENTER := 34.0
const CONTENT_INSET := 70.0
const CONTENT_OUTER := 20.0
const LABEL_WIDTH := 30.0
# 名称在上，等级与属性徽标并排写在名称正下方，条形再往下。
const NAME_BASELINE := 27.0
const BADGE_TOP := 32.0
const BADGE_HEIGHT := 13.0
const BADGE_GAP := 3.0
const LEVEL_BASELINE := 43.0
const HP_BAR_TOP := 50.0
const HP_BAR_HEIGHT := 11.0
const HP_LABEL_BASELINE := 60.0
const STAMINA_BAR_TOP := 65.0
const STAMINA_BAR_HEIGHT := 7.0
const STAMINA_LABEL_BASELINE := 73.0
const BANNER_HEIGHT := 30.0
# 浮动与反馈类文字统一向右倾斜。像素字体关闭抗锯齿后 FontVariation 的
# variation_transform 不生效，所以改用画布变换做 skew：y 轴 x 分量为负时字顶向右偏。
const SLANT := 0.25
const BANNER_HOLD := 78
const PORTRAIT_SEGMENTS := 28
const CONTROLS_BOTTOM_INSET := 89.0
const ARENA_GAP := 8.0
const DAMAGE_FRAMES := 38
const FEEDBACK_FRAMES := 54

var battle: Node2D
var font: FontFile
var rematch_button: Button
var select_button: Button
var launcher_button: Button
var _player_slots: Array[Button] = []
var _enemy_slots: Array[Button] = []
# Keep textures alive until the renderer consumes the queued polygon draws.
var _portraits: Dictionary[int, Texture2D] = {}
var skill_buttons: Array[Button] = []
var _views := {}
var _styles := {}
var _showing_struggle := false


static func arena_view_rect(view_size: Vector2) -> Rect2:
	var top := STATUS_TOP + STATUS_SIZE.y + ARENA_GAP
	var extent := view_size - Vector2(2.0 * ARENA_GAP, top + CONTROLS_BOTTOM_INSET + ARENA_GAP)
	return Rect2(Vector2(ARENA_GAP, top), extent.max(Vector2.ONE))


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 900
	# 关闭抗锯齿与 hinting，让像素字在 12/24/36 三档上保持硬边。
	font = PIXEL_FONT.duplicate() as FontFile
	font.antialiasing = TextServer.FONT_ANTIALIASING_NONE
	font.hinting = TextServer.HINTING_NONE
	font.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
	rematch_button = _make_button("R  再战", Vector2(116, 34), &"primary")
	select_button = _make_button("Esc  换精灵", Vector2(116, 34), &"secondary")
	rematch_button.pressed.connect(func():
		Sfx.play(self, Sfx.CONFIRM, -11.0)
		rematch_requested.emit())
	select_button.pressed.connect(func():
		Sfx.play(self, Sfx.SELECT)
		exit_requested.emit())
	if battle.player_party.size() > 1:
		if battle.endless_mode:
			rematch_button.text = "下一场"
			select_button.text = "返回大厅"
		else:
			rematch_button.text = "重新对战"
			select_button.text = "更换队伍"
			launcher_button = _make_button("返回主菜单", Vector2(116, 34), &"secondary")
			launcher_button.pressed.connect(func():
				Sfx.play(self, Sfx.EXIT)
				launcher_requested.emit())
		_build_party_slots(battle.player_party, _player_slots, true)
		_build_party_slots(battle.enemy_party, _enemy_slots, false)
	var transparent := StyleBoxEmpty.new()
	for slot in range(KEY_LABELS.size()):
		var button := SkillButton.new()
		button.focus_mode = Control.FOCUS_NONE
		button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		button.action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS
		for state: StringName in [&"normal", &"hover", &"pressed", &"hover_pressed", &"disabled"]:
			button.add_theme_stylebox_override(state, transparent)
		# 按下技能键不出声：出招节奏很快，一局要按几十次，界面提示音在这里只会变成噪音。
		button.pressed.connect(func():
			skill_requested.emit(slot))
		button.mouse_entered.connect(queue_redraw)
		button.mouse_exited.connect(queue_redraw)
		add_child(button)
		skill_buttons.append(button)
	get_viewport().size_changed.connect(_layout_controls)
	_layout_controls()
	refresh()


func _layout_controls() -> void:
	var frame_size := get_viewport_rect().size
	var center := (frame_size * 0.5).floor()
	rematch_button.position = center + Vector2(-126, 26)
	select_button.position = center + Vector2(10, 26)
	if launcher_button != null:
		rematch_button.position = center + Vector2(-186, 26)
		select_button.position = center + Vector2(-58, 26)
		launcher_button.position = center + Vector2(70, 26)
	for slot in _player_slots.size():
		_player_slots[slot].position = Vector2(20 + slot * 45, frame_size.y - 77)
	for slot in _enemy_slots.size():
		_enemy_slots[slot].position = Vector2(frame_size.x - 20 - 45 * (_enemy_slots.size() - slot), frame_size.y - 77)
	var first_skill_x := center.x - SKILL_SPACING * (skill_buttons.size() - 1) * 0.5
	for slot in range(skill_buttons.size()):
		var button := skill_buttons[slot]
		var skill_x := center.x if _showing_struggle else first_skill_x + slot * SKILL_SPACING
		var skill_center := Vector2(skill_x, frame_size.y - SKILL_CENTER_INSET)
		button.size = Vector2.ONE * SKILL_RADIUS * 2.0
		button.position = skill_center - button.size * 0.5
	queue_redraw()


func _make_button(caption: String, extent: Vector2, kind: StringName) -> Button:
	var button := Button.new()
	button.text = caption
	button.focus_mode = Control.FOCUS_NONE
	button.size = extent
	UI.apply_button(button, kind, SIZE_SMALL, Vector2(8, 4), 10)
	add_child(button)
	return button


func refresh() -> void:
	var finished: bool = not battle.result.is_empty()
	if battle.endless_mode:
		rematch_button.text = "下一场" if battle.result == "你赢了" else "重新挑战"
		select_button.text = "返回大厅"
	var show_result: bool = finished and not battle.impact_beat.holds_result_panel()
	rematch_button.visible = show_result
	select_button.visible = show_result
	if launcher_button != null:
		launcher_button.visible = show_result
	var usable_slots: int = battle.player.moves.size() if battle.player != null else 0
	var showing_struggle: bool = battle.player != null and battle._needs_struggle_for(battle.player)
	if showing_struggle != _showing_struggle:
		_showing_struggle = showing_struggle
		_layout_controls()
	var input_blocked: bool = finished or battle._ten_secondary.has_choice(battle) or battle.is_showing_entrance() or battle.is_mega_evolving() or (
		battle.player != null and (battle.player.recharge_left > 0 or battle.player.pending_cast.get("solar_phase") == "charge"))
	var solar_lock: bool = battle.player != null and battle.player.solar_charge.active()
	_refresh_party_slots(_player_slots, battle.player_party, battle.player_party_slot, not battle.can_switch_party())
	_refresh_party_slots(_enemy_slots, battle.enemy_party, battle.enemy_party_slot, true)
	for slot in range(skill_buttons.size()):
		var button := skill_buttons[slot]
		button.visible = slot == 0 if _showing_struggle else slot < usable_slots
		button.disabled = not button.visible or input_blocked or (not _showing_struggle and not battle.player.has_pp(slot))
		if solar_lock:
			button.disabled = button.disabled or not battle.player.solar_charge.allows(slot) or not _solar_ready(battle.player)
		if battle.player != null and battle.player.phantom_hidden:
			button.disabled = button.disabled or battle.player.phantom_slot != slot or battle.player.cooldowns[slot] > 0
		if battle.player != null and battle.player.sky_slot >= 0:
			button.disabled = button.disabled or battle.player.sky_slot != slot or battle.player.cooldowns[slot] > 0
		if not _showing_struggle and battle.player != null and battle.has_method("_slot_item_usable"):
			button.disabled = button.disabled or not bool(battle._slot_item_usable(battle.player, slot))
		if battle.player != null and Tempo.truant_blocks(battle.player, battle.frame_number):
			button.disabled = true
	if battle.player != null and battle.enemy != null:
		_track(_view("player", battle.player), battle.player)
		_track(_view("enemy", battle.enemy), battle.enemy)
	queue_redraw()


func _build_party_slots(party: Array, buttons: Array[Button], player_side: bool) -> void:
	var transparent := StyleBoxEmpty.new()
	for slot in party.size():
		var button := SkillButton.new()
		button.size = Vector2(42, 42)
		button.focus_mode = Control.FOCUS_NONE
		button.mouse_entered.connect(queue_redraw)
		button.mouse_exited.connect(queue_redraw)
		for state: StringName in [&"normal", &"hover", &"pressed", &"hover_pressed", &"disabled"]:
			button.add_theme_stylebox_override(state, transparent)
		add_child(button)
		var health := ProgressBar.new()
		health.name = "HP"
		health.show_percentage = false
		health.max_value = 1.0
		health.step = 0.0
		health.mouse_filter = Control.MOUSE_FILTER_IGNORE
		health.position = Vector2(5, 45)
		health.size = Vector2(32, 4)
		health.add_theme_stylebox_override("background", UI.box(HP_TRACK, HP_TRACK, 0, 0))
		health.add_theme_stylebox_override("fill", UI.box(HP_FULL, HP_FULL, 0, 0))
		button.add_child(health)
		if player_side:
			button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
			button.pressed.connect(func():
				Sfx.play(self, Sfx.SELECT)
				party_switch_requested.emit(slot))
		else:
			button.mouse_filter = Control.MOUSE_FILTER_PASS
		buttons.append(button)


func _refresh_party_slots(buttons: Array[Button], party: Array, active: int, blocked: bool) -> void:
	for slot in buttons.size():
		var button := buttons[slot]
		var fighter: Node2D = party[slot]
		button.visible = not battle.is_showing_entrance()
		button.disabled = blocked or slot == active or fighter.hp <= 0
		var health := button.get_node("HP") as ProgressBar
		health.value = float(fighter.hp) / float(fighter.panel[0])
		var item_name := HeldItems.canonical_name(fighter.held_item)
		var held_label: String = item_name if not item_name.is_empty() else "未携带"
		if not item_name.is_empty() and not Abilities.item_effects_enabled(fighter.ability_id):
			held_label += "（失效）"
		button.tooltip_text = "%s  %s  %d/%d HP\n%s  %s" % [fighter.species.name, Gender.label(fighter.battle_gender),
			fighter.hp, fighter.panel[0], Abilities.label_for(fighter.native_ability) + ("（受压制）" if fighter.gas_suppressed else ""),
			held_label]
		if buttons == _player_slots and battle.has_method("switch_block_text"):
			var block_text: String = battle.switch_block_text(0)
			if not block_text.is_empty():
				button.tooltip_text += "\n" + block_text
		for key in fighter.effects:
			button.tooltip_text += "\n" + _badge_text(fighter,key)


# A stored beam has already paid its stamina cost. Only the original slot may be fired.
func _solar_ready(f) -> bool:
	var slot: int = f.solar_charge.slot
	return slot >= 0 and f.cooldowns[slot] == 0 and f.can_act() and f.has_pp(slot) and (
		f.fail_left == 0 and not f.effects.has("畏缩") and Status.blocked(f, f.moves[slot]) == ""
		and f.can_start_move_at_height(f.moves[slot]) and not battle._ranged_release_locked())


func _badge_text(f,key: String) -> String:
	if key == "蓄翼":
		var slot: int = f.sky_slot
		if f.cooldowns[slot] > 0:
			return "神鸟猛击  蓄力 %.1f 秒" % (f.cooldowns[slot] / 60.0)
		return "神鸟猛击  再按 %s 俯冲" % KEY_LABELS[slot] if f == battle.player else "神鸟猛击  就绪"
	if key == "潜影":
		var slot: int = f.phantom_slot
		if f.cooldowns[slot] > 0:
			return "潜灵奇袭  冷却 %.1f 秒" % (f.cooldowns[slot] / 60.0)
		return "潜灵奇袭  再按 %s 出影" % KEY_LABELS[slot] if f == battle.player else "潜灵奇袭  就绪"
	if key == "聚能":
		if f.pending_cast.get("solar_phase") == "charge": return "日光束  聚能中"
		if f.pending_cast.get("solar_phase") == "fire": return "日光束  释放中"
		var slot: int = f.solar_charge.slot
		if f.cooldowns[slot] > 0: return "日光束已聚能  冷却%d秒" % ceili(f.cooldowns[slot] / 60.0)
		if not _solar_ready(f): return "日光束已聚能"
		return "日光束  再按 %s 释放" % KEY_LABELS[slot] if f == battle.player else "日光束  就绪"
	if key == "回气": return "回气 %d秒" % ceili(f.recharge_left / 60.0)
	var support: Dictionary = battle.support_badges(f)
	if support.has(key):
		return "%s %d秒" % [key, ceili(int(support[key]) / 60.0)] if support[key] > 0 else "羽栖  休息中"
	var left := int(f.effects[key])
	if key == "剧毒": return "剧毒 ×%d" % f.toxic
	if left < 0 or key == "畏缩": return key
	return "%s %d秒" % [key,ceili(left/60.0)]


const Status = preload("res://scripts/playtest/battle_status.gd")

func _conditions(f, bounds: Rect2, mirrored: bool) -> float:
	if f.hp <= 0: return 0
	var labels: Array = f.effects.keys() + battle.support_badges(f).keys()
	if f.major != "":
		labels.erase(f.major)
		labels.push_front(f.major)
	if f.recharge_left > 0:
		labels.push_front("回气")
	if f.solar_charge.active() or f.pending_cast.get("solar_phase") == "charge":
		labels.push_front("聚能")
	if f.phantom_hidden:
		labels.push_front("潜影")
	if f.sky_slot >= 0:
		labels.push_front("蓄翼")
	var offset := 0.0
	var row := 0
	for key: String in labels:
		var title := _badge_text(f,key)
		var width := font.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,SIZE_SMALL).x + 16
		if offset + width > bounds.size.x:
			row += 1
			offset = 0
		var x := bounds.end.x - offset - width if mirrored else bounds.position.x + offset
		var box := Rect2(x,bounds.end.y + 5 + row * 23,width,20)
		var tint := Color("#965214") if key == "回气" else Status.tint(key)
		if key == "聚能": tint = Color("#286338")
		if key == "光墙": tint = Color("#65508b")
		if key == "水流环": tint = Color("#246d80")
		if key == "羽栖": tint = Color("#7b6542")
		if key == "慢启动": tint = Color("#345c8c")
		if key == "懒惰": tint = Color("#8a5a12")
		draw_style_box(_style(tint,Color.WHITE,1,7),box)
		_center(box.get_center()+Vector2(0,4),title,SIZE_SMALL,Color.WHITE)
		offset += width + 4
	return 0 if labels.is_empty() else (row + 1) * 23


func _commentary(center_x: float) -> void:
	for side in 2:
		var feed: Array = battle.status_lines[side]
		if feed.is_empty(): continue
		var text: String = feed.front().text
		var room := _center_width(center_x * 2.0)
		var w := minf(room, font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, SIZE_SMALL).x + 16.0)
		var inner := w - 12.0
		var flags := TextServer.BREAK_MANDATORY | TextServer.BREAK_GRAPHEME_BOUND
		var font_size := SIZE_SMALL
		if font.get_multiline_string_size(text,HORIZONTAL_ALIGNMENT_CENTER,inner,font_size,-1,flags).y > 2.0 * font.get_height(font_size):
			font_size = 10
		var h := minf(font.get_multiline_string_size(text,HORIZONTAL_ALIGNMENT_CENTER,inner,font_size,-1,flags).y, 2.0 * font.get_height(font_size))
		var y := STATUS_TOP + (9.0 if side == 0 else 71.0)
		var box := Rect2(center_x - w * 0.5, y - h * 0.5 - 3.0, w, h + 6.0)
		draw_style_box(_style(PANEL_FILL,battle.fighters[side].accent,1,8),box)
		draw_multiline_string(font, Vector2(box.position.x + 6.0, y - h * 0.5 + font.get_ascent(font_size)), text,
			HORIZONTAL_ALIGNMENT_CENTER, inner, font_size, 2, Color.WHITE, flags)



const BurnArt = preload("res://scenes/playtest/blaze_kick_effect.gd")
const FrostArt = preload("res://scenes/playtest/ice_beam_effect.gd")
const SnowArt = preload("res://scenes/playtest/blizzard_effect.gd")


func _element_status(f, tick: int) -> void:
	var foot: Vector2 = battle.world_view.screen_point(f.position,f.height)
	var scale: float = battle.world_view.screen_scale(f.position) * f.sprite_scale
	if scale <= 0.0: return
	match f.major:
		"灼伤":
			# The damage pulse brightens the same flame cels, without another attack or hit sound.
			var pulse := clampf((float(f.pulses.get("灼伤",0))-580.0)/20.0,0,1)
			for i in 3:
				var age := posmod(tick+i*17,51)
				var t := age / 51.0
				var offset := Vector2((i-1)*14+sin(t*TAU+i)*3,-6-27*t)
				var size := Vector2(20,27)*scale*(1.0+0.35*pulse-0.38*t)
				BurnArt.draw_flame(self,foot+offset*scale,size,0.13*sin(i+t*TAU),
					floori(age/3.0),sin(t*PI)*(0.72+0.24*pulse))
		"冰冻":
			FrostArt.draw_block(self,foot,44*scale,41*scale,0,0.36)
			for side in [-1,1]:
				FrostArt.draw_block(self,foot+Vector2(side*15,0)*scale,14*scale,17*scale,side*0.24,0.77)
			for i in 4:
				var t := posmod(tick+i*14,56)/56.0
				var offset := Vector2((-1 if i%2 else 1)*(18+4*sin(t*TAU)),-47+39*t)
				SnowArt.draw_crystal(self,foot+offset*scale,9*scale,t*PI+i,sin(t*PI))
		"麻痹":
			var active: bool = tick < 12 or f.fail_left > 0
			if not active and tick%82 >= 17: return
			for side in [-1,1]:
				var origin := foot+Vector2(side*14,-34+5*sin(floorf(tick/4.0)+side))*scale
				var points := PackedVector2Array()
				for delta in [Vector2(4,0),Vector2(-4,10),Vector2(3,9),Vector2(-3,18)]:
					points.append(origin+delta*Vector2(side,1)*scale*(1.25 if active else 1.0))
				draw_polyline(points,Color("#e78a19"),maxf(2,4*scale),true)
				draw_polyline(points,Color("#fffbc6") if active else Color("#ffe452"),maxf(1,2*scale),true)


func _condition_art(f) -> void:
	if f.hp <= 0 or f.effects.is_empty() or battle._absent(battle.fighters.find(f)): return
	var p: Vector2 = battle.world_view.screen_point(f.position, f.height + 50.0 * f.sprite_scale)
	var phase: float = battle.frame_number / 15.0
	# The world effect itself signals an active trap; only legacy traps need a HUD arc.
	if f.effects.has("束缚") and not battle._six_magma_binds.has(f) \
			and not battle._field_moves.has_attached_art(f, "束缚") and not battle._pac.sand_bound.has(f):
		var origin: Vector2 = battle.world_view.screen_point(f.bind_position,0)
		draw_arc(origin,28,phase,phase+5.6,24,Color("#f5a950"),2)
	match f.major:
		"睡眠": _center(p+Vector2(10,sin(phase)*3),"Zzz",SIZE_MID,Color("#bfe9ff"),2)
		"冰冻","灼伤","麻痹":
			_element_status(f,f.major_age)
		"中毒","剧毒":
			for i in 3:
				var age := fposmod(phase + i * 0.66,2)
				var q := p+Vector2(sin(phase+i*2)*15,24-age*14)
				draw_circle(q,3,Status.tint(f.major).lightened(0.25))
				draw_circle(q+Vector2(0,1),1,Color.WHITE)
	if f.effects.has("混乱"):
		for i in 3:
			_center(p+Vector2(cos(phase+i*TAU/3)*18,sin(phase+i*TAU/3)*5),"★",SIZE_SMALL,Color("#ffd352"),1)
	if f.effects.has("着迷"): _center(p+Vector2(-18,-6),"♥",SIZE_MID,Color("#ff86a8"),1)
	if f.effects.has("瞌睡"): _center(p+Vector2(12,0),"z",SIZE_SMALL,Color("#ceeaff"),2)
	if f.effects.has("畏缩"): _center(p,"!",SIZE_MID,Color.WHITE,2)
	if f.effects.has("寄生种子") and not battle._field_moves.has_attached_art(f, "寄生种子"):
		draw_arc(p+Vector2(0,23),14,phase,phase+4,18,Color("#82ee85"),2)


func _portrait_for(species: Dictionary) -> Texture2D:
	var id := Roster.playtest_id(species)
	if not _portraits.has(id):
		_portraits[id] = Roster.portrait(species)
	return _portraits[id]


func _draw_party(buttons: Array[Button], party: Array, active: int) -> void:
	for slot in buttons.size():
		var button := buttons[slot]
		var fighter: Node2D = party[slot]
		var center := button.position + button.size * 0.5
		var rim := Look.GOLD if slot == active else Look.LINE
		if not button.disabled and button.is_hovered():
			rim = Look.GOLD_SOFT
		draw_circle(center, 21, rim, true, -1, true)
		draw_circle(center, 18 if slot == active else 19, Color.WHITE, true, -1, true)
		_draw_portrait(_portrait_for(fighter.species), center, 17)
		if party == battle.player_party and battle.switch_left > 0 and fighter.hp > 0:
			var fraction: float = float(battle.switch_left) / battle.SWITCH_COOLDOWN
			draw_arc(center, 19, -PI / 2, -PI / 2 + TAU * fraction, 40, Color("#f5ae39"), 2, true)
		if fighter.hp <= 0:
			draw_circle(center, 21, Color(INK, 0.62), true, -1, true)


func _view(side: String, fighter: Node2D) -> Dictionary:
	var view: Dictionary = _views.get(side, {})
	if view.is_empty() or view.fighter != fighter:
		view = {"fighter": fighter, "hp": float(fighter.hp), "ghost": float(fighter.hp), "hold": 0,
			"name": "", "type": "normal", "banner": 0}
		_views[side] = view
	return view


## 每帧推进血条残影与技能名横幅的动画状态。
func _track(view: Dictionary, fighter: Node2D) -> void:
	var hp := float(fighter.hp)
	if hp < float(view.hp):
		view.hold = 22
	view.hp = hp
	var ghost := float(view.ghost)
	if ghost < hp:
		view.ghost = hp
		view.hold = 0
	elif ghost > hp:
		if int(view.hold) > 0:
			view.hold = int(view.hold) - 1
		else:
			view.ghost = move_toward(ghost, hp, maxf(1.0, (ghost - hp) * 0.14))
	if fighter.action_slot >= 0:
		var move: Dictionary = fighter.move_at(fighter.action_slot)
		view.name = move.name
		view.type = move.type
		if move.name in ["自然之力","大地波动"]:
			view.type = battle.terrain.adapt(fighter,null,move).type
		view.banner = BANNER_HOLD
	elif int(view.banner) > 0:
		view.banner = int(view.banner) - 1


func _unhandled_key_input(event: InputEvent) -> void:
	if not battle.result.is_empty() and event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_R:
		get_viewport().set_input_as_handled()
		rematch_requested.emit()


func _draw() -> void:
	if battle == null or battle.is_showing_entrance():
		return
	var frame_size := get_viewport_rect().size
	var center := (frame_size * 0.5).floor()
	var player_bounds := _status_bounds(frame_size.x, false)
	var enemy_bounds := _status_bounds(frame_size.x, true)
	_status(battle.player, player_bounds, false, _view("player", battle.player))
	_status(battle.enemy, enemy_bounds, true, _view("enemy", battle.enemy))
	_draw_weather(center.x)
	_commentary(center.x)
	_condition_art(battle.player)
	_condition_art(battle.enemy)
	player_bounds.position.y += _conditions(battle.player,player_bounds,false)
	enemy_bounds.position.y += _conditions(battle.enemy,enemy_bounds,true)
	# 在固定的操作区域衬底，保持技能与队伍原有命中区域。
	var bar_y := frame_size.y - 98.0
	draw_rect(Rect2(0, bar_y, frame_size.x, 98), Color("#1c1c1bf5"))
	draw_line(Vector2(0, bar_y), Vector2(frame_size.x, bar_y), Look.LINE)
	_draw_party(_player_slots, battle.player_party, battle.player_party_slot)
	_draw_party(_enemy_slots, battle.enemy_party, battle.enemy_party_slot)
	_draw_switch_trap_hint(frame_size)
	_draw_scout_notice(center, frame_size)
	_banner(battle.player, player_bounds, false, _view("player", battle.player))
	_banner(battle.enemy, enemy_bounds, true, _view("enemy", battle.enemy))
	if _showing_struggle:
		_draw_skill(0, true)
	else:
		for slot in range(battle.player.moves.size()):
			_draw_skill(slot)
	_draw_tempo_hint(center, frame_size)
	_draw_damage()
	_draw_feedback()
	if not battle.result.is_empty() and not battle.impact_beat.holds_result_panel():
		var half_width := 204 if launcher_button != null else 161
		draw_style_box(_result_style(), Rect2(center + Vector2(-half_width, -72), Vector2(half_width * 2, 150)))
		_center(center + Vector2(0, -22), battle.result, SIZE_BIG, Look.GOLD_SOFT)
		_center(center + Vector2(0, 8), _result_detail_text(), SIZE_SMALL, MUTED)


func _result_style() -> StyleBoxFlat:
	if not _styles.has("result"):
		_styles["result"] = UI.card(8, Look.PANEL, Look.LINE, 6)
	return _styles["result"]


func _result_detail_text() -> String:
	if battle == null:
		return ""
	if battle.endless_mode:
		if battle.result == "你赢了":
			return "击败 %s  连胜 %d 场" % [battle.endless_trainer_name, battle.endless_streak + 1]
		return "止步第 %d 位  连胜 %d 场" % [battle.endless_round, battle.endless_streak]
	return "%s  VS  %s" % [battle.player.species.name, battle.enemy.species.name]


func _draw_switch_trap_hint(frame_size: Vector2) -> void:
	if not battle.has_method("switch_block_text"):
		return
	var text: String = battle.switch_block_text(0)
	if text.is_empty():
		return
	var width: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, SIZE_SMALL).x + 20.0
	var box := Rect2(Vector2(16.0, frame_size.y - 127.0), Vector2(width, 20.0))
	draw_style_box(_style(UI.ACCENT_SOFT, UI.ACCENT, 1, 8), box)
	_center(Vector2(box.get_center().x, box.position.y + 14.5), text, SIZE_SMALL, Color("#9f2f24"), 0)


func _draw_scout_notice(center: Vector2, frame_size: Vector2) -> void:
	if not battle.has_method("current_scout_notice"):
		return
	var notice: Dictionary = battle.current_scout_notice()
	if notice.is_empty():
		return
	var text := String(notice.get("text", ""))
	if text.is_empty():
		return
	var width: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, SIZE_SMALL).x + 28.0
	var box := Rect2(Vector2(center.x - width * 0.5, frame_size.y - 150.0), Vector2(width, 24.0))
	var side := int(notice.get("side", 0))
	var accent: Color = Look.GOLD
	if side >= 0 and side < battle.fighters.size():
		accent = battle.fighters[side].accent
	draw_style_box(_style(PANEL_FILL, accent, 1, 8), box)
	_center(Vector2(box.get_center().x, box.position.y + 16.5), text, SIZE_SMALL, Color.WHITE, 0)


func _draw_weather(center_x: float) -> void:
	var timers := _environment_timers()
	if timers.is_empty():
		return
	for index in timers.size():
		var timer: Dictionary = timers[index]
		_draw_environment_timer(_timer_bounds(center_x * 2.0, timers.size(), index),
			String(timer.get("label", "")), timer.get("tint", Color.WHITE),
			int(timer.get("frames_left", 0)))


func _environment_timers() -> Array[Dictionary]:
	var timers: Array[Dictionary] = []
	if battle == null:
		return timers
	var kind: String = battle.weather.kind
	var frames_left: int = battle.weather.expires - battle.frame_number
	var field: String = battle.terrain.kind
	var has_weather := WEATHER_LABELS.has(kind) and frames_left > 0
	if has_weather:
		var entry: Array = WEATHER_LABELS[kind]
		timers.append({"kind": "weather", "label": entry[0], "tint": entry[1], "frames_left": frames_left})
	if field != "":
		var tint: Color = battle.TerrainArt.COLORS[field]
		timers.append({"kind": "terrain", "label": battle.Terrain.LABELS[field],
			"tint": tint.darkened(0.41), "frames_left": battle.terrain.expires - battle.frame_number})
	return timers


func _draw_environment_timer(box: Rect2, label: String, tint: Color, frames_left: int) -> void:
	var center := box.get_center()
	draw_style_box(_style(UI.CARD, UI.LINE, 1, 8), box)
	var seconds := ceili(frames_left / 60.0)
	_center(center + Vector2(0.0, 4.0), "%s  %d秒" % [label, seconds], SIZE_SMALL, tint, 0)


func _draw_skill(slot: int, struggle := false) -> void:
	var player = battle.player
	var move: Dictionary = Roster.get_move("struggle") if struggle else player.equipped_move(slot)
	var cooldown: int = player.struggle_cooldown if struggle else player.cooldowns[slot]
	var button := skill_buttons[slot]
	var center := button.get_rect().get_center()
	var stored: bool = player.solar_charge.slot == slot or (player.phantom_hidden and player.phantom_slot == slot) or player.sky_slot == slot
	var gold: bool = move.get("gold_shuriken", false) or stored
	var out_of_pp: bool = not struggle and player.pp_left[slot] == 0
	var choice_block: bool = not struggle and battle.has_method("_choice_lock_active") \
		and bool(battle._choice_lock_active(player)) and String(player.choice_lock_move) != String(move.name)
	var vest_block: bool = not struggle and battle.has_method("_assault_vest_active") \
		and bool(battle._assault_vest_active(player)) and String(move.category) == "status"
	var item_blocked := choice_block or vest_block
	var lock := Status.blocked(player,move)
	var dim: bool = (item_blocked or lock != "" or cooldown > 0 or (not stored and player.stamina <= float(move.stamina))
		or player.break_left > 0 or button.disabled)
	var hovered := button.is_hovered() and not dim
	var shade := 0.55 if dim else (1.0 if hovered else 0.88)
	var type_color := TypeArt.color(move.type)
	var modulate_icon := Color(shade, shade, shade)
	var rim := GOLD if gold and not item_blocked else Color.WHITE
	draw_circle(center + Vector2(0, 2), SKILL_RADIUS + 1.0, Color(PANEL_SHADE, 0.9), true, -1.0, true)
	draw_circle(center, SKILL_RADIUS, Color("#454951") if item_blocked else type_color * modulate_icon, true, -1.0, true)
	draw_circle(center, SKILL_RADIUS - 1.0, Color(rim, 0.55 if dim else 0.96), false, 2.0, true)
	_center(center + Vector2(0, -SKILL_RADIUS - 6), "U / I / O / P" if struggle else KEY_LABELS[slot],
		SIZE_SMALL, FIELD_INK)
	_center(center + Vector2(0, SKILL_RADIUS + 14), move.name, SIZE_SMALL,
		FIELD_MUTED if dim else (FIELD_GOLD if gold else FIELD_INK))
	if struggle:
		if player.needs_struggle():
			_center(center + Vector2(0, SKILL_RADIUS + 28), "PP 已耗尽", SIZE_SMALL, FIELD_MUTED)
	else:
		var pp_color := FIELD_LOW if out_of_pp else FIELD_MUTED
		_center(center + Vector2(0, SKILL_RADIUS + 28),
			"PP %d/%d" % [player.pp_left[slot], player.pp_max[slot]], SIZE_SMALL, pp_color)

	if item_blocked:
		draw_texture_rect(TypeArt.icon(move.type), Rect2(center - TYPE_ICON_SIZE * 0.5, TYPE_ICON_SIZE),
			false, Color("#a9abb0"))
	elif lock != "":
		var left := int(player.effects[lock])
		_center(center+Vector2(0,3),lock,SIZE_SMALL,Color.WHITE,2)
		if left > 0: _center(center+Vector2(0,16),"%d秒" % ceili(left/60.0),SIZE_SMALL,GOLD,2)
	elif cooldown > 0 and not out_of_pp:
		var baseline := (font.get_ascent(SIZE_SMALL) - font.get_descent(SIZE_SMALL)) * 0.5
		_center(center + Vector2(0, baseline), "%.1f" % (cooldown / 60.0), SIZE_SMALL, GOLD, 3, true)
		if not struggle:
			var duration := maxf(1.0, float(player.cooldown_totals[slot]))
			var start := -TAU * 0.25
			draw_arc(center, SKILL_RADIUS - 1.0, start, start + TAU * clampf(cooldown / duration, 0.0, 1.0),
				48, GOLD, 2.4, true)
	elif not player.solar_charge.allows(slot) or (player.phantom_hidden and player.phantom_slot != slot) or (
			player.sky_slot >= 0 and player.sky_slot != slot):
		draw_arc(center + Vector2(0, -2), 5, PI, TAU, 16, Color.WHITE, 2, true)
		draw_rect(Rect2(center + Vector2(-7, -2), Vector2(14, 10)), Color.WHITE)
		draw_circle(center + Vector2(0, 3), 2, INK)
	elif move.get("counter_receipt",false) and not dim:
		var stored_counter:int=int(battle._kinetic.receipts.get(player,{}).get("amount",0))*2
		_center(center+Vector2(0,4),str(stored_counter),SIZE_SMALL,Color.WHITE,2)
	elif stored and not dim:
		draw_arc(center, SKILL_RADIUS + 2, 0, TAU, 36, GOLD, 2, true)
		_center(center + Vector2(0, 4), "释放", SIZE_SMALL, Color.WHITE, 2)
	else:
		draw_texture_rect(TypeArt.icon(move.type), Rect2(center - TYPE_ICON_SIZE * 0.5, TYPE_ICON_SIZE),
			false, modulate_icon)


# Author left-hand slots once. Reflect their positions, not text or textures.
static func _status_bounds(view_width: float, mirrored: bool) -> Rect2:
	var room := minf(208.0, floorf(view_width * 0.25))
	var width := minf(STATUS_SIZE.x, floorf((view_width - 2.0 * STATUS_MARGIN - room) * 0.5))
	return Rect2(view_width - STATUS_MARGIN - width if mirrored else STATUS_MARGIN, STATUS_TOP, width, STATUS_SIZE.y)


static func _center_width(view_width: float) -> float:
	return view_width - 2.0 * (_status_bounds(view_width, false).end.x + CENTER_PAD)


static func _timer_bounds(view_width: float, count: int, index: int) -> Rect2:
	var room := _center_width(view_width)
	var mid := Vector2(view_width * 0.5, STATUS_TOP + STATUS_SIZE.y * 0.5)
	if count == 2 and room < 180:
		return Rect2(mid + Vector2(-room * 0.5, -18.0 + index * 19.0), Vector2(room, 17.0))
	var width := minf(134.0, (room - (count - 1) * 6.0) / count)
	var total := count * width + (count - 1) * 6.0
	return Rect2(mid.x - total * 0.5 + index * (width + 6.0), mid.y - 16.0, width, 32.0)


static func _slot(panel: Rect2, local: Rect2, mirrored: bool) -> Rect2:
	if mirrored:
		local.position.x = panel.size.x - local.end.x
	return Rect2(panel.position + local.position, local.size)


static func _status_slots(panel: Rect2, mirrored: bool) -> Dictionary:
	var radius := PORTRAIT_RADIUS + 3.0
	var content := panel.size.x - CONTENT_INSET - CONTENT_OUTER
	return {
		"portrait": _slot(panel, Rect2(PORTRAIT_CENTER-radius,panel.size.y*0.5-radius,2.0*radius,2.0*radius),mirrored),
		"name": _slot(panel,Rect2(CONTENT_INSET,1,content-GENDER_SLOT_WIDTH-NAME_GAP,30),mirrored),
		"gender": _slot(panel,Rect2(panel.size.x-CONTENT_OUTER-GENDER_SLOT_WIDTH,1,GENDER_SLOT_WIDTH,30),mirrored),
		"detail": _slot(panel,Rect2(CONTENT_INSET,BADGE_TOP,content,BADGE_HEIGHT),mirrored),
		"hp_label": _slot(panel,Rect2(CONTENT_INSET,HP_BAR_TOP,LABEL_WIDTH,HP_BAR_HEIGHT),mirrored),
		"stamina_label": _slot(panel,Rect2(CONTENT_INSET,STAMINA_BAR_TOP,LABEL_WIDTH,STAMINA_BAR_HEIGHT),mirrored),
		"hp": _slot(panel,Rect2(CONTENT_INSET+LABEL_WIDTH,HP_BAR_TOP,content-LABEL_WIDTH,HP_BAR_HEIGHT),mirrored),
		"stamina": _slot(panel,Rect2(CONTENT_INSET+LABEL_WIDTH,STAMINA_BAR_TOP,content-LABEL_WIDTH,STAMINA_BAR_HEIGHT),mirrored)
	}


func _fit_status_name(text: String, width: float) -> Dictionary:
	if font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,SIZE_MID).x <= width:
		return {"text":text, "size":SIZE_MID}
	if font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,SIZE_SMALL).x <= width:
		return {"text":text, "size":SIZE_SMALL}
	# Only unbounded custom strings need shortening; keep whole graphemes intact.
	var shaped := TextLine.new()
	shaped.add_string(text,font,SIZE_SMALL)
	shaped.width = maxf(0.0,width)
	shaped.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	var ts := TextServerManager.get_primary_interface()
	shaped.get_size()
	var trim := ts.shaped_text_get_trim_pos(shaped.get_rid())
	var shortened := text.left(maxi(0,trim)) + "…"
	while shortened.length() > 1 and font.get_string_size(shortened,HORIZONTAL_ALIGNMENT_LEFT,-1,SIZE_SMALL).x > width:
		shortened = shortened.left(shortened.length()-2) + "…"
	return {"text":shortened,"size":SIZE_SMALL}


static func _type_slot(detail: Rect2, level_width: float, index: int, count: int, mirrored: bool) -> Rect2:
	var full := TypeArt.badge_size(BADGE_HEIGHT)
	var w := minf(full.x, maxf(0,detail.size.x - level_width - count*BADGE_GAP) / maxi(1,count))
	var h := full.y * w / full.x
	return _slot(detail,Rect2(level_width+BADGE_GAP+index*(w+BADGE_GAP),(detail.size.y-h)*0.5,w,h),mirrored)


static func _at_outer(rect: Rect2, mirrored: bool, baseline: float) -> Vector2:
	return Vector2(rect.end.x if mirrored else rect.position.x, baseline)


static func _gender_icon_bounds(slot: Rect2) -> Rect2:
	return Rect2(slot.get_center() - UI.GENDER_ICON_SIZE * 0.5, UI.GENDER_ICON_SIZE)


func _status(fighter: Node2D, bounds: Rect2, mirrored: bool, view: Dictionary) -> void:
	var slots := _status_slots(bounds,mirrored)
	var y := bounds.position.y
	draw_style_box(_status_style(), bounds)
	var portrait_center: Vector2 = slots.portrait.get_center()
	draw_circle(portrait_center, PORTRAIT_RADIUS + 3.0, fighter.accent)
	draw_circle(portrait_center, PORTRAIT_RADIUS + 1.0, Color("#ffffff"))
	_draw_portrait(_portrait_for(fighter.species), portrait_center, PORTRAIT_RADIUS)

	var name_field: Rect2 = slots.name
	var name := _fit_status_name(String(fighter.species.name),name_field.size.x)
	var baseline := y + NAME_BASELINE - (SIZE_MID-int(name.size))*0.5
	_status_text(_at_outer(name_field,mirrored,baseline),name.text,name.size,INK,mirrored)
	UI.draw_gender_icon(self, _gender_icon_bounds(slots.gender).position, fighter.battle_gender)

	var level_text := "Lv.%d" % fighter.battle_level
	var level_width := font.get_string_size(level_text,HORIZONTAL_ALIGNMENT_LEFT,-1,SIZE_SMALL).x
	_status_text(_at_outer(slots.detail,mirrored,y+LEVEL_BASELINE),level_text,SIZE_SMALL,MUTED,mirrored)
	var types: Array = fighter.battle_types
	for i in types.size():
		draw_texture_rect(TypeArt.badge(types[i]),_type_slot(slots.detail,level_width,i,types.size(),mirrored),false)

	var hp_ratio := clampf(float(fighter.hp) / float(fighter.panel[0]), 0.0, 1.0)
	var hp_color := HP_LOW if hp_ratio <= 0.2 else (HP_MID if hp_ratio <= 0.5 else HP_FULL)
	_gauge(slots.hp,hp_ratio,clampf(float(view.ghost)/float(fighter.panel[0]),0.0,1.0),hp_color,HP_TRACK,mirrored)
	_status_text(_at_outer(slots.hp_label,mirrored,y+HP_LABEL_BASELINE),"HP",SIZE_SMALL,FIELD_LOW if hp_ratio <= 0.2 else Look.MUTED,mirrored)
	var broken: bool = fighter.break_left > 0
	var stamina_ratio := clampf(fighter.stamina / fighter.max_stamina, 0.0, 1.0)
	_gauge(slots.stamina,stamina_ratio,stamina_ratio,HP_LOW if broken else STAMINA,STAMINA_TRACK,mirrored)
	_status_text(_at_outer(slots.stamina_label,mirrored,y+STAMINA_LABEL_BASELINE),"体力",SIZE_SMALL,FIELD_LOW if broken else Look.MUTED,mirrored)


func _status_style() -> StyleBoxFlat:
	if not _styles.has("status"):
		_styles["status"] = UI.card(8, PANEL_FILL, PANEL_EDGE, 4)
	return _styles["status"]


## 技能名横幅挂在血条下方，随出招滑入、收招淡出。
func _banner(_fighter: Node2D, bounds: Rect2, mirrored: bool, view: Dictionary) -> void:
	var left := int(view.banner)
	var name: String = view.name
	if left <= 0 or name.is_empty():
		return
	var age := BANNER_HOLD - left
	var fade_in := clampf(float(age) / 6.0, 0.0, 1.0)
	var fade_out := clampf(float(left) / 14.0, 0.0, 1.0)
	var alpha := minf(fade_in, fade_out)
	var text_width := font.get_string_size(name, HORIZONTAL_ALIGNMENT_LEFT, -1.0, SIZE_MID).x
	var box := Vector2(text_width + 24.0, BANNER_HEIGHT)
	var slide := (1.0 - fade_in) * 12.0 * (1.0 if mirrored else -1.0)
	var x := bounds.position.x + bounds.size.x - CONTENT_OUTER - box.x if mirrored else bounds.position.x + CONTENT_OUTER
	var rect := Rect2(Vector2(x + slide, bounds.position.y + bounds.size.y + 6.0), box)
	draw_style_box(_fade_style(TypeArt.color(view.type), Color.TRANSPARENT, 0, 10, alpha), rect)
	var baseline := rect.position.y + box.y * 0.5 + (font.get_ascent(SIZE_MID) - font.get_descent(SIZE_MID)) * 0.5
	_center(Vector2(rect.get_center().x, baseline), name, SIZE_MID, Color(Color.WHITE, alpha), 0, true)


# Separate the real recoil from its paired impact after projection, including
# nearly vertical attacks where a world-space push would put both on one row.
func _damage_point(event: Dictionary) -> Vector2:
	var pos: Vector2 = battle.world_view.screen_point(event.position, event.lift)
	if not event.has("smash_victim"):
		return pos
	var hit: Dictionary = event.smash_victim
	var victim: Vector2 = battle.world_view.screen_point(hit.position, hit.lift)
	var margin := font.get_string_size(event.amount, HORIZONTAL_ALIGNMENT_LEFT, -1.0, SIZE_MID).x * .5 + 12.0
	var gap := margin + font.get_string_size(hit.amount, HORIZONTAL_ALIGNMENT_LEFT, -1.0, SIZE_MID).x * .5 + 18.0
	var width := get_viewport_rect().size.x
	var side := -1.0 if pos.x < victim.x else 1.0
	if victim.x + side * gap < margin or victim.x + side * gap > width - margin:
		side = -side
	pos.x = clampf(victim.x + side * gap, margin, width - margin)
	pos.y = maxf(36.0, minf(pos.y - 26.0, victim.y - 48.0))
	return pos


## 伤害数字只画数字本身，不带底板与描边外壳。
func _draw_tempo_hint(center: Vector2, frame_size: Vector2) -> void:
	var player = battle.player
	if player == null:
		return
	var parts: Array[String] = []
	var truant_left := Tempo.truant_remaining(player, battle.frame_number)
	if truant_left > 0:
		parts.append("懒惰  休息 %.1f秒" % (float(truant_left) / 60.0))
	var slow_left := Tempo.slow_start_remaining(player, battle.frame_number)
	if slow_left > 0:
		parts.append("慢启动 %.1f秒" % (float(slow_left) / 60.0))
	if parts.is_empty():
		return
	var text := "  ".join(parts)
	var text_size := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, SIZE_SMALL)
	var box := Rect2(Vector2(center.x - (text_size.x + 24.0) * 0.5,
		frame_size.y - SKILL_CENTER_INSET - 59.0), Vector2(text_size.x + 24.0, 20.0))
	draw_style_box(_style(UI.CARD_SOFT, UI.LINE, 1, 8), box)
	_center(Vector2(box.get_center().x, box.position.y + 14.0), text, SIZE_SMALL, Color("#8a4b0f"), 0)


func _draw_damage() -> void:
	for event: Dictionary in battle.damage_numbers:
		var age := DAMAGE_FRAMES - int(event.left)
		var rise := minf(float(age) * 1.4, 16.0)
		var pos := _damage_point(event) - Vector2(0.0, rise)
		var alpha := clampf(float(event.left) / 10.0, 0.0, 1.0)
		var baseline := pos.y + (font.get_ascent(SIZE_MID) - font.get_descent(SIZE_MID)) * 0.5
		_center(Vector2(pos.x, baseline), event.amount, SIZE_MID, Color(event.color, alpha), 3, true)


func _draw_feedback() -> void:
	for item: Dictionary in battle.feedback_texts:
		# Entry-scout notices use the dedicated sequential banner below.
		if bool(item.get("scout", false)):
			continue
		var total := float(item.get("max", FEEDBACK_FRAMES))
		var age := total - int(item.left)
		var rise := minf(float(age) * 0.7, 12.0)
		var alpha := clampf(float(item.left) / 14.0, 0.0, 1.0)
		# 反馈文字固定在伤害数字上方的屏幕空间，避免被伤害数字压住。
		var pos: Vector2 = battle.world_view.screen_point(item.position, item.lift)
		pos.y -= 30.0 + 16.0 * float(item.get("stack", 0)) + rise
		_center(pos, item.text, SIZE_SMALL, Color(item.color, alpha), 3, true)


func _draw_portrait(texture: Texture2D, center: Vector2, radius: float) -> void:
	if texture == null:
		return
	var size := texture.get_size()
	if size.x <= 0.0 or size.y <= 0.0:
		return
	# 头像比例不统一，按中心方形裁切后再贴进圆形。
	var span := minf(size.x, size.y)
	var uv_min := (size - Vector2(span, span)) * 0.5 / size
	var uv_span := Vector2(span, span) / size
	var points := PackedVector2Array()
	var colors := PackedColorArray()
	var uvs := PackedVector2Array()
	for step in range(PORTRAIT_SEGMENTS):
		var angle := TAU * float(step) / float(PORTRAIT_SEGMENTS)
		var direction := Vector2(cos(angle), sin(angle))
		points.append(center + direction * radius)
		colors.append(Color.WHITE)
		uvs.append(uv_min + (direction * 0.5 + Vector2(0.5, 0.5)) * uv_span)
	draw_polygon(points, colors, uvs, texture)


static func _fill_rect(rect: Rect2, ratio: float, mirrored: bool) -> Rect2:
	var width := 0.0 if ratio <= 0.0 else clampf(rect.size.x*ratio,minf(4.0,rect.size.x),rect.size.x)
	return _slot(rect,Rect2(0,0,width,rect.size.y),mirrored)


func _gauge(rect: Rect2, ratio: float, ghost: float, fill: Color, track: Color, mirrored: bool) -> void:
	draw_style_box(_style(track, track, 0, 5), rect)
	if ghost > ratio:
		_bar(_fill_rect(rect, ghost, mirrored), HP_GHOST)
	if ratio > 0.0:
		_bar(_fill_rect(rect, ratio, mirrored), fill)


func _bar(rect: Rect2, color: Color) -> void:
	draw_style_box(_style(color, color, 0, 4), rect)


func _style(fill: Color, border: Color, border_width: int, radius: int) -> StyleBoxFlat:
	var key := "%s|%s|%d|%d" % [fill.to_html(), border.to_html(), border_width, radius]
	if not _styles.has(key):
		_styles[key] = _make_style(fill, border, border_width, radius)
	return _styles[key]


## 淡入淡出的元素每帧透明度都不同，不进缓存，直接新建一个短命样式。
func _fade_style(fill: Color, border: Color, border_width: int, radius: int, alpha: float) -> StyleBoxFlat:
	return _make_style(Color(fill, fill.a * alpha), Color(border, border.a * alpha), border_width, radius)


func _make_style(fill: Color, border: Color, border_width: int, radius: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(border_width)
	style.set_corner_radius_all(radius)
	style.anti_aliasing = true
	return style


func _status_text(point: Vector2, caption: String, size: int, color: Color, align_right := false) -> void:
	if align_right:
		point.x -= font.get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1.0, size).x
	draw_string(font, point, caption, HORIZONTAL_ALIGNMENT_LEFT, -1.0, size, color)


func _center(point: Vector2, text: String, size: int, color: Color, outline := 0, slanted := false) -> void:
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, size).x
	var at := point - Vector2(width * 0.5, 0.0)
	if slanted:
		draw_set_transform_matrix(Transform2D(Vector2(1.0, 0.0), Vector2(-SLANT, 1.0), at))
		at = Vector2.ZERO
	if outline > 0:
		draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, size, outline, Color(OUTLINE, color.a))
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, size, color)
	if slanted:
		draw_set_transform_matrix(Transform2D.IDENTITY)
