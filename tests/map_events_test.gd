extends SceneTree
## Validates data-driven map interactions and one-shot/area entry events.

const MapEvents := preload("res://scripts/maps/map_events.gd")
const GridActor := preload("res://scenes/story/grid_actor.gd")


func _initialize() -> void:
	var failures: Array[String] = []
	var map_data := _fixture_map()
	var actor := GridActor.new()
	if not actor.configure(map_data, Vector2i(1, 1), Vector2i.RIGHT):
		failures.append("fixture player should accept a legal starting cell")
	var events := MapEvents.new()
	events.configure(map_data, actor)
	var dialogues: Array[String] = []
	var pickups: Array[StringName] = []
	var triggers: Array[StringName] = []
	var encounters: Array[StringName] = []
	var warps: Array[StringName] = []
	events.dialogue_requested.connect(func(_source_id: StringName, text: String) -> void: dialogues.append(text))
	events.item_picked_up.connect(func(item_id: StringName, _item_data: Dictionary) -> void: pickups.append(item_id))
	events.script_triggered.connect(func(trigger_id: StringName, _payload: Dictionary) -> void: triggers.append(trigger_id))
	events.encounter_zone_entered.connect(func(zone_id: StringName, _data: Dictionary) -> void: encounters.append(zone_id))
	events.warp_requested.connect(func(event: Dictionary) -> void: warps.append(StringName(event.get("id", ""))))
	if not events.interact() or dialogues != ["路上小心！"]:
		failures.append("facing an NPC should request its data-defined dialogue")
	actor.set_facing(Vector2i.DOWN)
	if not events.interact() or dialogues != ["路上小心！", "这块路牌写着：未白镇。"]:
		failures.append("facing a sign should request its data-defined text")
	events.handle_cell_entered(Vector2i(2, 2), _terrain("MB_NORMAL"))
	events.handle_cell_entered(Vector2i(2, 2), _terrain("MB_NORMAL"))
	if pickups != [&"potion"] or triggers != [&"forest_intro"]:
		failures.append("pickup and trigger events should fire once even if a cell entry is repeated")
	events.handle_cell_entered(Vector2i(3, 2), _terrain("MB_TALL_GRASS"))
	events.handle_cell_entered(Vector2i(3, 2), _terrain("MB_TALL_GRASS"))
	if encounters != [&"route_grass"]:
		failures.append("entering and remaining in tall grass should activate its encounter zone once")
	events.handle_cell_entered(Vector2i(0, 0), _terrain("MB_NORMAL"))
	if warps != [&"outbound_door"]:
		failures.append("warp entry should emit its destination data for the map manager")
	events.free()
	actor.free()
	if failures.is_empty():
		print("Emerald map event checks passed.")
		quit(0)
	else:
		for failure: String in failures:
			push_error(failure)
		quit(1)


func _fixture_map() -> Dictionary:
	var grid: Array[Array] = []
	for _y in 4:
		var row: Array[Dictionary] = []
		for _x in 4:
			row.append(_terrain("MB_NORMAL"))
		grid.append(row)
	return {
		"id": "EventFixture",
		"width": 4,
		"height": 4,
		"grid": grid,
		"npc_events": [{"id": "npc_guide", "cell": {"x": 2, "y": 1}, "graphics_id": "OBJ_EVENT_GFX_WOMAN_1", "dialogue": "路上小心！"}],
		"bg_events": [{"id": "sign_welcome", "cell": {"x": 1, "y": 2}, "background_type": "sign", "text": "这块路牌写着：未白镇。"}],
		"coord_events": [
			{"id": "item_heal", "type": "pickup", "cell": {"x": 2, "y": 2}, "item_id": "potion"},
			{"id": "forest_intro", "type": "trigger", "cell": {"x": 2, "y": 2}, "payload": {"story": "first_visit"}},
		],
		"encounter_zones": [{"id": "route_grass", "cells": [{"x": 3, "y": 2}], "encounters": [{"species": "POKEMON_ZIGZAGOON", "level_min": 2, "level_max": 3}]}],
		"warp_events": [{"id": "outbound_door", "cell": {"x": 0, "y": 0}, "target_map": "other_map", "target_warp_id": "return_door"}],
	}


func _terrain(behavior_name: String) -> Dictionary:
	return {"metatile_id": 1, "collision": 0, "elevation": 3, "behavior_name": behavior_name}
