extends "res://scenes/story/sunlit_town.gd"
## Route 101 reuses the Littleroot outdoor renderer. Every tree is read from
## the map grid or from the border pattern, so there is no per-map furniture.

const TREE_TOP_LEFT := [468, 470]
const TREE_TOP_RIGHT := [469, 471]
const TREE_BOTTOM_LEFT := [476, 478, 484, 486]
const TREE_BOTTOM_RIGHT := [477, 479, 485, 487]
const LEDGE := [110, 135, 142, 213, 214]
const TALL_GRASS := 13
const GRASS_HEIGHT := .72
const GRASS_WIDTH := 1.0
const GRASS_FRONT := .22
const GRASS_COLUMNS := 5
const GRASS_ROWS := 4
const TREE_ART := [454, 455, 462, 463, 468, 469, 470, 471,
	476, 477, 478, 479, 484, 485, 486, 487, 488, 489]

var trees: Array[Vector2i] = []
var grass_cells: Array[Vector2i] = []
var shadows := {}
var map_width := 20
var map_height := 20

func _prepare_art() -> void:
	super._prepare_art()
	map_width = int(town.map_data.width)
	map_height = int(town.map_data.height)
	_collect_trees()
	grass_cells.clear()
	# The 2D tree drawings are replaced by the shared solid trunks, curved
	# canopy billboards and contact shadows. Clear only those source cells so
	# paths, ledges, tall grass and the sign keep their original pixels.
	var grid: Array = town.map_data.grid
	for y in map_height:
		for x in map_width:
			if TREE_ART.has(int(grid[y][x].metatile_id)):
				art.fill_rect(Rect2i(x * 16, y * 16, 16, 16), Color.TRANSPARENT)
			elif int(grid[y][x].metatile_id) == TALL_GRASS:
				grass_cells.append(Vector2i(x, y))

func _collect_trees() -> void:
	trees.clear()
	shadows.clear()
	var grid: Array = town.map_data.grid
	for y in map_height - 1:
		for x in map_width - 1:
			if _is_tree(x, y, grid):
				trees.append(Vector2i(x, y))
	# The border pattern is the 2x2 pair 468/469 + 476/477. Continue it as
	# forest beyond the map, leaving the north path (x=8..10) and the south
	# connection to Littleroot (x=10..11) open toward the adjacent maps.
	for y in range(-18, 34, 2):
		for x in range(-16, 36, 2):
			var anchor := Vector2i(x, y)
			if x + 1 >= 0 and x < map_width and y + 1 >= 0 and y < map_height:
				continue
			if y < 0 and x in [8, 10]:
				continue
			if y >= map_height and x == 10:
				continue
			trees.append(anchor)
	for anchor in trees:
		for dy in 2:
			for dx in 2:
				shadows[anchor + Vector2i(dx, dy)] = anchor

func _is_tree(x: int, y: int, grid: Array) -> bool:
	var top_left := int(grid[y][x].metatile_id)
	var top_right := int(grid[y][x + 1].metatile_id)
	var bottom_left := int(grid[y + 1][x].metatile_id)
	var bottom_right := int(grid[y + 1][x + 1].metatile_id)
	return TREE_TOP_LEFT.has(top_left) and TREE_TOP_RIGHT.has(top_right) \
		and TREE_BOTTOM_LEFT.has(bottom_left) and TREE_BOTTOM_RIGHT.has(bottom_right)

func _position_camera(focus: Vector2) -> void:
	# Only the southern follow is limited, as in Littleroot; the north end
	# opens onto the road to Oldale Town.
	camera.position = Vector3(focus.x, 0, minf(focus.y - 0.75, 18.6)) + camera.basis.z * 29.9

func _build_environment() -> void:
	_landscape()

func _landscape() -> void:
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var grass := 320.16
	for y in range(-20, 34):
		for x in range(-18, 38):
			var ground_cell := Vector2i(x, y)
			var ground := Rect2(grass, .16, 15.68, 15.68)
			if shadows.has(ground_cell):
				var anchor: Vector2i = shadows[ground_cell]
				ground.position = Vector2(320 + (x - anchor.x) * 16, 64 + (y - anchor.y) * 16)
			var a := Vector3(x, -.01, y)
			_patch(ground, a, a + Vector3.RIGHT, a + Vector3(1, 0, 1), a + Vector3.BACK, Color(.83, .88, .89))
	for y in map_height:
		for x in map_width:
			var cell: Dictionary = town.map_data.grid[y][x]
			var tile := int(cell.metatile_id)
			if TREE_ART.has(tile):
				continue
			var rect := Rect2(x * 16, y * 16, 16, 16)
			if LEDGE.has(tile):
				# Fold the lower half of the ledge drawing into a real top lip
				# and a vertical front face. Rows 8-9 are the lit upper rim;
				# rows 10-15 carry the shaded face and its highlights.
				_strip(Rect2(x * 16, y * 16 + 8, 16, 2), x, 1, Vector2(.42, y + .48), Vector2(.42, y + .64))
				_strip(Rect2(x * 16, y * 16 + 10, 16, 6), x, 1, Vector2(.42, y + .64), Vector2(0, y + .64))
			else:
				var a := Vector3(x, 0, y)
				_patch(rect, a, a + Vector3.RIGHT, a + Vector3(1, 0, 1), a + Vector3.BACK)
			if tile == 3:
				_sign(x, y)
	_finish()
	_grass_field()
	_forest()

func _grass_field() -> void:
	if grass_cells.is_empty():
		return
	var source_cell := grass_cells[0]
	# Reuse the leaf billboard shader for camera-facing grass clumps. The
	# player_xz parameter is parked far away so the tree-canopy fade stays off;
	# the original flat grass tile remains beneath as the rooted ground layer.
	var grass_material := ShaderMaterial.new()
	grass_material.shader = preload("res://scenes/story/leaf_billboard.gdshader")
	grass_material.set_shader_parameter("atlas", material.albedo_texture)
	grass_material.set_shader_parameter("player_xz", Vector2(100000, 100000))
	var poses := []
	for cell in grass_cells:
		var key := hash(cell)
		var width := .97 + .03 * sin(key * .7)
		var height := .94 + .08 * cos(key * .5)
		var root := Vector3(cell.x + .5, 0, cell.y + .5 + GRASS_FRONT)
		poses.append(Transform3D(Basis.from_scale(Vector3(width, height, 1)), root))
	_batch(_grass_mesh(Rect2(source_cell.x * 16, source_cell.y * 16, 16, 16)), poses, grass_material, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)

func _grass_mesh(art_rect: Rect2) -> ArrayMesh:
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cell_width := art_rect.size.x / GRASS_COLUMNS
	var cell_height := art_rect.size.y / GRASS_ROWS
	for row in GRASS_ROWS:
		var top := GRASS_HEIGHT * (1.0 - float(row) / GRASS_ROWS)
		var bottom := GRASS_HEIGHT * (1.0 - float(row + 1) / GRASS_ROWS)
		for column in GRASS_COLUMNS:
			var left := -GRASS_WIDTH * .5 + GRASS_WIDTH * float(column) / GRASS_COLUMNS
			var right := -GRASS_WIDTH * .5 + GRASS_WIDTH * float(column + 1) / GRASS_COLUMNS
			var rect := Rect2(art_rect.position + Vector2(column * cell_width, row * cell_height), Vector2(cell_width, cell_height))
			_patch(rect, Vector3(left, top, 0), Vector3(right, top, 0), Vector3(right, bottom, 0), Vector3(left, bottom, 0))
	surface.generate_normals()
	surface.index()
	var mesh := surface.commit()
	mesh.custom_aabb = AABB(Vector3(-1.4, 0, -1.2), Vector3(2.8, GRASS_HEIGHT + .8, 2.4))
	return mesh

func _forest() -> void:
	leaves = ShaderMaterial.new()
	leaves.shader = preload("res://scenes/story/leaf_billboard.gdshader")
	leaves.set_shader_parameter("atlas", material.albedo_texture)
	var groups := {}
	var trunks := []
	for anchor in trees:
		var key := hash(anchor)
		var variant := key % 8
		if not groups.has(variant):
			groups[variant] = []
		var width := .97 + .05 * sin(key * .75)
		var basis := Basis.from_scale(Vector3(width, .98 + .065 * cos(key * .37), width))
		var root := Vector3(anchor.x + 1, 0, anchor.y + 1.13)
		groups[variant].append(Transform3D(basis, root))
		trunks.append(Transform3D(basis.rotated(Vector3.UP, key % 360 * PI / 180), root))
	for variant in groups:
		_batch(_crown(variant), groups[variant], leaves, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	_batch(_wood_mesh(false), trunks, material, GeometryInstance3D.SHADOW_CASTING_SETTING_ON)
	_batch(_wood_mesh(true), trunks, material, GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY)
