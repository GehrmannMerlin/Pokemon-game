extends RefCounted
## Two closed tree meshes built from the General tileset sprites.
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
	if cells.size() <= 46:
		_build_rows(view, cells, species, label, cast, distant, medium)
		return
	var chunks := {}
	for cell: Vector2i in cells:
		var chunk := Vector2i(floori(cell.x / 7.0),floori(cell.y / 7.0))
		if not chunks.has(chunk): chunks[chunk] = []
		chunks[chunk].append(cell)
	var part := 0
	for key: Vector2i in chunks:
		var name := label if part == 0 else "%s_%d" % [label,part]
		_build_rows(view,chunks[key],species,name,cast,distant,medium)
		part += 1

static func build_broad(view: CanvasLayer, pairs: Array, label: String) -> void:
	if not view.has_meta("canonical_foliage"):
		_setup(view)
	_build_rows(view, pairs, BROAD, label, true)

static func _setup(view: CanvasLayer) -> void:
	var texture := ImageTexture.create_from_image(_paint())
	var foliage := ShaderMaterial.new()
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
render_mode cull_disabled, specular_disabled;
uniform sampler2D tex : source_color, filter_nearest, repeat_disable;
uniform vec2 player_xz;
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
	ALBEDO = texture(tex, UV).rgb * COLOR.rgb;
	ROUGHNESS = 1.0;
}
"""
	foliage.shader = shader
	foliage.set_shader_parameter("tex", texture)
	view.leaves = foliage
	view.set_meta("canonical_foliage", foliage)
	var bark := StandardMaterial3D.new()
	bark.albedo_texture = texture
	bark.vertex_color_use_as_albedo = true
	bark.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	bark.roughness = 1.0
	bark.metallic_specular = 0.0
	bark.cull_mode = BaseMaterial3D.CULL_DISABLED
	view.set_meta("canonical_bark", bark)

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
	var sway := .95 + .065*cos(seed*.71)
	var scale := Basis.from_scale(Vector3(sway,.966 + .064*sin(seed*.37),sway))
	var angle := .15*sin(seed*.71)
	var origin := Vector3(cell.x+.5,0,cell.y+.55) if species == SMALL else Vector3(cell.x+1,0,cell.y+1.13)
	return Transform3D(scale.rotated(Vector3.UP,angle),origin)

static func _build_rows(view: CanvasLayer, cells: Array, species: int, label: String,
		cast: bool, distant := false, medium := false) -> void:
	if cells.is_empty(): return
	var multimesh_poses: Array[Transform3D] = []
	for cell: Vector2i in cells:
		multimesh_poses.append(pose(cell,species))
	var shadow := GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED if cast else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var cache_key := "canonical_meshes_%d_%d_%d" % [species,int(distant),int(medium)]
	if not view.has_meta(cache_key):
		view.set_meta(cache_key,[crown(species,distant,medium),trunk(species,distant or medium)])
	var meshes: Array = view.get_meta(cache_key)
	view._batch(meshes[0],multimesh_poses,view.get_meta("canonical_foliage"),shadow)
	view.terrain.get_child(-1).name = label
	view._batch(meshes[1],multimesh_poses,view.get_meta("canonical_bark"),shadow)
	view.terrain.get_child(-1).name = label + "Trunks"

# The exact one-cell sprite reads as a narrow leader over three
# layered whorls. Keep the branches separate with gaps and yawed fans.
# Each fan is a group of independently folded solid leaf shapes.
const WHORLS := [
	Vector3(.564,.354,.002), Vector3(.910,.256,.64), Vector3(1.153,.186,.129)
]
const LEAF_UV := [Vector2(25.5,35.5),Vector2(29.5,35.5),Vector2(33.5,35.5),Vector2(37.5,35.5)]

static func crown(species: int, distant := false, medium := false) -> ArrayMesh:
	if species == BROAD:
		return (load(BROAD_PATH) as Script).crown()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	# Camera-side relief has the exact full model outline; omit only
	# the undersides of the decorative medium tier's leaves.
	if medium:
		st.set_meta("apron_medium",true)
	for layer in WHORLS.size():
		for index in _branch_count(layer):
			var forms := _branch_forms(layer,index)
			var out: Vector3 = forms[0]
			var tip: Vector3 = forms[3]
			var width := .058 + .007 * (2-layer)
			var length := .169 + .015 * (2-layer)
			var a: Vector3 = forms[1]
			var b: Vector3 = forms[2]
			# The central heart is made of staggered overlapping clumps,
			# not a reintroduced spherical shell. Short shade folds under
			# each tip cover the stems like the solid original 15/22 tiles.
			_tuft(st, a + out*.014 + Vector3.UP*.265, out, length*1.88, width*1.64, -.043,1)
			if layer==0:
				_tuft(st,b-out*.068-Vector3.UP*.123,out,length*.99,width*1.31,-.016,0)
			if not distant:
				_leaf(st,a + out*.018+Vector3.UP*.221,out.rotated(Vector3.UP,.41),length*1.32,width*1.38,.067,1,.87)
				_leaf(st,a + out*.049+Vector3.UP*.233,out.rotated(Vector3.UP,-.41),length*1.25,width*1.23,.122,2,.92)
			# Two lower sprigs point out and slightly down. The darker
			# undersides read separately from the horizontal leaves above.
			for side: float in [-1,1]:
				var dir := out.rotated(Vector3.UP, side * .52)
				var leaf_base := tip - out*.081 + Vector3.UP*(.002 + (side+.15)*.023)
				_leaf(st, leaf_base, dir, length*1.02, width*1.12, -.086, 1, .71)
			# Shorter alternating leaves on either side of the twig.
			for k in range(0 if distant else 2):
				for side: float in [-1,1]:
					var dir := out.rotated(Vector3.UP, side*(.58 if k==0 else 1.07))
					var leaf_base := tip - out*(.077+k*.082) + Vector3.UP*(.035+k*.051)
					var rise := .048 + .035*k + .009*sin(index*1.8+side)
					var size := length * (1.01 if k==0 else .88)
					var pigment := 2 if (index+layer+k+int(side))%4!=0 else 1
					_leaf(st,leaf_base,dir,size,width*.95,rise,pigment,.91)
			# Overlapping apex pairs pitch upward, varying crest
			# height. No one piece wraps the whole tree.
			var inner := tip-out*.132+Vector3.UP*.079
			_leaf(st, inner,out.rotated(Vector3.UP,-.32),length*.89,width*1.12,.116,2,.96)
			if not distant:
				_leaf(st, inner-Vector3.UP*.043,out.rotated(Vector3.UP,.39),length*.81,width,.168,2,1.0)
				_leaf(st, tip-out*.131+Vector3.UP*.008,out,length*1.03,width*1.05,-.023,1,.83)
	# Cluster the small, upward leader's newest leaves more tightly.
	var tips := 5 if distant else 7
	for i in tips:
		var d := Vector3.RIGHT.rotated(Vector3.UP,TAU*i/tips+.322)
		var h := 1.241 + .052 * sin(i*.917)
		_leaf(st, Vector3(.023,h,-.018)-d*.071,d,.187 - .028 * cos(i*.81),.056,.111,int(i%5==0)+2,.96)
	_leaf(st, Vector3(-.032,1.258,.009),Vector3.FORWARD,.109,.049,.211,3,1.0)
	st.generate_normals()
	st.index()
	return st.commit()

# One flattened branch mass sits inside each group of little leaf folds.
# It acts only as a closed volume behind them; no part spans the crown.
static func _tuft(st: SurfaceTool, base: Vector3, out: Vector3, length: float, half: float,
		rise: float, ink: int) -> void:
	var side := out.cross(Vector3.UP).normalized()
	var shape := [Vector2(0,0),Vector2(.21,.7),Vector2(.56,.99),Vector2(.86,.63),Vector2(1,.092),
		Vector2(.813,-.72),Vector2(.47,-.96),Vector2(.133,-.62)]
	var mid := base+out*(length*.44)
	var crest := mid+Vector3.UP*.098
	var shade := mid-Vector3.UP*.083
	var clipped := PackedVector3Array()
	for j in shape.size():
		var v: Vector2 = shape[j]
		clipped.append(base+out*(v.x*length)+side*(v.y*half)+Vector3.UP*(v.x*rise+sin(j*4.1)*.012))
	for j in shape.size():
		var k := (j+1)%shape.size()
		var bright := ink + int(j%3!=0)
		_tri(st,crest,clipped[j],clipped[k],LEAF_UV[bright],Color(.84,.86,.80))
		_tri(st,shade,clipped[k],clipped[j],LEAF_UV[ink],Color(.62,.65,.58))

# Compact pointed ovate leaf. Raised midrib and concave underside
# join on the actual closed perimeter, not a texture cutout or card.
static func _leaf(st: SurfaceTool, base: Vector3, direction: Vector3, length: float, half: float,
		rise: float, ink: int, light: float) -> void:
	var side := Vector3.UP.cross(direction).normalized()
	var q := base + direction * (length*.34) + Vector3.UP*(rise*.37)
	var r := base + direction * (length*.71) + Vector3.UP*(rise*.74)
	var end := base + direction * length + Vector3.UP*rise
	var outer := PackedVector3Array([base, q+side*half*.94, r+side*half*.79, end+side*half*.29, end-side*half*.31, r-side*half*.77, q-side*half*.91])
	var spine := base + direction * (.45*length) + Vector3.UP*(rise*.49+.047)
	var back := spine - Vector3.UP*.052
	for i in 7:
		var j := (i+1)%7
		var pigment := ink
		if i in [1,2] and ink >= 2:
			pigment = mini(3,ink+1)
		elif i in [4,5]:
			pigment = maxi(0,ink-1)
		var tint := Color.WHITE * light
		_tri(st,spine,outer[i],outer[j],LEAF_UV[pigment],tint)
		if not st.has_meta("apron_medium"):
			_tri(st,back,outer[j],outer[i],LEAF_UV[maxi(0,ink-1)],Color(.67,.72,.62))

static func _branch_count(layer: int) -> int:
	return [6,5,4][layer]

# These paths place both green leaf fans and the matching exposed branch.
# Twigs are tapered along bowed reaches, not an upright mechanical rack.
static func _branch_forms(layer: int, index: int) -> Array:
	var row: Vector3 = WHORLS[layer]
	var angle := TAU*index/_branch_count(layer)+row.z+.05*sin(index*3+layer*2)
	var outward := Vector3(cos(angle),0,sin(angle)*.85)
	var heel := Vector3(_lean(row.x).x, row.x-.244, _lean(row.x).z)
	var elbow := heel + outward*(row.y*.55)+Vector3.UP*.168
	var tip := heel+outward*(row.y+.018*sin(index*3.15))+Vector3.UP*(.227+.048*sin(index*1.81+layer))
	return [outward,heel,elbow,tip]

static func trunk(species: int, distant := false) -> ArrayMesh:
	if species == BROAD:
		return (load(BROAD_PATH) as Script).trunk()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	var axis := [
		[0.0,.184],[.056,.168],[.154,.123],[.265,.106],[.425,.098],
		[.585,.087],[.752,.077],[.923,.065],[1.056,.055],[1.187,.042],[1.348,.020]
	]
	var rings: Array[Vector3] = []
	var rads: Array[float] = []
	for pair: Array in axis:
		rings.append(_lean(float(pair[0])))
		rads.append(float(pair[1]))
	_wood_tube(st,rings,rads,8 if distant else 13,.21,true)
	# Flared roots lie taper-flat at the soil line. Each has two tight
	# grain-bearing ridges and an arched upper shoulder near the trunk.
	var roots := 4 if distant else 6
	for i in roots:
		var dir := Vector3.RIGHT.rotated(Vector3.UP,TAU*i/roots+.117*sin(i*2.5))
		var reach := .294+.024*sin(i*2.09)
		var bend := Vector3.UP.cross(dir)*(.038*sin(i*1.19+.82))
		_wood_tube(st,[dir*.086+Vector3.UP*.102,dir*.169+bend*.6+Vector3.UP*.058,
			dir*(reach-.067)+bend+Vector3.UP*.0255,dir*reach+bend+Vector3.UP*.012],
			[.068,.054,.031,.009],4 if distant else 6,.75+i*.47,false)
	for layer in range(0 if distant else WHORLS.size()):
		for i in _branch_count(layer):
			var forms := _branch_forms(layer,i)
			var a: Vector3 = forms[1]
			var b: Vector3 = forms[2]
			var c: Vector3 = forms[3]
			var radius := .044-.008*layer
			_wood_tube(st,[a,b,c],
				[radius,radius*.67,.010],6,.87+i*1.17,false)
			if layer == 0 and i%2 == 0:
				var d: Vector3 = forms[0]
				var twig := b+.15*d.rotated(Vector3.UP,.5 if layer%2==0 else -.5)+Vector3.UP*.094
				_wood_tube(st,[b,twig],[radius*.51,.008],5,.37+i,false)
	st.generate_normals()
	st.index()
	return st.commit()

static func _lean(y: float) -> Vector3:
	return Vector3(.029*sin(y*2.73)+.012*y,y,-.018*sin(y*2.1))

# Each profile ring is edged with ridged bark. Flatten only the root
# sole; the trunk and branches are staggered irregular closed tubes.
static func _wood_tube(st: SurfaceTool, axis: Array, sizes: Array, sides: int, phase: float, upright: bool) -> void:
	var before := PackedVector3Array()
	for j in axis.size():
		var center: Vector3 = axis[j]
		var radius := float(sizes[j])
		var lo: Vector3 = axis[maxi(0,j-1)]
		var hi: Vector3 = axis[mini(axis.size()-1,j+1)]
		var along := (hi-lo).normalized()
		var s := along.cross(Vector3.FORWARD).normalized()
		var v := along.cross(s).normalized()
		var row := PackedVector3Array()
		for i in sides:
			var angle := TAU*i/sides
			var relief := 1.0 + (.094 if upright else .071)*sin(i*2.93+j*.18+phase) + .038*cos(i*5.48+phase+j*.6)
			var p := center + (s*cos(angle) + v*sin(angle))*radius*relief
			row.append(Vector3(p.x,maxf(.005,p.y),p.z))
		for i in sides:
			var k := (i+1)%sides
			if j == 0 or j == axis.size()-1:
				var ink := Vector2(3.5 if j==0 else 11.5,35.5)
				_tri(st,row[k],row[i],center,ink,Color(.85,.86,.82))
			if before.is_empty(): continue
			var px := 40.5+float(posmod(i*3+roundi(phase*3),18))
			var py := 33.5 if j%2==0 else 36.5
			var c := .93+.07*sin(i*4.17+phase+j*.323)
			var tint := Color(c+.054,c,c*.94)
			_quad_wood(st,row[i],row[k],before[k],before[i],Vector2(px,py),Vector2(1.32,2.1),tint)
		before = row

static func _tri(st: SurfaceTool,a: Vector3,b: Vector3,c: Vector3,uv: Vector2,tint: Color) -> void:
	st.set_uv(uv/ATLAS_SIZE)
	st.set_color(tint)
	st.add_vertex(a)
	st.add_vertex(b)
	st.add_vertex(c)

static func _quad_wood(st: SurfaceTool,a: Vector3,b: Vector3,c: Vector3,d: Vector3,
		uv: Vector2,size: Vector2,tint: Color) -> void:
	var coords := [uv,uv+Vector2(size.x,0),uv+size,uv+Vector2(0,size.y)]
	var pts := [a,b,c,d]
	st.set_color(tint)
	for i in [0,1,2,0,2,3]:
		st.set_uv(Vector2(coords[i])/ATLAS_SIZE)
		st.add_vertex(pts[i])
