extends "res://scenes/story/early_route.gd"
## Verdanturf to Mauville: raised flower beds and fences, shallow rainwater,
## two deep ponds, and the red-tiled Day Care. No changes to DataMap logic.
const CanonicalForest := preload("res://scenes/story/verdanturf_forest.gd")
const DAYCARE_ANCHOR := Vector2i(50, 2)
const SMALL_TREES := [22, 23, 64, 198, 199]
const STEEL_RAIL := [312, 314, 320, 322, 328, 329, 330]
const WOOD_RAIL := [648, 656, 657, 698]
const FLOWERS := [520, 522, 523, 524, 525, 526, 527, 529, 531, 533, 535]
const HILL := [104, 105, 106, 112, 113, 114, 115, 116, 117, 120, 121, 122, 123, 124, 125]
const HILL_CREST := Rect2i(33,1,3,2)
const HILL_LOWER := 1.03
const HILL_UPPER := 2.18
const HILL_ROUNDED_CORNERS := [Vector2i(35,4), Vector2i(37,3)]
const HILL_CORNER_RADIUS := .24
const HILL_CORNER_STEPS := 6
const HILL_FACE_BANDS := [0.0,.095,.253,.414,.586,.744,.91,1.0]
const HILL_FACE_RECESS := [0.0,0.0,.029,.077,.038,.055,.021,0.0]
const HILL_FACE_SHADE := [.85,.931,.887,.954,.885,.979,1.0]
const YELLOW_PATH := [280, 281, 282, 288, 289, 290, 296, 297, 298, 632, 633]
const SOIL := [275, 276, 277, 331, 332, 333]
var _roof_anchor: Vector2
static var _pool_shader: Shader

func _prepare_art() -> void:
	super()
	# 37 combines the leading leaf of a tree with an encounter cell.
	# Keep the encounter tuft, but leave its feet on the same lawn.
	for cell in grass_cells:
		art.fill_rect(Rect2i(cell * 16, Vector2i(16,16)), Color.TRANSPARENT)
	# Short meadow grass uses the plain lawn's light colors. Unkey the
	# original pair here so the thumbnail texture has no transparent gaps.
	var atlas := town.ground.tile_set.get_source(0) as TileSetAtlasSource
	var raw := atlas.texture.get_image()
	if raw.is_compressed(): raw.decompress()
	raw.convert(Image.FORMAT_RGBA8)
	for y in map_height:
		for x in map_width:
			var t := int(town.map_data.grid[y][x].metatile_id)
			if t in [516,517]:
				art.blit_rect(raw,Rect2i(t%16*16,(t>>4)*16,16,16),Vector2i(x,y)*16)
	_roof_anchor = Vector2(DAYCARE_ANCHOR * 16)

func _padded_rows() -> Vector2i:
	return Vector2i(-20, map_height + 14)

func _columns(_y: int) -> Vector2i:
	return Vector2i(0, map_width)

func _collect_trees() -> void:
	# 498/499 are lower boughs touching another row of trees; a pair of
	# upper tiles uniquely identifies the real trunk in this tileset.
	trees.clear()
	shadows.clear()
	var g: Array = town.map_data.grid
	for y in map_height:
		for x in map_width - 1:
			if TREE_TOP_LEFT.has(int(g[y][x].metatile_id)) and TREE_TOP_RIGHT.has(int(g[y][x+1].metatile_id)):
				trees.append(Vector2i(x,y))
	# The south has a wall of small trees; the north has open field above
	# Day Care. Avoid filling that real field with the border forest.
	for y in range(-20, 0, 2):
		for x in range(12, map_width, 2):
			if x >= 32 and y >= -6:
				continue
			trees.append(Vector2i(x,y))
	for root in trees:
		for i in 2:
			for j in 2:
				shadows[root+Vector2i(i,j)] = root

func _build_environment() -> void:
	var hill := {}
	var lake := {}
	var shallows: Array[Vector2i] = []
	var saplings: Array[Vector2i] = []
	var sapling_border: Array[Vector2i] = []
	var bloom: Array[Vector2i] = []
	var fence: Array[Vector2i] = []
	var pasture: Array[Vector2i] = []
	var rows := _padded_rows()
	var footprint := Rect2i(DAYCARE_ANCHOR, Vector2i(4,4))
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for y in range(rows.x, rows.y):
		# Route 116 already owns the rocky corner at its x100..111,
		# directly above the first 12 columns of our real route.
		for x in range(12 if y < 0 else 0, map_width):
			var p := Vector2i(x,y)
			var inside := 0 <= y and y < map_height
			var cell: Dictionary = town.map_data.grid[y][x] if inside else {}
			var t := int(cell.get("metatile_id", 1))
			var ground := Rect2(art_margin_x, 0, 16,16)
			if cell.get("behavior_name") == "MB_POND_WATER":
				lake[p] = t
				continue
			if t in SMALL_TREES or not inside and y >= map_height:
				if inside:
					saplings.append(p)
				else:
					sapling_border.append(p)
				ground = Rect2(art_margin_x,64,32,32)
			elif shadows.has(p):
				ground.position = Vector2(art_margin_x,64) + Vector2(p-shadows[p])*16
			elif cell.get("behavior_name") == "MB_SHORT_GRASS":
				ground = Rect2(p*16,Vector2(16,16))
			var v := Vector3(x,-.01,y)
			_patch(ground.grow(-.31),v,v+Vector3.RIGHT,v+Vector3(1,0,1),v+Vector3.BACK,Color(.83,.88,.89))
			if not inside or footprint.has_point(p):
				continue
			if HILL.has(t):
				hill[p] = t
			elif STEEL_RAIL.has(t):
				fence.append(p)
			elif WOOD_RAIL.has(t):
				pasture.append(p)
			elif FLOWERS.has(t):
				bloom.append(p)
			elif t == 3:
				_sign(x,y)
			elif cell.get("behavior_name") == "MB_PUDDLE":
				shallows.append(p)
			elif t in YELLOW_PATH or t in SOIL:
				# 632/633 contain the top four pixels of the next tree row.
				var uv: Vector2 = _sources[289] if t in [632,633] else Vector2(p)*16
				_strip(Rect2(uv,Vector2(16,16)).grow(-.08),x,1,Vector2(0,y),Vector2(0,y+1))
	_finish().name = "Trail"
	_water_mesh(self, lake, _sources, false)
	_rain_pool(shallows)
	_hill(hill)
	CanonicalForest.build_small(self,saplings,sapling_border,"Saplings","SaplingBorder")
	_flowers(bloom)
	_boundaries(fence, pasture)
	_daycare()
	_grass_field()
	CanonicalForest.build_broad(self,trees,"Route117Broadleaf")

func _hill(hill: Dictionary) -> void:
	# The source draws a raised crest above a continuous, L-shaped
	# shoulder. The crest's back-edge pixels at z=0 are drawn scenery,
	# not additional solid terrain cells. Use only the 22 hill tiles.
	var levels := {}
	for cell: Vector2i in hill:
		levels[cell] = HILL_UPPER if HILL_CREST.has_point(cell) else HILL_LOWER
	var cap := Rect2(_sources[113],Vector2(16,16)).grow(-.15)
	var sides: Array[Vector2i] = [Vector2i.UP,Vector2i.RIGHT,Vector2i.DOWN,Vector2i.LEFT]
	var corners: Array[Vector2i] = [Vector2i.ZERO,Vector2i.RIGHT,Vector2i.ONE,Vector2i.DOWN]
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_smooth_group(-1)
	for cell: Vector2i in levels:
		var y: float = levels[cell]
		var a := Vector3(cell.x,y,cell.y)
		var top_tone := Color(.946,.943,.951) if y==HILL_UPPER else Color(.886,.872,.879)
		var arc := PackedVector2Array()
		if HILL_ROUNDED_CORNERS.has(cell) and not levels.has(cell+Vector2i.RIGHT) and not levels.has(cell+Vector2i.DOWN):
			arc = _hill_corner_arc(cell)
			_hill_rounded_cap(cell,y,cap,arc,top_tone)
			_hill_rounded_wall(arc,y)
		else:
			_patch(cap,a,a+Vector3.RIGHT,a+Vector3(1,0,1),a+Vector3.BACK,top_tone)
		for i in 4:
			var neighbor: float = levels.get(cell+sides[i],0.0)
			if neighbor >= y:
				continue
			var from := Vector2(cell + corners[(i+1)%4])
			var to := Vector2(cell + corners[i])
			var tile := int(hill[cell])
			var ink := 121
			if i == 3:
				ink = 112
			elif i == 1:
				ink = 124
			elif tile in [123,124,125]:
				ink = tile
			elif y==HILL_UPPER and i==2:
				ink = 124
			var source := Rect2(_sources[ink],Vector2(16,16)).grow(-.15)
			if not arc.is_empty():
				if i==1:
					from = arc[0]
					source.position.x += source.size.x*HILL_CORNER_RADIUS
					source.size.x *= 1.0-HILL_CORNER_RADIUS
				elif i==2:
					to = arc[-1]
					source.size.x *= 1.0-HILL_CORNER_RADIUS
			_hill_face(from,to,sides[i],neighbor,y,source)
	_finish().name = "Bluffs"

func _hill_corner_arc(cell: Vector2i) -> PackedVector2Array:
	# A tangent quarter-arc carved entirely inside the two selected
	# blocked cells. Both straight edges retain their authored axes.
	var center := Vector2(cell)+Vector2.ONE*(1.0-HILL_CORNER_RADIUS)
	var arc := PackedVector2Array()
	for i in HILL_CORNER_STEPS+1:
		var angle := (PI*.5)*float(i)/float(HILL_CORNER_STEPS)
		arc.append(center+Vector2(cos(angle),sin(angle))*HILL_CORNER_RADIUS)
	return arc

func _hill_rounded_cap(cell: Vector2i,height: float,artwork: Rect2,arc: PackedVector2Array,tint: Color) -> void:
	var origin := Vector2(cell)
	var perimeter := PackedVector2Array([origin,origin+Vector2.RIGHT])
	perimeter.append_array(arc)
	perimeter.append(origin+Vector2.DOWN)
	surface.set_color(tint)
	for i in range(1,perimeter.size()-1):
		for vertex in [perimeter[0],perimeter[i],perimeter[i+1]]:
			var uv: Vector2 = artwork.position+(vertex-origin)*artwork.size
			surface.set_uv(uv/Vector2(art.get_size()))
			surface.add_vertex(Vector3(vertex.x,height,vertex.y))

func _hill_rounded_wall(arc: PackedVector2Array,height: float) -> void:
	# Follow the cap exactly while carrying the existing face strata and
	# the cut-off front/right atlas texels through the small turn.
	var front := Rect2(_sources[121],Vector2(16,16)).grow(-.15)
	var right := Rect2(_sources[124],Vector2(16,16)).grow(-.15)
	var center := Vector2(arc[-1].x,arc[0].y)
	for i in HILL_CORNER_STEPS:
		var a := arc[HILL_CORNER_STEPS-i]
		var b := arc[HILL_CORNER_STEPS-i-1]
		var t0 := float(i)/float(HILL_CORNER_STEPS)
		var t1 := float(i+1)/float(HILL_CORNER_STEPS)
		var use_front := t0<.5
		var artwork := front if use_front else right
		var u0 := 1.0-HILL_CORNER_RADIUS+HILL_CORNER_RADIUS*t0*2.0 if use_front else HILL_CORNER_RADIUS*(t0*2.0-1.0)
		var u1 := u0+HILL_CORNER_RADIUS*2.0/float(HILL_CORNER_STEPS)
		for j in range(HILL_FACE_BANDS.size()-1):
			var lo: float = HILL_FACE_BANDS[j]
			var hi: float = HILL_FACE_BANDS[j+1]
			var lower: float = HILL_FACE_RECESS[j]
			var upper: float = HILL_FACE_RECESS[j+1]
			var n0 := (a-center).normalized()*.32*sin(PI*t0)
			var n1 := (b-center).normalized()*.32*sin(PI*t1)
			var p := a-n0*lower
			var q := b-n1*lower
			var r := b-n1*upper
			var s := a-n0*upper
			var uv := Rect2(artwork.position+Vector2(u0,1.0-hi)*artwork.size,
				Vector2(u1-u0,hi-lo)*artwork.size)
			var shade: float = HILL_FACE_SHADE[j]
			_patch(uv,Vector3(s.x,height*hi,s.y),Vector3(r.x,height*hi,r.y),
				Vector3(q.x,height*lo,q.y),Vector3(p.x,height*lo,p.y),Color(shade,shade,shade))

func _hill_face(a: Vector2,b: Vector2,normal: Vector2i,lo: float,hi: float,artwork: Rect2) -> void:
	# Actual shallow folds on the exposed face. The top and bottom
	# lines and both cell ends stay exact, like the Verdanturf cliff.
	# Give the exposed surface relief without curling the entire slope.
	var u := Vector3(a.x,lo,a.y)
	var along := Vector3(b.x-a.x,0,b.y-a.y)
	var outward := Vector3(normal.x,0,normal.y)
	var h := hi-lo
	var cuts := [0.0,.135,.338,.571,.80,1.0]
	var inset := [0.0,.68,1.0,.88,.51,0.0]
	for i in range(cuts.size()-1):
		var begin: float = cuts[i]
		var stop: float = cuts[i+1]
		var p0 := u+along*begin
		var p1 := u+along*stop
		for j in range(HILL_FACE_BANDS.size()-1):
			var lower: float = HILL_FACE_BANDS[j]
			var higher: float = HILL_FACE_BANDS[j+1]
			var off0 := float(HILL_FACE_RECESS[j])*outward
			var off1 := float(HILL_FACE_RECESS[j+1])*outward
			var p := p0+Vector3.UP*(h*lower)-off0*float(inset[i])
			var q := p1+Vector3.UP*(h*lower)-off0*float(inset[i+1])
			var r := p1+Vector3.UP*(h*higher)-off1*float(inset[i+1])
			var s := p0+Vector3.UP*(h*higher)-off1*float(inset[i])
			var coord := artwork.position + Vector2(begin,1.0-higher)*artwork.size
			var uv := Rect2(coord, Vector2(stop-begin,higher-lower)*artwork.size)
			var shade: float = HILL_FACE_SHADE[j]
			shade += .024*sin(a.x*1.3+a.y*2.0+i*1.71)
			_patch(uv,s,r,q,p,Color(shade,shade,shade))


func _rain_pool(cells: Array[Vector2i]) -> void:
	# Unlike the ponds this is a walkable film of water. Project the
	# original irregular blue silhouette, not the full collision box.
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for c in cells:
		var src := Vector2(c) * 16
		_strip(Rect2(src,Vector2(16,16)).grow(-.065),c.x,1,Vector2(.004,c.y),Vector2(.004,c.y+1))
	var pool := _finish()
	pool.name = "ShallowWater"
	pool.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if _pool_shader == null:
		_pool_shader = Shader.new()
		_pool_shader.code = """
shader_type spatial;
render_mode cull_disabled, specular_disabled;
uniform sampler2D atlas : source_color, filter_nearest;
varying vec2 pos;
void vertex() { pos = VERTEX.xz; }
void fragment() {
	vec4 c = texture(atlas, UV);
	if (c.a < 0.5) discard;
	float blue = smoothstep(0.1, 0.38, c.b-c.r);
	vec2 p = floor(pos * 16.0) / 16.0;
	float ripple = sin(5.8 * p.y + 1.8 * p.x + TIME * 2.4) * sin(2.3 * p.x + TIME * 0.6);
	ALBEDO = mix(c.rgb, c.rgb * vec3(0.74,0.92,0.95) + vec3(0.18,0.24,0.23)*smoothstep(0.80,0.98,ripple), blue);
}
"""
	var paint := ShaderMaterial.new()
	paint.shader = _pool_shader
	paint.set_shader_parameter("atlas", material.albedo_texture)
	pool.material_override = paint

func _flowers(cells: Array[Vector2i]) -> void:
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for cell in cells:
		var src := Vector2(cell) * 16
		# Leaves are two actual sloping planes, blooms protrude on their
		# own stems. Sample the yellow/pink and white/blue petals in each
		# specific source tile instead of applying one generic plant.
		var stem := Rect2(src+Vector2(8.3,10.2),Vector2(.66,.66))
		for dx: float in [-.165,.18]:
			var x := cell.x + .51 + dx
			var top := .55 if dx < 0 else .46
			var z := cell.y + (.37 if dx < 0 else .56)
			_block(Vector3(x,top*.42,z),Vector3(.042,top*.86,.042),stem,stem)
			var core := Rect2(src+Vector2(4.2 if dx<0 else 11.2,3.2 if dx<0 else 4.6),Vector2(.68,.68))
			var petal := Rect2(src+Vector2(3.2 if dx<0 else 10.2,2.3 if dx<0 else 5.2),Vector2(.68,.68))
			_block(Vector3(x,top,z),Vector3(.118,.076,.118),core,petal)
			for side: int in range(4):
				var p := Vector3(x,top,z)
				var d := Vector3.RIGHT.rotated(Vector3.UP,side*PI/2)
				var s := Vector3.UP.cross(d)*.058
				_patch(petal,p-s,p+s,p+d*.168+s+Vector3.UP*.038,p+d*.168-s+Vector3.UP*.038)
		for h: float in [.13,.24]:
			for i in 3:
				var d := Vector3.RIGHT.rotated(Vector3.UP,(i+h)*TAU/3)
				var u := d.rotated(Vector3.UP,PI/2)*.095
				var a := Vector3(cell.x+.5,h,cell.y+.48)
				var b := a+d*.14+Vector3.UP*.085
				var c := a+d*.28
				_patch(Rect2(src+Vector2(6.2,12.4),Vector2(2.5,2.5)),a,b-u,c,b)
				_patch(Rect2(src+Vector2(5.2,10.4),Vector2(2.5,2.5)),a,b,c,b+u)
	_finish().name = "FlowerGardens"

func _boundaries(fence: Array[Vector2i], pasture: Array[Vector2i]) -> void:
	var metal: Vector2 = _sources[329]
	var grain: Vector2 = _sources[657]
	var lead := Rect2(metal+Vector2(2.2,8.2),Vector2(.6,.6))
	var cap := Rect2(metal+Vector2(2.2,4.2),Vector2(.6,.6))
	var shade := Rect2(metal+Vector2(2.2,15.2),Vector2(.6,.6))
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for cell in fence:
		var tile := int(town.map_data.grid[cell.y][cell.x].metatile_id)
		var base := Vector3(cell.x+.5,0,cell.y+.57)
		var side := tile in [312,320,328,314,322,330]
		if side:
			base.x = float(cell.x) + (.21 if tile in [312,320,328] else .79)
			_rail_cell(base,Vector3.BACK, tile in [320,322], lead, cap, shade)
		if tile not in [320,322]:
			var trim := .32 if side else 0.0
			base.x = cell.x+.5+trim*(1 if tile in [312,328] else -1)
			_rail_cell(base,Vector3.RIGHT,not side,lead,cap,shade)
	_finish().name = "FlowerGardenRails"
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var bark := Rect2(grain+Vector2(1.2,8.2),Vector2(5.6,6.5))
	var bark_edge := Rect2(grain+Vector2(2.2,12.2),Vector2(1.6,2.5))
	var oak := Rect2(grain+Vector2(2.4,4.2),Vector2(3.2,2.5))
	for cell in pasture:
		var tile := int(town.map_data.grid[cell.y][cell.x].metatile_id)
		for offset: float in [-.24,.24]:
			var m := Vector3(cell.x+.5+offset,0,cell.y+.62)
			if tile in [648,698]:
				m = Vector3(cell.x+.22,0,cell.y+.5+offset)
			var high := .62 + .08*sin(8*m.x+3*m.z)
			_block(m+Vector3.UP*high*.46,Vector3(.21,high*.92,.24),bark,bark_edge)
			_block(m+Vector3.UP*high*.94,Vector3(.19,.10,.21),oak,oak)
	_finish().name = "PastureFence"

func _rail_cell(base: Vector3, axis: Vector3, full: bool, lead: Rect2, cap: Rect2, shade: Rect2) -> void:
	var length := .99 if full else .42
	var size := Vector3(.10,.10,.10)+axis*(length-.1)
	for up: float in [.22,.48]:
		_block(base+Vector3.UP*up,size,lead,cap)
	for dx: float in [-.25,.25] if full else [0.0]:
		var p := base+axis*dx
		_block(p+Vector3.UP*.26,Vector3(.133,.52,.133),lead,shade)
		_block(p+Vector3.UP*.535,Vector3(.165,.07,.165),cap,lead)

func _house_uv(x: float, y: float, w := 1.0, h := 1.0) -> Rect2:
	return Rect2(_roof_anchor+Vector2(x+.08,y+.08),Vector2(w-.16,h-.16))

func _daycare() -> void:
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var wall := _house_uv(7,53,4,10)
	var beam := _house_uv(12,42)
	var timber := _house_uv(7,44)
	var shadow := _house_uv(23,38)
	var red := _house_uv(7,18)
	var terracotta := _house_uv(14,6)
	var rib := _house_uv(4,2)
	var ink := _house_uv(34,61)
	var front := 2.84
	_block(Vector3(2,.975,1.52),Vector3(3.72,1.95,2.64),_house_uv(2,37,60,27),wall)
	for x: float in [.19,.61,3.4,3.81]:
		_block(Vector3(x,.89,front),Vector3(.115,1.78,.15),timber,wall)
		_block(Vector3(x,.065,front+.025),Vector3(.155,.13,.17),beam,beam)
	for x: float in [.155,3.845]:
		for z: float in [.24,1.52,2.76]:
			_block(Vector3(x,.94,z),Vector3(.10,1.88,.137),timber,beam)
		_block(Vector3(x,.26,1.52),Vector3(.05,.105,2.55),beam,beam)
	_block(Vector3(1.5,.665,front+.067),Vector3(.88,1.33,.17),_house_uv(17,44,14,20),shadow)
	_block(Vector3(1.5,.048,2.98),Vector3(.91,.096,.22),beam,beam)
	_block(Vector3(2.5,1.075,front+.05),Vector3(.89,1.03,.10),_house_uv(33,38,14,16),shadow)
	_block(Vector3(2.5,.553,front+.105),Vector3(.96,.06,.20),timber,beam)
	_block(Vector3(2.5,1.075,front+.113),Vector3(.066,.96,.058),ink,ink)
	_block(Vector3(2.5,1.075,front+.118),Vector3(.846,.056,.064),ink,ink)
	_block(Vector3(2,1.858,1.57),Vector3(3.99,.19,2.96),_house_uv(2,34,60,3),shadow)
	# Deep front pitch, short rear pitch, and masonry gable close all
	# sides. The salmon courses at the crown lap the red lower pans.
	var crest := Vector2(3.33,.96)
	for z: float in [.09,3.06]:
		var edge := Vector2(1.95,z)
		_strip(red,0,4,crest,edge)
		for x: float in [.038,3.962]:
			_patch(wall,Vector3(x,crest.x,crest.y),Vector3(x,edge.x,z),
				Vector3(x,1.91,z),Vector3(x,1.91,crest.y))
		for row in 8:
			var hi := row < 3
			var a := crest.lerp(edge,float(row)/8)
			var b := crest.lerp(edge,float(row+1)/8)
			for column in 8:
				var x := column*.5
				var p := Vector3(x,a.x+.023,a.y)
				var q := Vector3(x,b.x+.083,b.y+signf(z-crest.y)*.035)
				var profile := [Vector2(0,.018),Vector2(.084,.073),Vector2(.153,.067),
					Vector2(.243,.012),Vector2(.37,.003),Vector2(.5,.018)]
				for i in 5:
					var l: Vector2 = profile[i]
					var r: Vector2 = profile[i+1]
					var u := Vector3(l.x,l.y,0)
					var v := Vector3(r.x,r.y,0)
					_patch((rib if i<2 else terracotta) if hi else (terracotta if i<2 else red),p+u,p+v,q+v,q+u)
					_patch(terracotta if hi else shadow,q+u,q+v,q+v-Vector3.UP*.051,q+u-Vector3.UP*.051)
	_block(Vector3(2,3.37,.96),Vector3(4.035,.15,.17),_house_uv(1,0,62,3),rib)
	var join := crest.lerp(Vector2(1.95,3.06),3.0/8.0)
	_block(Vector3(2,join.x+.11,join.y),Vector3(4.04,.116,.13),_house_uv(1,12,62,2),rib)
	var house := _finish()
	house.name = "Daycare"
	house.position = Vector3(DAYCARE_ANCHOR.x,0,DAYCARE_ANCHOR.y+1)
	occluders[house] = Rect2(49.8,.8,4.4,2.42)

