extends Node2D
## Visual snapshots only. Rules and duration always belong to BattleTerrain / BattleWeather.
const WeatherArt = preload("res://scenes/playtest/battle_weather_effect.gd")
const FloorArt = preload("res://scenes/playtest/terrain_art.gd")
const Layout = preload("res://scenes/playtest/arena_art.gd")
const Spread = preload("res://scenes/playtest/terrain_spread.gdshader")
const WEATHER_IN := 108
const FIELD_IN := 84
const FADE_OUT := 48
var floor_layer := false
var current: Dictionary = {}
var outgoing: Dictionary = {}
var clock := 0

# On a simultaneous send-out keep the first successful start for the visual
# lead-in only. Both rules and the HUD already use the slower side's result.
const LEAD_FRAMES := 54
var first: Dictionary = {}
var last: Dictionary = {}


func record_start(state) -> void:
	first = last if last.get("start_frame",-1) == state.start_frame else {}
	last = {"kind":state.kind,"start_frame":state.start_frame,"expires":state.expires}
	if floor_layer: last.origin = state.origin


func _make_layer(state) -> Dictionary:
	var node := Node2D.new()
	add_child(node)
	var data := {"kind":state.kind, "start_frame":state.start_frame, "expires":state.expires,
		"node":node, "opacity":0.0, "density":0.0, "radius":0.0}
	if floor_layer:
		var mat := ShaderMaterial.new()
		mat.shader = Spread
		node.material = mat
		var origin := Vector2(state.origin).clamp(Layout.FLOOR.position,Layout.FLOOR.end)
		var far := Layout.FLOOR.size * 0.5 + (origin - Layout.FLOOR.get_center()).abs()
		data["source"] = origin - Layout.SIZE * 0.5
		data["reach"] = far.length() + 110.0
		mat.set_shader_parameter("source",data.source)
		mat.set_shader_parameter("crest",FloorArt.COLORS[state.kind].lightened(0.68))
	node.draw.connect(_paint.bind(node))
	return data


func _paint(node: Node2D) -> void:
	var data := current if current.get("node") == node else outgoing
	if data.get("node") != node: return
	if floor_layer:
		FloorArt.draw(node,Layout.FLOOR,data,clock)
	else:
		WeatherArt.draw(node,get_viewport_rect().size,data.kind,clock,data.density)


func _discard(data: Dictionary) -> void:
	if data.is_empty(): return
	data.node.hide()
	data.node.queue_free()
	data.clear()


func sync(state, frame: int) -> void:
	clock = frame
	var overlap: bool = not first.is_empty() and state.kind == last.kind and state.start_frame == last.start_frame
	var delay := 0
	if overlap:
		if frame < state.start_frame + LEAD_FRAMES:
			state = first
		else:
			delay = LEAD_FRAMES
	else:
		first = {}
	if current.get("kind","") != state.kind or (not current.is_empty() and current.start_frame != state.start_frame):
		_discard(outgoing)
		if not current.is_empty():
			outgoing = current
			outgoing.exit_frame = state.start_frame + delay if delay > 0 else frame
			outgoing.overlap = delay > 0
			outgoing.exit_alpha = outgoing.opacity
		current = {} if state.kind == "" else _make_layer(state)
	if not current.is_empty():
		var age := maxi(0,frame-int(current.start_frame)-delay)
		var ending := smoothstep(0.0,FADE_OUT,float(state.expires-frame))
		if floor_layer:
			var u := clampf(float(age)/FIELD_IN,0.0,1.0)
			current.radius = current.reach * (1.0-pow(1.0-u,1.65))
			current.node.material.set_shader_parameter("radius",current.radius)
			current.opacity = smoothstep(0.0,12.0,float(age))*ending
		else:
			current.density = smoothstep(9.0,WEATHER_IN,float(age))*ending
			current.opacity = smoothstep(0.0,WEATHER_IN*0.82,float(age))*ending
		current.node.modulate.a = current.opacity
		current.node.queue_redraw()
	if outgoing.is_empty(): return
	var elapsed := frame-int(outgoing.exit_frame)
	var sweep := floor_layer and not current.is_empty()
	var duration := FIELD_IN if sweep else (WEATHER_IN if outgoing.overlap else FADE_OUT)
	if elapsed >= duration or outgoing.exit_alpha <= 0.001:
		_discard(outgoing)
		return
	# Keep the first animation moving while the second expands over it.
	if outgoing.overlap:
		var age := float(frame - int(outgoing.start_frame))
		if floor_layer:
			var u := clampf(age/FIELD_IN,0.0,1.0)
			outgoing.radius = outgoing.reach * (1.0-pow(1.0-u,1.65))
			outgoing.node.material.set_shader_parameter("radius",outgoing.radius)
		else:
			outgoing.density = smoothstep(9.0,WEATHER_IN,age)
			outgoing.exit_alpha = smoothstep(0.0,WEATHER_IN*0.82,age)
	if sweep:
		outgoing.node.material.set_shader_parameter("takeover_source",current.source)
		outgoing.node.material.set_shader_parameter("retreat_radius",current.radius)
	else:
		outgoing.node.modulate.a = outgoing.exit_alpha * (1.0-smoothstep(0.0,duration,float(elapsed)))
	outgoing.node.queue_redraw()
