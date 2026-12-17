class_name MapEvents
extends Node
## Executes normalized map events independently of TileMap rendering.

signal dialogue_requested(source_id: StringName, text: String)
signal item_picked_up(item_id: StringName, item_data: Dictionary)
signal script_triggered(trigger_id: StringName, payload: Dictionary)
signal encounter_zone_entered(zone_id: StringName, encounter_data: Dictionary)
signal warp_requested(event: Dictionary)

var map_data: Dictionary = {}
var actor: Node2D
var manager: Node
var _consumed_events: Dictionary = {}
var _dialogue_cursors: Dictionary = {}
var _active_encounter_zone := ""


func configure(source_map: Dictionary, player_actor: Node2D, map_manager: Node = null) -> void:
	if map_data.get("id") != source_map.get("id"):
		_active_encounter_zone = ""
		_dialogue_cursors.clear()
	map_data = source_map
	actor = player_actor
	manager = map_manager
	if actor != null and actor.has_signal("cell_entered"):
		var callback := Callable(self, "handle_cell_entered")
		if not actor.is_connected("cell_entered", callback):
			actor.connect("cell_entered", callback)


func interact() -> bool:
	if actor == null or not is_instance_valid(actor):
		return false
	var cell: Vector2i = actor.get("cell")
	var facing: Vector2i = actor.get("facing")
	var target := cell + facing
	for event: Variant in map_data.get("npc_events", []):
		if event is Dictionary and _event_cell(event) == target:
			return _interact_event(event, &"npc")
	for event: Variant in _background_events():
		if event is Dictionary and _event_cell(event) == target:
			return _interact_event(event, &"background")
	for event: Variant in map_data.get("object_events", []):
		if event is Dictionary and _event_cell(event) == target:
			return _interact_event(event, &"object")
	return try_warp_at_cell(target)


func try_warp_at_cell(cell: Vector2i) -> bool:
	for event: Variant in map_data.get("warp_events", []):
		if not event is Dictionary or _event_cell(event) != cell:
			continue
		warp_requested.emit(event)
		return true
	return false


func handle_cell_entered(cell: Vector2i, terrain: Dictionary) -> void:
	for event: Variant in map_data.get("coord_events", []):
		if not event is Dictionary or _event_cell(event) != cell:
			continue
		var event_type := String(event.get("type", "trigger"))
		match event_type:
			"pickup", "item":
				_pick_up(event)
			"trigger", "story":
				_trigger(event)
			"warp":
				warp_requested.emit(event)
			"tall_grass", "encounter":
				_emit_encounter(StringName(event.get("zone_id", event.get("id", ""))), event)
	for event: Variant in map_data.get("pickup_events", []):
		if event is Dictionary and _event_cell(event) == cell:
			_pick_up(event)
	for event: Variant in map_data.get("warp_events", []):
		if event is Dictionary and _event_cell(event) == cell:
			warp_requested.emit(event)
	var zone := _find_encounter_zone(cell)
	if zone.is_empty() and String(terrain.get("behavior_name", "")) == "MB_TALL_GRASS":
		zone = {
			"id": "%s_tall_grass" % String(map_data.get("id", "map")),
			"encounters": map_data.get("wild_encounters", []),
			"source": "MB_TALL_GRASS",
		}
	var zone_id := String(zone.get("id", ""))
	if zone_id != _active_encounter_zone:
		_active_encounter_zone = zone_id
		if not zone_id.is_empty():
			_emit_encounter(StringName(zone_id), zone)


func _interact_event(event: Dictionary, category: StringName) -> bool:
	var source_id := StringName(event.get("id", ""))
	var event_type := String(event.get("type", ""))
	if category == &"npc" and event_type == "pickup":
		# A visible pickup shares the authored NPC slot until collected.
		# Its visual actor's lifetime is the pickup's live-map state.
		if not actor.get_parent().has_node(NodePath(String(source_id))):
			return false
		_pick_up(event)
		return true
	var text_value: Variant = event.get("dialogue", event.get("text", ""))
	if category == &"npc" or category == &"background" and String(event.get("background_type", "")) == "sign" or event_type in ["dialogue", "sign"]:
		var text := _next_dialogue_text(source_id, text_value)
		if text.is_empty():
			return false
		dialogue_requested.emit(source_id, text)
		return true
	if event_type in ["pickup", "item"] or category == &"object" and event.has("item_id"):
		_pick_up(event)
		return true
	if event_type in ["trigger", "story"]:
		_trigger(event)
		return true
	if event_type == "warp":
		warp_requested.emit(event)
		return true
	return false


func _next_dialogue_text(source_id: StringName, source: Variant) -> String:
	if source is Array:
		if source.is_empty():
			return ""
		var cursor: int = int(_dialogue_cursors.get(source_id, 0)) % source.size()
		_dialogue_cursors[source_id] = (cursor + 1) % source.size()
		return String(source[cursor])
	return String(source).strip_edges()


func _pick_up(event: Dictionary) -> void:
	var event_id := StringName(event.get("id", ""))
	if _consumed_events.has(event_id):
		return
	_consumed_events[event_id] = true
	var item_id := StringName(event.get("item_id", event.get("item", "")))
	item_picked_up.emit(item_id, event)


func _trigger(event: Dictionary) -> void:
	var event_id := StringName(event.get("id", ""))
	if _consumed_events.has(event_id):
		return
	_consumed_events[event_id] = true
	var payload: Dictionary = event.get("payload", {})
	script_triggered.emit(event_id, payload)


func _emit_encounter(zone_id: StringName, event: Dictionary) -> void:
	if zone_id.is_empty():
		return
	encounter_zone_entered.emit(zone_id, event)


func _find_encounter_zone(cell: Vector2i) -> Dictionary:
	for zone: Variant in map_data.get("encounter_zones", []):
		if not zone is Dictionary:
			continue
		for value: Variant in zone.get("cells", []):
			if value is Dictionary and _event_cell({"cell": value}) == cell:
				return zone
		var area: Dictionary = zone.get("area", {})
		var left := int(area.get("x", -1))
		var top := int(area.get("y", -1))
		var right := left + int(area.get("width", 0))
		var bottom := top + int(area.get("height", 0))
		if left >= 0 and cell.x >= left and cell.y >= top and cell.x < right and cell.y < bottom:
			return zone
	return {}


func _background_events() -> Array:
	var events: Variant = map_data.get("background_events", map_data.get("bg_events", []))
	return events if events is Array else []


func _event_cell(event: Dictionary) -> Vector2i:
	var cell_data: Dictionary = event.get("cell", {})
	return Vector2i(int(cell_data.get("x", -1)), int(cell_data.get("y", -1)))
