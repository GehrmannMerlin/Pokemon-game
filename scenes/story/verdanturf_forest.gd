extends RefCounted
## Shared three-tier sapling and round-canopy meshes from the General tileset.
## The overlapping crowns in 198/199 and tail in 713 are the one-cell
## tree's continuation; 468/469 + 476/477 is a separate, two-cell tree.
## Instances never create physics, triggers, or new authored cells.

const SMALL := 0
const BROAD := 1
# The broad species is loaded only on demand so the shared atlas and small
# tree can be verified independently of the companion mesh during import.
const BROAD_PATH := "res://scenes/story/verdanturf_broad_tree.gd"
const TILES := preload("res://assets/maps/emerald/tilesets/General__Mauville/ground.png")
const OVERHANG := preload("res://assets/maps/emerald/tilesets/General__Mauville/foreground.png")
const LEAF_INKS := [Color("395200"),Color("398b31"),Color("83c562"),Color("b4ff83")]
const BARK_INKS := [Color("413931"),Color("6a5a5a")]
const ATLAS_SIZE := Vector2(64, 40)

# Geometry and its atlas are immutable. Keep only the foliage material
# per view: the player uniform belongs to that view's camera space.
static var _mesh_pairs := {}
static var _forest_atlas: Texture2D
static var _foliage_shader: Shader

static func build(view: CanvasLayer, cells: Array, west: int, south: int) -> void:
	var margin: Array[Vector2i] = []
	for y in range(4, south):
		for x in range(west, view.map_width):
			if y >= view.map_height or x < 0:
				margin.append(Vector2i(x, y))
	build_small(view, cells, margin, "VerdanturfSaplings", "VerdanturfForestMargin")

static func build_small(view: CanvasLayer, cells: Array, margin: Array, grove_name: String, border_name: String) -> void:
	if not view.has_meta("canonical_foliage"):
		_setup(view)
	_chunk_rows(view, cells, SMALL, grove_name, true)
	var near: Array[Vector2i] = []
	var far: Array[Vector2i] = []
	for cell: Vector2i in margin:
		if cell.x < -8 or cell.y > view.map_height + 6:
			far.append(cell)
		else:
			near.append(cell)
	_chunk_rows(view, near, SMALL, border_name, false, false, true)
	_chunk_rows(view, far, SMALL, border_name+"Far", false, true)

# Cull batches of adjacent trees, not the entire town's worth of
# foliage whenever a single treetop crosses the frame.
static func _chunk_rows(view: CanvasLayer, cells: Array, species: int, label: String,
		cast: bool, distant := false, medium := false) -> void:
	if species == SMALL and cells.size() <= 46:
		_build_rows(view, cells, species, label, cast, distant, medium)
		return
	# A full broad tree spans two cells. Keep only a few complete pairs
	# per AABB, including across negative coordinates in decorative aprons.
	var span := 4.0 if species == BROAD else 7.0
	var shadow_bounds := Rect2i()
	if species == BROAD:
		shadow_bounds = Rect2i(0, 0, int(view.town.map_data.width), int(view.town.map_data.height)).grow(2)
	var chunks := {}
	for cell: Vector2i in cells:
		# Real geometry casts along the entire playable edge. Deep background
		# keeps its contact shade but skips the directional shadow pass.
		var shade := cast and (species != BROAD or shadow_bounds.has_point(cell))
		var chunk := Vector3i(floori(cell.x / span), floori(cell.y / span), int(shade))
		if not chunks.has(chunk): chunks[chunk] = []
		chunks[chunk].append(cell)
	var part := 0
	for key: Vector3i in chunks:
		var name := label if part == 0 else "%s_%d" % [label,part]
		_build_rows(view,chunks[key],species,name,key.z == 1,distant,medium)
		part += 1

static func build_broad(view: CanvasLayer, pairs: Array, label: String, chunked := false) -> void:
	if not view.has_meta("canonical_foliage"):
		_setup(view)
	if chunked:
		_chunk_rows(view, pairs, BROAD, label, true)
	else:
		_build_rows(view, pairs, BROAD, label, true)

static func _setup(view: CanvasLayer) -> void:
	if _forest_atlas == null:
		_forest_atlas = ImageTexture.create_from_image(_paint())
	if _foliage_shader == null:
		_foliage_shader = Shader.new()
		_foliage_shader.code = """
shader_type spatial;
render_mode cull_disabled, specular_disabled;
uniform sampler2D tex : source_color, filter_nearest, repeat_disable;
uniform vec2 player_xz;
uniform vec4 sapling_tint : source_color = vec4(0.94, 0.93, 0.94, 1.0);
varying vec3 root;
varying vec3 point;
void vertex() {
	root = MODEL_MATRIX[3].xyz;
	point = (MODEL_MATRIX * vec4(VERTEX,1.0)).xyz;
}
void fragment() {
	// Only fade foliage between the camera and trainer, never a whole
	// species or the forest coming up behind them.
	vec2 delta = root.xz - player_xz;
	float hidden = point.y - (point.z - player_xz.y) * 0.86;
	if (delta.y > .33 && delta.y < 2.45 && abs(delta.x) < 1.12 &&
		abs(point.x - player_xz.x) < .47 && hidden > .32 && hidden < 1.82 &&
		mod(floor(FRAGCOORD.x)+2.0*floor(FRAGCOORD.y),7.0) > 2.4) {
		discard;
	}
	// The original sapling was drawn with the terrain material's tint.
	ALBEDO = texture(tex, UV).rgb * COLOR.rgb * (UV.x < .25 ? sapling_tint.rgb : vec3(1.0));
	ROUGHNESS = 1.0;
}
"""
	var foliage := ShaderMaterial.new()
	foliage.shader = _foliage_shader
	foliage.set_shader_parameter("tex", _forest_atlas)
	view.leaves = foliage
	view.set_meta("canonical_foliage", foliage)
	var bark := StandardMaterial3D.new()
	bark.albedo_texture = _forest_atlas
	bark.vertex_color_use_as_albedo = true
	bark.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	bark.roughness = 1.0
	bark.metallic_specular = 0.0
	bark.cull_mode = BaseMaterial3D.CULL_DISABLED
	view.set_meta("canonical_bark", bark)
	var sapling_bark := bark.duplicate() as StandardMaterial3D
	sapling_bark.albedo_color = Color(.94,.93,.94)
	view.set_meta("canonical_sapling_bark", sapling_bark)

# Read the exact sprite pixels. Extend leaf ink past the original
# silhouette, solely to wrap texture over the unseen back of the mesh.
# No lawn, water, or cutout pixels make it to either tree's crown.
static func _paint() -> Image:
	var source := TILES.get_image()
	if source.is_compressed(): source.decompress()
	source.convert(Image.FORMAT_RGBA8)
	var upper := OVERHANG.get_image()
	if upper.is_compressed(): upper.decompress()
	upper.convert(Image.FORMAT_RGBA8)
	var tex := Image.create(int(ATLAS_SIZE.x),int(ATLAS_SIZE.y),false,Image.FORMAT_RGBA8)
	tex.fill(LEAF_INKS[0])
	tex.blit_rect(source,_tile(15),Vector2i(0,0))
	tex.blend_rect(upper,_tile(15),Vector2i(0,0))
	tex.blit_rect(source,_tile(22),Vector2i(0,16))
	var original_sapling := tex.get_region(Rect2i(0,0,16,32))
	for i in 4:
		var tile := _tile([468,469,476,477][i])
		var at := Vector2i(24+i%2*16,(i>>1)*16)
		tex.blit_rect(source,tile,at)
		tex.blend_rect(upper,tile,at)
	var clean := tex.duplicate() as Image
	for r: Rect2i in [Rect2i(0,0,16,32), Rect2i(24,0,32,32)]:
		for y in 32:
			# Preserve the exact coloring wherever the sprite has leaves.
			for x in r.size.x:
				var p := Vector2i(r.position.x+x,y)
				if _is_leaf(tex.get_pixelv(p)): continue
				var ink: Color = LEAF_INKS[0]
				for dx in range(1, r.size.x):
					var found := false
					for side in [-1,1]:
						var seek := x + dx * int(side)
						if seek < 0 or seek >= r.size.x: continue
						var neighbor := clean.get_pixel(r.position.x + seek,y)
						if _is_leaf(neighbor):
							ink = neighbor
							found = true
							break
					if found: break
				tex.set_pixelv(p,ink)
	# The old Route 104 mesh samples these unaltered sprite patches,
	# including the dark bark and one bit of foliage at the trunk joint.
	# Keep this original paint on the left; the broad UVs stay untouched.
	for rect: Rect2i in [Rect2i(4,4,8,5),Rect2i(4,19,8,11)]:
		tex.blit_rect(original_sapling,rect,rect.position)
	for i in BARK_INKS.size():
		tex.fill_rect(Rect2i(2+i*4,34,4,4),BARK_INKS[i])
	tex.fill_rect(Rect2i(10,34,4,4),BARK_INKS[0].lerp(BARK_INKS[1],.53))
	for i in LEAF_INKS.size():
		tex.fill_rect(Rect2i(24+i*4,34,4,4),LEAF_INKS[i])
	# Tiny neutral grey-brown grain cut into the ridges, using only the
	# source bark's two endpoints and their near tones.
	for row in 6:
		for c in 20:
			var vein := sin(c*3.4 + .45*sin(row*.9+c*.47))
			var knots := .063 * cos(row*2.9+c*1.3)
			tex.set_pixel(40+c,33+row,BARK_INKS[0].lerp(BARK_INKS[1],clampf(.52+.44*vein+knots,0,1)))
	return tex

static func _tile(id: int) -> Rect2i:
	return Rect2i(id % 16 * 16, (id >> 4) * 16, 16,16)

static func _is_leaf(c: Color) -> bool:
	# Integer color comparison via row-local exact palette.
	return c.a>.98 and c.to_html(false) in ["395200","398b31","83c562","b4ff83"]

static func pose(cell: Vector2i, species: int) -> Transform3D:
	var seed := hash(cell)
	if species == SMALL:
		# Preserve the original three-tier silhouette and stable yaw.
		var squat := Basis.from_scale(Vector3(1,1.0+.08*sin(seed),1)).rotated(Vector3.UP,seed*.018)
		return Transform3D(squat,Vector3(cell.x+.5,0,cell.y+.5))
	var sway := .95 + .065*cos(seed*.71)
	var scale := Basis.from_scale(Vector3(sway,.966 + .064*sin(seed*.37),sway))
	var angle := .15*sin(seed*.71)
	var origin := Vector3(cell.x+1,0,cell.y+1.13)
	return Transform3D(scale.rotated(Vector3.UP,angle),origin)

static func _build_rows(view: CanvasLayer, cells: Array, species: int, label: String,
		cast: bool, distant := false, medium := false) -> void:
	if cells.is_empty(): return
	var multimesh_poses: Array[Transform3D] = []
	for cell: Vector2i in cells:
		multimesh_poses.append(pose(cell,species))
	var shadow := GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED if cast else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var cache_key := species
	if not _mesh_pairs.has(cache_key):
		_mesh_pairs[cache_key] = [crown(species,distant,medium), trunk(species,distant or medium)]
	var meshes: Array = _mesh_pairs[cache_key]
	view._batch(meshes[0],multimesh_poses,view.get_meta("canonical_foliage"),shadow)
	view.terrain.get_child(-1).name = label
	var bark_key := "canonical_sapling_bark" if species == SMALL else "canonical_bark"
	view._batch(meshes[1],multimesh_poses,view.get_meta(bark_key),shadow)
	view.terrain.get_child(-1).name = label + "Trunks"

# The approved short, dense canopy preserves the old Route 104 tree:
# three low tiers, ten staggered wedges per tier, and original face tints.
# It is much lighter than the former thin tree; use the same mesh in the
# nonplayable border without generating different geometry or shadows.
static func crown(species: int, _distant := false, _medium := false) -> ArrayMesh:
	if species == BROAD:
		return (load(BROAD_PATH) as Script).crown()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for tier in 3:
		var radius := .54 - tier * .047
		var h := .28 + tier * .31
		for i in 10:
			var angle := (i + tier * .5) * TAU / 10
			var out := Vector3(sin(angle),0,cos(angle))
			var across := out.rotated(Vector3.UP,PI/2) * .32 * radius
			var root := Vector3.UP * (h + .50)
			var shoulder := out * (radius * .76) + Vector3.UP * (h + .22)
			var end := out * radius + Vector3.UP * h
			var tint := Color(.69,.83,.80).lightened(.12*tier)
			_sapling_face(st,Rect2(4+i%4,4,4,4),root,root,shoulder+across,shoulder-across,tint)
			_sapling_face(st,Rect2(4,19,6,5),shoulder-across,shoulder+across,end,end,tint.darkened(.08))
	st.generate_normals()
	st.index()
	return st.commit()

static func trunk(species: int, _distant := false) -> ArrayMesh:
	if species == BROAD:
		return (load(BROAD_PATH) as Script).trunk()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Same little box and face/side UVs as the original _hedges.
	var size := Vector3(.28,.37,.26)
	var a := Vector3(0,.18,0)-size*.5
	var b := a+Vector3.RIGHT*size.x
	var c := b+Vector3.BACK*size.z
	var d := a+Vector3.BACK*size.z
	var h := Vector3.UP*size.y
	var edge := Rect2(6,26,1,1)
	_sapling_face(st,Rect2(5,25,6,4),d+h,c+h,c,d)
	_sapling_face(st,edge,a+h,b+h,c+h,d+h)
	_sapling_face(st,edge,b+h,a+h,a,b)
	_sapling_face(st,edge,a+h,d+h,d,a,Color(.7,.75,.86))
	_sapling_face(st,edge,c+h,b+h,b,c,Color(.7,.75,.86))
	_sapling_face(st,edge,d,c,b,a)
	st.generate_normals()
	st.index()
	return st.commit()

static func _sapling_face(st: SurfaceTool, rect: Rect2, a: Vector3,b: Vector3,c: Vector3,d: Vector3,
		tint := Color.WHITE) -> void:
	var points := [a,b,c,d]
	var uv := [rect.position,Vector2(rect.end.x,rect.position.y),rect.end,Vector2(rect.position.x,rect.end.y)]
	st.set_color(tint)
	for i in [0,1,2,0,2,3]:
		st.set_uv(uv[i]/ATLAS_SIZE)
		st.add_vertex(points[i])
