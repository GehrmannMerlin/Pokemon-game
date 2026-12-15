extends "res://scenes/story/oldale_interior.gd"
## Winstrate's 11 × 8 LAYOUT_HOUSE2 is byte-identical to the Oldale house.
## Reuse its cupboard, kitchen, potted plants, table and chair geometry.
## Oldale's seat anchors already put each original resident in their chair;
## the source NPC cells, doorway and interactions stay in the map data.

func _position_camera(focus: Vector2) -> void:
	# Small presentation-only margin for the occupied chairs and both pots.
	var center := Vector3(w*.5+(focus.x-w*.5)*.034,0,rows*.5+(focus.y-rows*.5)*.046)
	camera.position = center + camera.basis.z * 21.72
