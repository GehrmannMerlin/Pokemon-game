extends "res://scenes/story/route_104_view.gd"
## Petalburg Woods. The entrances are two cells wide, framed by low rails
## instead of houses or black cave doors. Preserve the open passage in each
## corresponding row of border trees, including the walk into the next map.
func _padded_rows() -> Vector2i:
	return Vector2i(-16,map_height+14)

func _columns(_y: int) -> Vector2i:
	return Vector2i(-18,map_width+18)

func _water_extension(_x: int,_y: int) -> bool:
	return false

func _collect_trees() -> void:
	super()
	# Continue the source's lanes in the non-playable apron.
	for i in range(trees.size()-1,-1,-1):
		var root := trees[i]
		if not ((root.y<0 and root.x==14) or (root.y>=map_height and root.x in [16,36])):
			continue
		trees.remove_at(i)
		for j in 2:
			for k in 2:
				shadows.erase(root+Vector2i(j,k))

func _build_environment() -> void:
	_trail()

func _configure_daylight() -> void:
	super()
	camera.environment.ambient_light_color = Color("dbf1eb")
	camera.environment.ambient_light_energy = .65
	var sun := world.get_node("TownSun") as DirectionalLight3D
	sun.light_color = Color("ffefc2")
	sun.light_energy = .26
	sun.shadow_blur = 2.6

func _lawn(cell: Vector2i) -> Color:
	var shade := Color(.83,.88,.89)
	# Broad, soft shafts of light, without changing the grass substrate
	# or baking a second ground colour under any encounter cells.
	var patch := sin(cell.x*.37+cell.y*.18)*cos(cell.y*.47-cell.x*.22)
	return shade.darkened(.086-.069*patch)
