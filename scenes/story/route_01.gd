extends "res://scenes/story/sunlit_town.gd"
## Route 101 uses the shared outdoor renderer. Trees, tall grass and ledges
## follow the original map grid; the visual meshes never change traversability.

const TREE_TOP_LEFT := [468, 470]
const TREE_TOP_RIGHT := [469, 471]
const TREE_BOTTOM_LEFT := [476, 478, 484, 486]
const TREE_BOTTOM_RIGHT := [477, 479, 485, 487]
const LEDGE := [110, 135, 142, 213, 214]
const TALL_GRASS := 13
const GRASS_VARIANTS := 4

# Small olive-to-lime ramp for the field reference, from the
# rolled rim and dark root to the light-catching midrib.
const GRASS_INKS := [Color("3f5d32"), Color("60843f"), Color("73974c"),
	Color("7da553"), Color("87b05c")]
const TREE_ART := [454, 455, 462, 463, 468, 469, 470, 471,
	476, 477, 478, 479, 484, 485, 486, 487, 488, 489]

var trees: Array[Vector2i] = []
var grass_cells: Array[Vector2i] = []
var shadows := {}
var map_width := 20
var map_height := 20
var clip_north := false

func _prepare_art() -> void:
	super._prepare_art()
	map_width = int(town.map_data.width)
	map_height = int(town.map_data.height)
	_collect_trees()
	grass_cells.clear()
	# The 2D tree drawings are replaced by the shared solid trunks, curved
	# canopy billboards and contact shadows. Keep the underlying route atlas
	# for the path and sign; branches and blades use their own 3D geometry.
	var grid: Array = town.map_data.grid
	for i in GRASS_INKS.size():
		art.fill_rect(Rect2i(art_margin_x + i * 3, 38, 3, 3), GRASS_INKS[i])
	for y in map_height:
		for x in map_width:
			var cell: Dictionary = grid[y][x]
			var tile := int(cell.metatile_id)
			if String(cell.behavior_name) == "MB_TALL_GRASS":
				grass_cells.append(Vector2i(x, y))
			if TREE_ART.has(tile) or tile == TALL_GRASS:
				# The shared floor already supplies lawn and trunk shade.
				# Leave no opaque second layer below the tall-grass mesh.
				art.fill_rect(Rect2i(x * 16, y * 16, 16, 16), Color.TRANSPARENT)

func _collect_trees() -> void:
	trees.clear()
	shadows.clear()
	var grid: Array = town.map_data.grid
	for y in map_height - 1:
		for x in map_width - 1:
			if _is_tree(x, y, grid):
				trees.append(Vector2i(x, y))
	# The border pattern is the 2x2 pair 468/469 + 476/477. Continue it as
	# forest beyond the north and sides only. The south seam uses the actual
	# Littleroot terrain in the shared outdoor world.
	for y in range(0 if clip_north else -18, map_height, 2):
		for x in range(-16, 36, 2):
			var anchor := Vector2i(x, y)
			if x + 1 >= 0 and x < map_width and y + 1 >= 0 and y < map_height:
				continue
			if y < 0 and x in [8, 10]:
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

func _build_environment() -> void:
	_landscape()

func _landscape() -> void:
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var grass := art_margin_x + .16
	for y in range(0 if clip_north else -20, map_height):
		for x in range(-18, 38):
			var ground_cell := Vector2i(x, y)
			var ground := Rect2(grass, .16, 15.68, 15.68)
			if shadows.has(ground_cell):
				var anchor: Vector2i = shadows[ground_cell]
				ground.position = Vector2(art_margin_x + (x - anchor.x) * 16, 64 + (y - anchor.y) * 16)
			var a := Vector3(x, -.01, y)
			_patch(ground, a, a + Vector3.RIGHT, a + Vector3(1, 0, 1), a + Vector3.BACK, Color(.83, .88, .89))
	for y in map_height:
		for x in map_width:
			var cell: Dictionary = town.map_data.grid[y][x]
			var tile := int(cell.metatile_id)
			if TREE_ART.has(tile) or tile == TALL_GRASS:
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

func _grass_ink(index: int) -> Rect2:
	return Rect2(art_margin_x + 1 + index * 3, 39, 1, 1)

func _grass_field() -> void:
	if grass_cells.is_empty():
		return
	# A broad opaque blade is depth-tested against the same actor geometry as
	# a trunk or a wall. No camera-facing card or actor fade is used.
	var grass_material: StandardMaterial3D = material.duplicate()
	grass_material.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED
	grass_material.albedo_color = Color.WHITE
	var groups: Array = [[], [], [], []]
	for cell in grass_cells:
		var key := hash(cell)
		var variant := key % GRASS_VARIANTS
		var under_canopy := TREE_ART.has(int(town.map_data.grid[cell.y][cell.x].metatile_id))
		var stretch := .97 + .045 * cos(key * .37)
		var height := (.78 if under_canopy else 1.0) * (.96 + .065 * sin(key * .7))
		var root := Vector3(cell.x + .5, .008, cell.y + .5)
		var pose := Basis.from_scale(Vector3(stretch, height, stretch)).rotated(Vector3.UP, .14 * sin(key * .83))
		groups[variant].append(Transform3D(pose, root))
	for i in GRASS_VARIANTS:
		var mesh := _grass_cluster(i)
		var many := MultiMesh.new()
		many.transform_format = MultiMesh.TRANSFORM_3D
		many.mesh = mesh
		many.instance_count = groups[i].size()
		for j in groups[i].size():
			many.set_instance_transform(j, groups[i][j])
		var batch := MultiMeshInstance3D.new()
		batch.name = "Route101Grass%d" % i
		batch.multimesh = many
		batch.material_override = grass_material
		batch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		terrain.add_child(batch)

func _grass_cluster(variant: int) -> ArrayMesh:
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	# The reference is one rosette per tile. From the story camera its
	# silhouette has an upright heart, three paired lobes and a short apron.
	# The higher leaves curve back. The near ones fold over the player's feet.
	var base := Vector3(0, .012, .085)
	var seed := float(variant) * 2.41
	_grass_leaf(base, Vector3(.021 * sin(seed), .460, -.195), .102, .040)
	for side in [-1.0, 1.0]:
		var s := float(side)
		var rise := .014 * sin(seed + s * 1.29)
		var reach := .014 * cos(seed * 1.7 + s)
		_grass_leaf(base, Vector3(s * (.407 + reach), .342 + rise, -.094), .106, .072)
		_grass_leaf(base, Vector3(s * (.474 - reach), .224 - rise, .068), .118, .094)
		_grass_leaf(base, Vector3(s * (.383 + reach), .117 + rise, .282), .105, .064)
	_grass_leaf(base, Vector3(.016 * cos(seed), .068, .381), .108, .048)
	surface.generate_normals()
	surface.index()
	return surface.commit()

func _grass_leaf(base: Vector3, tip: Vector3, half_width: float, arch: float) -> void:
	# Cross-sections swell to broad shoulders, then round off into a point.
	# A raised midrib, two folded faces and turned-down rims are real facets.
	var across := Vector3(tip.z - tip.y, tip.x * .68, -tip.x * .74).normalized()
	var previous := PackedVector3Array()
	for shape: Vector2 in [Vector2(0, .10), Vector2(.24, .58), Vector2(.53, 1),
			Vector2(.78, .87), Vector2(.93, .45), Vector2(1, 0)]:
		var at := shape.x
		var center := base + tip * at + Vector3.UP * arch * sin(at * PI)
		var span := across * (half_width * shape.y)
		var curl := Vector3(0, .028, .020) * shape.y
		var row := PackedVector3Array([
			center - span - curl * .56, center - span * .72,
			center - span * .10 + curl, center + span * .15 + curl,
			center + span * .72, center + span - curl * .56,
		])
		if not previous.is_empty():
			var ink := [0, 2, 4, 3, 0]
			if at < .30:
				ink = [0, 0, 1, 1, 0]
			elif at < .60 or at >= 1:
				ink = [0, 1, 3, 2, 0]
			for i in 5:
				_patch(_grass_ink(ink[i]), previous[i], previous[i + 1], row[i + 1], row[i])
		previous = row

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
	_wood_batch(_wood_mesh(false), trunks, material, GeometryInstance3D.SHADOW_CASTING_SETTING_ON)
	_wood_batch(_wood_mesh(true), trunks, material, GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY)
