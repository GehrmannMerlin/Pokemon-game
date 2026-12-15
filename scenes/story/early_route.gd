extends "res://scenes/story/route_01.gd"
## The two branches from Oldale use its scene's camera, actor bodies and sun.
## Nothing in the terrain changes the underlying event or movement grid.

const WATER_LEVEL := -.19
const REEF := [336, 337, 344, 345, 356, 357, 364, 365, 373, 374, 381, 382]
const CLIFF := [113, 114, 115, 116, 117, 121, 122, 123, 124, 125, 137, 145, 169, 206]
const HEDGE := [22, 23, 198, 199]
const EDGE_TIPS := [14, 15, 29, 648, 649]
const CLEARING := [464, 465, 466, 472, 473, 474, 480, 481, 482, 625, 626, 633]
const ROCK_LEDGE := [111, 134, 141, 255, 635]
static var _wave_shader: Shader
var _coast := false
var clip_east_apron := false
var _sources := {}

func _prepare_art() -> void:
	_coast = town.map_id == &"route_103"
	super._prepare_art()
	# The pale clearings share a colour with the lawn's tiny highlights.
	# The shared lawn colour key removes that colour, so restore these
	# specific ground tiles only, omitting any overlaid tree tips.
	var source := town.ground.tile_set.get_source(0) as TileSetAtlasSource
	var ground := source.texture.get_image()
	if ground.is_compressed():
		ground.decompress()
	ground.convert(Image.FORMAT_RGBA8)
	_sources.clear()
	for y in map_height:
		for x in map_width:
			var tile := int(town.map_data.grid[y][x].metatile_id)
			if CLEARING.has(tile):
				art.blit_rect(ground, Rect2i(tile % 16 * 16, (tile >> 4) * 16, 16, 16), Vector2i(x, y) * 16)
			if not _sources.has(tile):
				_sources[tile] = Vector2(x, y) * 16

# Empty borders are visual only. The east/west edges of 102 meet Oldale
# and Petalburg. The southwest of 103 meets Oldale and 102. Continue the
# two open ends of the ocean instead of surrounding the channel with trees.
func _padded_rows() -> Vector2i:
	return Vector2i(-20, map_height + 20) if _coast else Vector2i(-42, map_height + 14)

func _columns(y: int) -> Vector2i:
	if _coast:
		return Vector2i(26 if y >= map_height else 0, map_width if clip_east_apron else map_width + 18)
	# The 18-column left apron of Route 101 owns the southeast corner.
	return Vector2i(32 if y < -30 else 0, map_width - 18 if y >= map_height else map_width)

func _water_extension(x: int, y: int) -> bool:
	return _coast and x >= 26 and ((y < 0 and x < 38) or (y >= map_height and x < 44))

func _collect_trees() -> void:
	trees.clear()
	shadows.clear()
	var grid: Array = town.map_data.grid
	for y in map_height - 1:
		for x in map_width - 1:
			if _is_tree(x, y, grid):
				trees.append(Vector2i(x, y))
	var rows := _padded_rows()
	for y in range(rows.x, rows.y, 2):
		var cols := _columns(y)
		for x in range(cols.x, cols.y, 2):
			if y >= 0 and y < map_height and x < map_width:
				continue
			if not _coast or x < 26:
				trees.append(Vector2i(x, y))
	for tree in trees:
		for dy in 2:
			for dx in 2:
				shadows[tree + Vector2i(dx, dy)] = tree

func _build_environment() -> void:
	var rows := _padded_rows()
	var ledges: Array[Vector2i] = []
	var hedges: Array[Vector2i] = []
	var bluffs := {}
	var wet := {}
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for y in range(rows.x, rows.y):
		var cols := _columns(y)
		for x in range(cols.x, cols.y):
			var cell := Vector2i(x, y)
			var inside := x < map_width and y >= 0 and y < map_height
			var tile := int(town.map_data.grid[y][x].metatile_id) if inside else 1
			if (inside and _wet_cell(town.map_data.grid[y][x])) or _water_extension(x, y):
				wet[cell] = tile if inside else 368
				continue
			if _coast and not inside:
				if (y < 0 and x >= 38) or (x >= map_width and y < 5):
					tile = 113
				elif y >= map_height or x >= map_width:
					tile = 198
			if CLIFF.has(tile):
				bluffs[cell] = tile
			elif HEDGE.has(tile):
				hedges.append(cell)
			elif LEDGE.has(tile) or ROCK_LEDGE.has(tile):
				ledges.append(cell)
			elif tile == 3:
				_sign(x, y)
			elif tile == 4:
				_strip(Rect2(x * 16, y * 16, 16, 16), x, 1, Vector2(.55, y + .22), Vector2(0, y + .98))
			elif tile not in [1, 2, 212, TALL_GRASS] and not TREE_ART.has(tile) and not EDGE_TIPS.has(tile) and not CLEARING.has(tile):
				_strip(Rect2(Vector2(cell) * 16, Vector2(16, 16)), x, 1, Vector2(0, y), Vector2(0, y + 1))
			var turf := Rect2(art_margin_x, 0, 16, 16)
			if shadows.has(cell):
				turf.position = Vector2(art_margin_x, 64) + Vector2(cell - shadows[cell]) * 16
			elif HEDGE.has(tile):
				turf = Rect2(art_margin_x, 64, 32, 32)
			elif CLEARING.has(tile):
				turf.position = Vector2(cell) * 16
			turf = turf.grow(-.32)
			var a := Vector3(x, -.01, y)
			_patch(turf, a, a + Vector3.RIGHT, a + Vector3(1, 0, 1), a + Vector3.BACK, Color(.83, .88, .89))
	_finish().name = "Trail"
	_ledges(ledges)
	_water_mesh(self, wet, _sources, _coast)
	if _coast:
		_reefs(wet)
		_bluffs(bluffs)
		_hedges(hedges)
	_grass_field()
	_forest()

func _ledges(cells: Array[Vector2i]) -> void:
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for cell in cells:
		var x := cell.x
		var y := cell.y
		var tile := int(town.map_data.grid[y][x].metatile_id)
		if tile not in [134, 255]:
			# Route 101's approved fold: rows 8–9 form a narrow top and
			# 10–15 face the camera. Cut the two turning corners at the join.
			var span := .64 if tile == 635 else 1.0
			_strip(Rect2(x * 16, y * 16 + 8, 16 * span, 2), x, span, Vector2(.42, y + .48), Vector2(.42, y + .64))
			_strip(Rect2(x * 16, y * 16 + 10, 16 * span, 6), x, span, Vector2(.42, y + .64), Vector2(0, y + .64))
		if tile == 111:
			# The offset south ledges on Route 103 touch at a west turn.
			# Tile 141 directly below carries the short side-wall texture.
			var a := Vector3(x + .36, .42, y + .64)
			var b := a + Vector3.RIGHT * .15
			var d := Vector3.BACK * .84
			var h := Vector3.DOWN * .42
			var side := Rect2(x * 16 + 1, (y + 1) * 16, 6, 8)
			_patch(side, a, b, b + d, a + d)
			_patch(side, b, b + h, b + h + d, b + d)
			_patch(side, a + h, a, a + d, a + h + d)
		if tile in [134, 255, 635]:
			# East jump: the corresponding rim is in the right-hand
			# columns, not the lower rows of the metatile.
			var span := .48 if tile == 635 else 1.0
			var a := Vector3(x + .48, .42, y)
			var b := Vector3(x + .64, .42, y)
			var d := Vector3.BACK * span
			var h := Vector3.DOWN * .42
			_patch(Rect2(x * 16 + 8, y * 16, 2, 16 * span), a, b, b + d, a + d)
			_patch(Rect2(x * 16 + 10, y * 16, 6, 16 * span), b, b + h, b + h + d, b + d)
			_patch(Rect2(x * 16 + 10, y * 16, 3, 16 * span), a + h, a, a + d, a + h + d)
	_finish().name = "Ledges"

static func _wet_cell(cell: Dictionary) -> bool:
	return cell.behavior_name in ["MB_POND_WATER", "MB_OCEAN_WATER"] or REEF.has(int(cell.metatile_id))

# Petalburg shares the same source pond graphics. Its exterior calls this
# after the opaque ground batch, omitting only water cells from that lawn.
static func build_ponds(view: CanvasLayer) -> void:
	var wet := {}
	var sources := {}
	for y in view.map_height:
		for x in view.map_width:
			var cell: Dictionary = view.town.map_data.grid[y][x]
			if cell.behavior_name == "MB_POND_WATER":
				var tile := int(cell.metatile_id)
				wet[Vector2i(x, y)] = tile
				sources[tile] = Vector2(x, y) * 16
	if not wet.is_empty():
		_water_mesh(view, wet, sources, false)

static func _water_mesh(view: CanvasLayer, wet: Dictionary, sources: Dictionary, ocean: bool) -> void:
	var texel: Vector2 = sources[368 if ocean else 161]
	var atlas_size := Vector2(view.art.get_size())
	var water := Rect2(Vector2.ZERO, atlas_size)
	var edge: Vector2 = sources[393 if ocean else 177]
	var cap := Rect2(edge + Vector2(.1, .08), Vector2(15.8, 1.8))
	var wall := Rect2(edge + Vector2(.1, 1.1), Vector2(15.8, 1.8))
	var boundaries := []
	view.surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for cell: Vector2i in wet:
		var p := Vector3(cell.x, WATER_LEVEL, cell.y)
		var mask := Color(0,0,0,0)
		for i in 4:
			var step: Vector2i = [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN][i]
			if not wet.has(cell + step):
				boundaries.append([cell, step])
				mask[i] = 1.0
		view._patch(water, p, p + Vector3.RIGHT, p + Vector3(1,0,1), p + Vector3.BACK, mask)
	var plane: MeshInstance3D = view._finish()
	plane.name = "RouteWater"
	plane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	plane.material_override = _wave_material(view.material.albedo_texture, (texel + Vector2(.5,.5)) / atlas_size, ocean)
	view.surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for pair: Array in boundaries:
		var cell: Vector2i = pair[0]
		var step: Vector2i = pair[1]
		var inward := Vector3(-step.x, 0, -step.y)
		var along := Vector3(inward.z, 0, -inward.x)
		var a := Vector3(cell.x + .5, -.01, cell.y + .5) - (inward + along) * .5
		var b := a + along
		# Miter the inside corners where two edges meet so their lips
		# never compete for depth. Continue the rock face below the water.
		var side := Vector2i(int(along.x), int(along.z))
		var c := b + inward * .13 - (along * .13 if not wet.has(cell + side) else Vector3.ZERO)
		var d := a + inward * .13 + (along * .13 if not wet.has(cell - side) else Vector3.ZERO)
		view._patch(cap, a, b, c, d)
		view._patch(wall, d, c, c + Vector3.DOWN * .22, d + Vector3.DOWN * .22)
	view._finish().name = "Shore"

static func _wave_material(atlas: Texture2D, sample_uv: Vector2, ocean: bool) -> ShaderMaterial:
	if _wave_shader == null:
		_wave_shader = Shader.new()
		_wave_shader.code = """
shader_type spatial;
render_mode cull_disabled, specular_disabled;
uniform sampler2D atlas : source_color, filter_nearest;
uniform vec2 sample_uv;
uniform bool ocean;
varying vec2 pos;
uniform vec2 wave_origin = vec2(0.0);
void vertex() { pos = VERTEX.xz + wave_origin; }
void fragment() {
	// Pixel-quantised glints run over the full surface, never per cell.
	vec2 p = (floor(pos * 16.0) + 0.5) / 16.0;
	float t = TIME * 1.25;
	float wave = sin(p.y * 5.6 + p.x * 1.7 - t) + 0.65 * sin(p.y * 3.9 - p.x * 2.7 + t * 0.7);
	float ripple = sin(17.0 * p.y + 1.25 * wave + t) * sin(3.0 * p.x - p.y + t * 0.52);
	// Clamp per-face coordinates: MSAA samples may straddle the next tile.
	vec2 uv = clamp(UV, vec2(0.0), vec2(1.0));
	vec4 d = vec4(uv.x, 1.0 - uv.x, uv.y, 1.0 - uv.y);
	float depth = min(min(d.x + 1.0 - COLOR.r, d.y + 1.0 - COLOR.g),
		min(d.z + 1.0 - COLOR.b, d.w + 1.0 - COLOR.a));
	vec3 base = texture(atlas, sample_uv).rgb;
	float rim = smoothstep(0.12, 0.56 + 0.045 * wave, depth);
	vec3 water = mix(base * vec3(0.43, 0.53, 0.68), base, rim);
	water *= 1.02 + 0.048 * floor(2.1 * wave);
	float streak = step(0.84, ripple) + 0.44 * step(0.65, ripple);
	if (ocean) {
		streak += 0.65 * step(0.958, sin((p.x - p.y) * 6.28 + wave - t));
	} else {
		water += vec3(0.0, 0.03, 0.022) * cos(p.x + p.y * 0.4 + t * 0.2);
	}
	ALBEDO = mix(water, vec3(0.71,0.91,0.99), 0.24 * streak * rim);
	ROUGHNESS = 0.9;
}
"""
	var paint := ShaderMaterial.new()
	paint.shader = _wave_shader
	paint.set_shader_parameter("atlas", atlas)
	paint.set_shader_parameter("sample_uv", sample_uv)
	paint.set_shader_parameter("ocean", ocean)
	return paint

# Each 32x32 drawing covers four water cells. Its upper and lower colours
# wrap separate facets, while the smaller blue reef keeps its ring of foam.
func _reefs(wet: Dictionary) -> void:
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for cell: Vector2i in wet:
		var tile := int(wet[cell])
		if tile not in [373, 336, 356]:
			continue
		var large := tile == 373
		var origin: Vector2 = _sources[373 if large else 336]
		var center := Vector3(cell.x + 1, WATER_LEVEL, cell.y + 1)
		var phase := sin(hash(cell)) * .82
		var rings := [Vector2(.95, -.05), Vector2(1, .24), Vector2(.69, .57), Vector2(.29, .86), Vector2(.065, 1.0)]
		var heights := [25, 21, 15, 9, 6] if large else [20, 18, 15, 12, 11]
		var width := (.89 + .055 * phase) if large else .49
		var height := (1.47 if large else .76) + .24 * phase
		var previous := PackedVector3Array()
		for j in rings.size():
			var ring := PackedVector3Array()
			var f: float = rings[j].y
			for i in 10:
				var theta := TAU * i / 10 + phase
				var r: float = width * rings[j].x * (1 + .1 * sin(i * 5.1 + phase + j))
				var lift := .07 * sin(i * 2.3 + j + phase) if j in [1,2,3] else 0.0
				ring.append(center + Vector3(sin(theta) * r - f * phase * .34, f * height + lift, cos(theta) * r * .86))
			if j > 0:
				for i in ring.size():
					var k := (i + 1) % ring.size()
					var u := (7 if large else 11) + (i * 7) % (13 if large else 7)
					if j >= 3: u = 11 + i % 6
					var src := Rect2(origin + Vector2(u, heights[j]), Vector2(3, heights[j - 1] - heights[j]))
					_patch(src, ring[i], ring[k], previous[k], previous[i])
			previous = ring
		for i in 10:
			_patch(Rect2(origin + Vector2(14, 10), Vector2.ONE), previous[i], previous[(i + 1) % 10],
				center + Vector3(-phase * .34, height, 0), center + Vector3(-phase * .34, height, 0))
			if not large:
				var a := Vector3(sin(TAU * i / 10), 0, cos(TAU * i / 10) * .86)
				var b := Vector3(sin(TAU * (i + 1) / 10), 0, cos(TAU * (i + 1) / 10) * .86)
				var p := center + Vector3.UP * .018
				_patch(Rect2(origin + Vector2(8, 18), Vector2.ONE), p + a * .48, p + b * .48, p + b * .54, p + a * .56)
	_finish().name = "Reefs"

# One unbroken plateau. Boundary vertices are inset on the rim and pushed
# out at the foot; shared corners use the same deformation on both sides.
func _bluff_vertex(cells: Dictionary, corner: Vector2i, tier: int) -> Vector3:
	var nw := float(cells.has(corner + Vector2i(-1,-1)))
	var ne := float(cells.has(corner + Vector2i.UP))
	var sw := float(cells.has(corner + Vector2i.LEFT))
	var se := float(cells.has(corner))
	var inset := [0, .03, .09, .13, .23][tier] as float
	var height := [-.02, .24, 1.45, 1.56, 1.8][tier] as float
	var ragged := .14 * sin(corner.x * 2.4 + corner.y * 1.7)
	inset += .36 * ragged if tier > 0 else 0.0
	if tier in [2, 3]:
		height += ragged
	var raised := nw + ne + sw + se == 4.0
	if tier == 4:
		height += (.60 if raised else 0.0) + ragged + .13 * sin(corner.x * .77 + corner.y)
	return Vector3(corner.x + (ne + se - nw - sw) * inset, height,
		corner.y + (sw + se - nw - ne) * inset)

func _bluffs(cells: Dictionary) -> void:
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sides := [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]
	var offsets := [Vector2i.ZERO, Vector2i.RIGHT, Vector2i.ONE, Vector2i.DOWN]
	for cell: Vector2i in cells:
		var corners := PackedVector3Array()
		for offset: Vector2i in offsets:
			corners.append(_bluff_vertex(cells, cell + offset, 4))
		_patch(Rect2(_sources[113], Vector2(16,16)), corners[0], corners[1], corners[2], corners[3])
		for i in 4:
			if cells.has(cell + sides[i]):
				continue
			var a: Vector2i = cell + offsets[(i + 1) % 4]
			var b: Vector2i = cell + offsets[i]
			var left := _bluff_vertex(cells, a, 0)
			var right := _bluff_vertex(cells, b, 0)
			var face: Vector2 = _sources[[145, 169, 121, 145, 124][hash(cell) % 5]]
			var tex := [Rect2(face + Vector2(0,12), Vector2(16,4)), Rect2(face, Vector2(16,12)),
				Rect2(_sources[124] + Vector2(0,1), Vector2(16,3)), Rect2(_sources[124], Vector2(16,10))]
			for j in range(1,5):
				var upper_left := _bluff_vertex(cells, a, j)
				var upper_right := _bluff_vertex(cells, b, j)
				_patch(tex[j - 1], upper_left, upper_right, right, left)
				left = upper_left
				right = upper_right
	_finish().name = "Bluffs"

# The east-bank saplings are single-cell, not the large paired forest.
# Rows 14/15 above the trunk are walkable overhangs, never extra trees.
func _hedges(cells: Array[Vector2i]) -> void:
	var tip: Vector2 = _sources[15]
	var base: Vector2 = _sources[22]
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	_block(Vector3(0, .18, 0), Vector3(.28, .37, .26), Rect2(base + Vector2(5, 9), Vector2(6, 4)),
		Rect2(base + Vector2(6, 10), Vector2.ONE))
	for tier in 3:
		var radius := .54 - tier * .047
		var h := .28 + tier * .31
		for i in 10:
			var angle := (i + tier * .5) * TAU / 10
			var out := Vector3(sin(angle), 0, cos(angle))
			var across := out.rotated(Vector3.UP, PI / 2) * .32 * radius
			var root := Vector3.UP * (h + .50)
			var shoulder := out * (radius * .76) + Vector3.UP * (h + .22)
			var end := out * radius + Vector3.UP * h
			var tex := Rect2(tip + Vector2(4 + i % 4, 4), Vector2(4, 4))
			var tint := Color(.69, .83, .80).lightened(.12 * tier)
			_patch(tex, root, root, shoulder + across, shoulder - across, tint)
			_patch(Rect2(base + Vector2(4, 3), Vector2(6, 5)), shoulder - across, shoulder + across, end, end, tint.darkened(.08))
	surface.generate_normals()
	surface.index()
	var sapling := surface.commit()
	var poses := []
	var border := []
	for cell in cells:
		var key := hash(cell)
		var pose := Basis.from_scale(Vector3(1, 1.0 + .08 * sin(key), 1)).rotated(Vector3.UP, key * .018)
		var group := poses if cell.x < map_width and cell.y < map_height else border
		group.append(Transform3D(pose, Vector3(cell.x + .5, 0, cell.y + .5)))
	_batch(sapling, poses, material, GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED)
	terrain.get_child(-1).name = "Saplings"
	# Keep the nonplayable border out of the authored instance count.
	_batch(sapling, border, material, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	terrain.get_child(-1).name = "SaplingBorder"

