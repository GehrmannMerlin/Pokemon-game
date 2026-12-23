extends "res://scenes/story/early_route.gd"
## Route 111 south: original rows 96–139. The paths, stairs, doorway
## and breakable-rock entities stay registered in the GridActor grid.
## The plateau meshes only dress that grid, with real rock faces at the
## authored turns instead of moving its edges or adding 3D collision.
const Forest111 := preload("res://scenes/story/verdanturf_forest.gd")
# One painted face is 16 pixels high, like the width of a map cell.
const RISE := 1.02
const HOUSE := Rect2i(11,13,5,5)
const TRAINER_HILL := Rect2i(29,9,5,9)
const HILL_PORTAL := Vector2i(31,17)
const ROCK_ART := [104,105,106,107,108,109,112,113,114,115,116,117,120,121,122,
	123,124,125,128,129,130,136,137,138,144,145,146,147,148,
	155,156,190,191,225,540,541,543,549,587,610,611,802]
const SMALL_TREES := [22,23,198,199]
const METAL_FENCE := [312,314,320,322,328,329,330]
const TIMBER_FENCE := [640,642,648,650,657,689,697]
const PATHS := [256,257,258,264,265,266,273,274,280,281,282,288,289,290,296,297,
	298,464,465,466,473,474,480,481,482,537,538,539,542,545,546,550,555,557,
	584,585,586,592,593,600,601,602]
const DIRS := [Vector2i.UP,Vector2i.RIGHT,Vector2i.DOWN,Vector2i.LEFT]
const VERTS := [Vector2i.ZERO,Vector2i.RIGHT,Vector2i.ONE,Vector2i.DOWN]
# 112 includes the flat map's pale border. Use the uninterrupted
# sandstone face on west-facing slopes, where geometry supplies the rim.
const FACE_ART := [121,124,121,121]
const COURSES := [0.0,.11,.34,.59,.82,1.0]
# Horizontal run from lip to foot, in map cells.
const RUN := [0.0,.042,.076,.185,.216,.285]
const SHADE := [1.02,.92,.98,.91,.77]
const TURN_RADIUS := .42
const TURN_SEGMENTS := 6
const GATE_CELLS := [Vector2i(18,5),Vector2i(19,4)]
const INK := ["d5d5d5","a4a4ac","83838b","62627b","414a6a","eeee5a","bdb44a",
	"d5d541","d58bde","e6c5f6","94626a","accde6","ffffff","dee6ee","62c5b4",
	"4a9483","94decd","29315a","835a5a","bd948b","624152","deb4a4","316a5a",
	"9cd5ff","a4b4c5","ffc594","83c562","398b31","7b7b83","eed5cd"]
var _paints := {}
# Southern Route 111, local rows 25..41. Each run includes the painted
# front/side wall at its outside edge, just as the stair treads do.
# Vector3i(row, first column, last column), inclusive.
const GREEN_BEDS := [
	[Vector3i(27,18,20),Vector3i(28,17,20),Vector3i(29,17,20),
	Vector3i(30,17,20),Vector3i(31,17,19),
	Vector3i(29,24,25),Vector3i(30,25,27),Vector3i(31,27,29),
	Vector3i(32,29,31),Vector3i(33,29,31),Vector3i(34,29,32),
	Vector3i(35,29,32),Vector3i(36,29,32),Vector3i(37,29,34),
	Vector3i(38,30,34),Vector3i(39,32,35),Vector3i(40,32,35),
	Vector3i(35,11,13),Vector3i(36,8,13),Vector3i(37,5,13),
	Vector3i(38,0,10),Vector3i(39,0,7),Vector3i(40,0,5),Vector3i(41,0,3)],
	[Vector3i(26,16,20),Vector3i(27,16,18),Vector3i(28,16,18),
	Vector3i(29,16,17),Vector3i(30,16,17),Vector3i(26,24,29),
	Vector3i(27,24,29),Vector3i(28,24,29),Vector3i(29,25,29),
	Vector3i(30,27,30),Vector3i(31,29,32),Vector3i(32,31,33),
	Vector3i(33,31,33),Vector3i(34,31,33),Vector3i(35,32,35),
	Vector3i(36,32,35),Vector3i(37,32,36),Vector3i(38,34,36),
	Vector3i(32,13,14),Vector3i(33,6,14),Vector3i(34,5,15),
	Vector3i(35,0,10),Vector3i(35,13,15),Vector3i(36,0,7),Vector3i(37,0,4)],
	[Vector3i(32,32,33),Vector3i(33,32,33),Vector3i(34,32,33),
	Vector3i(35,33,35),Vector3i(36,33,35),Vector3i(37,33,36),Vector3i(38,35,36)]
]
var _green := {}
var _stone := {}
var _height_map := {}
var _lake := {}
var _pinery: Array[Vector2i] = []
var _iron: Array[Vector2i] = []
var _wood: Array[Vector2i] = []
var _flower: Array[Vector2i] = []
var _markers: Array[Vector2i] = []
var _boulders: Array[Vector2i] = []
var _gate_meshes := {}
var _gate_ids := {}
var _front := Vector2.ZERO
var _pond_color := Vector2.ZERO
var _cliff_fade: ShaderMaterial

func _collect_trees() -> void:
	trees.clear()
	shadows.clear()

func _prepare_art() -> void:
	super()
	var atlas := town.ground.tile_set.get_source(0) as TileSetAtlasSource
	var raw := atlas.texture.get_image()
	if raw.is_compressed(): raw.decompress()
	raw.convert(Image.FORMAT_RGBA8)
	for i in INK.size():
		var p := Vector2i(art_margin_x+(i%15)*4,298+(i/15)*4)
		art.fill_rect(Rect2i(p,Vector2i(4,4)),Color(INK[i]))
		_paints[INK[i]]=Rect2(Vector2(p)+Vector2(1.16,1.16),Vector2(1.66,1.66))
	for y in map_height:
		for x in map_width:
			var t := _tile(Vector2i(x,y))
			# Original lavender road and dirt remain opaque, rather than
			# inheriting the lawn key from an ornamental texture.
			if t in PATHS and t not in [464,465,466,473,474,480,481,482]:
				var patch := Rect2i(t%16*16,(t>>4)*16,16,16)
				art.blit_rect(raw,patch,Vector2i(x,y)*16)
	var ref: Vector2 = _sources[161]
	var calm := art.get_pixelv(Vector2i(ref)).darkened(.14)
	var chip := Vector2i(art_margin_x+4,378)
	art.fill_rect(Rect2i(chip,Vector2i(4,4)),calm)
	_pond_color=(Vector2(chip)+Vector2(2,2))/Vector2(art.get_size())

	_prepare_rock_pixels()

enum Rock { PEAK, PEBBLE, BREAKABLE }
const ROCK_ATLAS_Y := 400
const BREAK_ART := preload("res://assets/maps/emerald/characters/objects/misc/breakable_rock.png")

func _prepare_rock_pixels() -> void:
	# The map compositor has already combined foreground quadrants
	# 131/132/139/140 and the behind-entities layer of 224.
	var peak := art.get_region(Rect2i(Vector2i(_sources[131]),Vector2i(32,32)))
	var pebble := art.get_region(Rect2i(Vector2i(_sources[224]),Vector2i(16,16)))
	var gate := BREAK_ART.get_image()
	if gate.is_compressed(): gate.decompress()
	for kind in 3:
		var source: Image = [peak,pebble,gate][kind]
		var size := 32 if kind==Rock.PEAK else 16
		var offset := Vector2i(art_margin_x+[0,32,48][kind],ROCK_ATLAS_Y)
		for y in size:
			for x in size:
				var color := source.get_pixel(x,y)
				if color.a<.5 or color.g>color.r+.02 or (color.r==color.g and color.b>color.r):
					color=Color("624152")
				elif kind==Rock.BREAKABLE:
					# Match the object sheet's four inks to local sandstone.
					color=Color(["392633","624152","9c7373","deb4a4"][clampi(roundi(color.r*4.2),0,3)])
				art.set_pixelv(offset+Vector2i(x,y),color)

func _tile(p: Vector2i) -> int:
	return int(town.map_data.grid[p.y][p.x].metatile_id)

func _on_map(p: Vector2i) -> bool:
	return Rect2i(0,0,map_width,map_height).has_point(p)

func _stairs(p: Vector2i) -> bool:
	return p.x>=21 and p.x<=23 and p.y in [26,29]

func _level(p: Vector2i) -> float:
	if _green.has(p): return _green[p]
	return RISE*2.0 if p.y<=26 else (RISE if p.y<=29 else 0.0)

func _paint(key: String) -> Rect2:
	return _paints[key]

func _uv(x: float,y: float,w:=1.0,h:=1.0) -> Rect2:
	return Rect2(_front+Vector2(x+.075,y+.075),Vector2(w-.15,h-.15))

func _build_environment() -> void:
	var ground := {}
	var wet := {}
	for y in range(-10,map_height):
		for x in range(-10 if y<24 else 0,map_width+10 if y<24 else map_width):
			var p := Vector2i(x,y)
			var valid := _on_map(p)
			var t := _tile(p) if valid else 113
			if not valid and y<0 and x>=0 and x<map_width:
				var border := Vector2i(x,0)
				t=113 if ROCK_ART.has(_tile(border)) else 1
			if valid and town.map_data.grid[y][x].behavior_name=="MB_POND_WATER":
				wet[p]=t
				continue
			if _stairs(p): continue
			if valid and HOUSE.has_point(p):
				ground[p]=1
				continue
			if valid and TRAINER_HILL.has_point(p):
				if p.y in [15,16] or (p.y==17 and p!=HILL_PORTAL):
					_stone[p]=113
				else:
					ground[p]=1
				continue
			# 2x2 boulders use different quadrants over sand, grass and
			# sandstone. The western boulder straddles sand and grass.
			if t in [131,147,163,224,225,226]: _boulders.append(p)
			if t in [131,132,139,140,224]:
				ground[p]=1
				continue
			if t in [163,164,171,172,226]:
				ground[p]=289
				continue
			if t in ROCK_ART:
				_stone[p]=t
				continue
			ground[p]=t
			if t in SMALL_TREES: _pinery.append(p)
			elif t in METAL_FENCE: _iron.append(p)
			elif t in TIMBER_FENCE: _wood.append(p)
			elif t==4: _flower.append(p)
			elif t==3: _markers.append(p)
	for rank in GREEN_BEDS.size():
		for run: Vector3i in GREEN_BEDS[rank]:
			for x in range(run.y,run.z+1):
				var cell := Vector2i(x,run.x)
				_green[cell]=RISE*(rank+1)
	for p: Vector2i in _stone: ground[p]=1
	_ground_mesh(ground)
	_lake=wet
	_water_mesh(self,wet,_sources,false)
	var water := terrain.get_child(-2) as MeshInstance3D
	var rim := terrain.get_child(-1) as MeshInstance3D
	water.name="WinstratePond"
	water.position.y=RISE*2
	(water.material_override as ShaderMaterial).set_shader_parameter("sample_uv",_pond_color)
	rim.name="RockBoundShore"
	rim.position.y=RISE*2
	_water_rock(wet)
	_stratify()
	_dressed_cliff()
	_stair_mesh()
	_fences(_iron,false)
	_fences(_wood,true)
	_details()
	_winstrate()
	_trainer_hill()
	_attach_gate_rocks()
	_forest_terraces()

func _ground_mesh(ground: Dictionary) -> void:
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for p: Vector2i in ground:
		var t: int = ground[p]
		var h := 0.0 if _green.has(p) else _level(p)
		var a := Vector3(p.x,h-.012,p.y)
		var turf := Rect2(art_margin_x+.16,.16,15.68,15.68)
		if t in SMALL_TREES:
			turf.position=Vector2(art_margin_x+8,72)
		_patch(turf,a,a+Vector3.RIGHT,a+Vector3(1,0,1),a+Vector3.BACK,Color(.83,.88,.89))
		if t in PATHS:
			var source := Vector2(p)*16
			if t==289 and _tile(p)!=289: source=_sources[289]
			var tex := Rect2(source+Vector2(.14,.14),Vector2(15.72,15.72))
			_strip_ink(self,tex,p.x,1,Vector2(h,p.y),Vector2(h,p.y+1),Color(.94,.95,.96))
	# A few stepped, non-walkable tree verges touch lower grass.
	# Close the height difference instead of leaving a sky-coloured slot.
	for p: Vector2i in ground:
		if _green.has(p): continue
		var top := _level(p)-.012
		for i in 4:
			var neighbor: Vector2i = p+DIRS[i]
			if not ground.has(neighbor) or _stone.has(p) or _green.has(neighbor): continue
			var bottom := _level(neighbor)-.012
			if bottom>=top: continue
			var u: Vector2i=p+VERTS[(i+1)%4]
			var v: Vector2i=p+VERTS[i]
			_patch(_paint("835a5a"),Vector3(u.x,top,u.y),Vector3(v.x,top,v.y),
				Vector3(v.x,bottom,v.y),Vector3(u.x,bottom,u.y))
	_finish().name="Route111Footpaths"

static func _strip_ink(view: CanvasLayer,tex: Rect2,x: float,w: float,
		top: Vector2,bottom: Vector2,tint:=Color.WHITE) -> void:
	var a := Vector3(x,top.x,top.y)
	var d := Vector3(x,bottom.x,bottom.y)
	view._patch(tex,a,a+Vector3.RIGHT*w,d+Vector3.RIGHT*w,d,tint)

func _water_rock(wet: Dictionary) -> void:
	# The pixel lagoon is cut against sandstone, not another generic
	# pond top painted across the walkway. The same outline is retained.
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var low := RISE*2+WATER_LEVEL-.085
	for p: Vector2i in wet:
		for dir: Vector2i in DIRS:
			if wet.has(p+dir) or _stone.has(p+dir): continue
			var normal := Vector3(dir.x,0,dir.y)
			var cross := Vector3(normal.z,0,-normal.x)*.5
			var a := Vector3(p.x+.5,RISE*2-.014,p.y+.5)+normal*.5
			_patch(_paint("835a5a"),a-cross,a+cross,
				Vector3(a.x,low,a.z)+cross,Vector3(a.x,low,a.z)-cross)
	_finish().name="PondStoneSill"

func _stratify() -> void:
	# Distance from the actual rock boundary determines only which planar
	# course forms a cap. Every base vertex stays in the original grid,
	# with no per-cell wave or rotation in the stone silhouette.
	var distance := {}
	var queue: Array[Vector2i] = []
	for p: Vector2i in _stone:
		for dir: Vector2i in DIRS:
			if not _stone.has(p+dir):
				distance[p]=0
				queue.append(p)
				break
	var cursor:=0
	while cursor<queue.size():
		var p:=queue[cursor]
		cursor+=1
		for dir: Vector2i in DIRS:
			var q:=p+dir
			if _stone.has(q) and not distance.has(q):
				distance[q]=int(distance[p])+1
				queue.append(q)
	for p: Vector2i in _stone:
		var n := int(distance.get(p,0))
		var h := _level(p)+RISE*(1 if n<=1 else (2 if n<=3 else (3 if n<=6 else 4)))
		# Follow the painted 108/109 ridge above the lake. Keep the
		# broad boulder shelf flat right up to the path.
		if p.y<=8 and p.x<=15:
			var edge := 1 if p.x<5 else (2 if p.x<11 else 3)
			h=RISE*(4 if p.y<edge else 3)
		elif p.y<=8 and p.x>=18 and p.x<=28:
			h=RISE*(3 if p.x<=25 else 4)
		h=snappedf(h,.01)
		# Maintain the source's shared terrace platform under the summit
		# sign, and a true lower niche where the second painted door sits.
		if TRAINER_HILL.has_point(p):
			h=RISE*2+1.39
		if p.y>35 and not _on_map(p): h=RISE
		_height_map[p]=h
	for p: Vector2i in _green: _height_map[p]=_green[p]

func _dressed_cliff() -> void:
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_smooth_group(-1)
	var unique := {}
	for h in _height_map.values(): unique[h]=true
	var levels := unique.keys()
	levels.sort()
	levels.reverse()
	# Merge small disconnected summits into the highest adjoining bed.
	for h: float in levels:
		var seen := {}
		for p: Vector2i in _height_map:
			if seen.has(p) or _height_map[p]!=h: continue
			var group: Array[Vector2i] = [p]
			seen[p]=true
			var lower := -1.0
			var head := 0
			while head<group.size():
				var cell := group[head]
				head+=1
				for d: Vector2i in DIRS:
					var q := cell+d
					if not _height_map.has(q): continue
					if _height_map[q]<h:
						lower=maxf(lower,_height_map[q])
					elif not seen.has(q):
						seen[q]=true
						group.append(q)
			if group.size()<6 and lower>0:
				for cell in group:
					if not _green.has(cell) and lower>_level(cell)+.2: _height_map[cell]=lower
	for index in levels.size():
		var h: float = levels[index]
		var low: float = levels[index+1] if index+1<levels.size() else -.025
		var layer := {}
		for p: Vector2i in _height_map:
			if _height_map[p]>=h: layer[p]=true
		for p: Vector2i in layer:
			_sandstone_cell(p,layer,h,low)
	var cliffs:=_finish()
	cliffs.name="SandstoneTerraces"
	_cliff_fade=ShaderMaterial.new()
	_cliff_fade.shader=Shader.new()
	_cliff_fade.shader.code="""
shader_type spatial;
render_mode cull_disabled, specular_disabled;
uniform sampler2D atlas : source_color, filter_nearest;
uniform vec2 actor_xz;
uniform float actor_feet;
varying vec3 p;
void vertex() {
	p=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
}
void fragment() {
	vec2 d=p.xz-actor_xz;
	float at=p.y-actor_feet-.77*d.y;
	float edge=length(vec2(d.x/.44,(at-.51)/.68));
	if(at>0.0 && d.y>.12 && d.y<3.8 && edge<1.0 &&
		mod(floor(FRAGCOORD.x)+floor(FRAGCOORD.y)*2.0,7.0)>2.4) discard;
	ALBEDO=texture(atlas,UV).rgb*COLOR.rgb*vec3(.94,.93,.94);
	ROUGHNESS=1.0;
}
"""
	_cliff_fade.set_shader_parameter("atlas",material.albedo_texture)
	cliffs.material_override=_cliff_fade

# Clip convex corners and fill reentrant turns on the union of each bed.
func _sandstone_cell(p: Vector2i,layer: Dictionary,h: float,low: float) -> void:
	var outline := PackedVector2Array()
	var exposed := false
	for i in 4:
		var a: Vector2i = DIRS[(i+3)%4]
		var b: Vector2i = DIRS[i]
		var v := Vector2(p+VERTS[i])
		var left := layer.has(p+a)
		var right := layer.has(p+b)
		var diagonal := layer.has(p+a+b)
		if not left and not right:
			outline.append_array(_bend(v,-Vector2(b),-Vector2(a),_radius(v),h,low,i))
		else:
			outline.append(v)
			if left and right and not diagonal:
				var arc := _bend(v,Vector2(a),Vector2(b),.30,h,low,i)
				_cap_fan(v,arc,h,p+a+b,false)
		if not right:
			exposed=true
			var end := Vector2(p+VERTS[(i+1)%4])
			var start_cut := _radius(v) if not left else (.30 if diagonal else 0.0)
			var end_cut := _radius(end) if not layer.has(p-a) else (.30 if layer.has(p-a+b) else 0.0)
			var start := v.lerp(end,start_cut)
			var finish := end.lerp(v,end_cut)
			var mid := (start+finish)*.5
			var normal := Vector2(b)
			_wall_strip(start,mid,h,low,i,start_cut,(1.0+start_cut-end_cut)*.5,normal,normal*1.08)
			_wall_strip(mid,finish,h,low,i,(1.0+start_cut-end_cut)*.5,1.0-end_cut,normal*1.08,normal)
	# The next bed may turn inward above a flat, interior cell.
	if not exposed and _height_map[p]>h:
		for d: Vector2i in DIRS:
			if _height_map[p+d]<=h:
				exposed=true
				break
	if exposed or _height_map[p]==h:
		_cap_fan(Vector2(p)+Vector2(.5,.5),outline,h,p,true)

func _radius(v: Vector2) -> float:
	if v.x in [21.0,24.0] and v.y in [27.0,30.0]: return .17
	return TURN_RADIUS

func _bend(v: Vector2,a: Vector2,b: Vector2,r: float,h: float,low: float,side: int) -> PackedVector2Array:
	var points := PackedVector2Array()
	var normals := PackedVector2Array()
	for k in range(TURN_SEGMENTS+1):
		var angle := PI*.5*k/TURN_SEGMENTS
		points.append(v+r*(a*(1.0-sin(angle))+b*(1.0-cos(angle))))
		var tangent := -a*cos(angle)+b*sin(angle)
		normals.append(Vector2(tangent.y,-tangent.x))
		if k>0:
			_wall_strip(points[k-1],points[k],h,low,side,.1+.8*(k-1)/TURN_SEGMENTS,.1+.8*k/TURN_SEGMENTS,normals[k-1],normals[k])
	return points

func _cap_fan(center: Vector2,points: PackedVector2Array,h: float,p: Vector2i,closed: bool) -> void:
	var atlas := Vector2(art.get_size())
	var origin: Vector2 = _sources[113]
	var grass := _green.has(p)
	if grass: origin=Vector2(art_margin_x,0)
	var rotation := posmod(p.x*37+p.y*19+p.x*p.y,4)
	var tone := .955+.026*cos(p.x*.7+p.y*.42)
	surface.set_color(Color(.83,.88,.89) if grass else Color(tone,tone*.97,tone*.96))
	for k in range(points.size() if closed else points.size()-1):
		for point: Vector2 in [center,points[k],points[(k+1)%points.size()]]:
			var local := point-Vector2(p)
			match rotation:
				1: local=Vector2(1.0-local.y,local.x)
				2: local=Vector2.ONE-local
				3: local=Vector2(local.y,1.0-local.x)
			surface.set_uv((origin+Vector2(.15,.15)+local*15.7)/atlas)
			surface.add_vertex(Vector3(point.x,h,point.y))

func _bank_vector(point: Vector2,normal: Vector2) -> Vector2:
	# Sandstone toes must not intrude into adjacent boulder footprints.
	if point.y<=9.0 and point.x>=12.0 and point.x<=25.0:
		var outside := Vector2i((point+normal*.08).floor())
		if _on_map(outside) and _tile(outside) in [131,132,139,140,163,164,171,172,224,226]:
			normal*=.22
	# Keep the full three-tile stair lane between the two shoulders.
	if point.x>=20.5 and point.x<=24.5 and (absf(point.y-26.5)<.8 or absf(point.y-29.5)<.8):
		normal.x*=smoothstep(0.0,.45,minf(absf(point.x-21.0),absf(point.x-24.0)))
	return normal

func _wall_strip(a: Vector2,b: Vector2,h: float,low: float,side: int,u: float,v: float,na: Vector2,nb: Vector2) -> void:
	var tex: Vector2 = _sources[FACE_ART[side]]
	var scale := minf(1.0,(h-low)/RISE)
	na=_bank_vector(a,na)*scale
	nb=_bank_vector(b,nb)*scale
	for j in COURSES.size()-1:
		var high := lerpf(h,low,COURSES[j])
		var bottom := lerpf(h,low,COURSES[j+1])
		if j==COURSES.size()-2 and low>0: bottom-=.008
		var pa := a+na*float(RUN[j])
		var pb := b+nb*float(RUN[j])
		var pc := b+nb*float(RUN[j+1])
		var pd := a+na*float(RUN[j+1])
		var shade: float = SHADE[j]
		var rect := Rect2(tex+Vector2(.14+u*15.72,.14+j*3.14),Vector2((v-u)*15.72,3.14))
		_patch(rect,Vector3(pb.x,high,pb.y),Vector3(pa.x,high,pa.y),
			Vector3(pd.x,bottom,pd.y),Vector3(pc.x,bottom,pc.y),Color(shade,shade,shade))

	# Close the underside where successive courses share a boundary.
	var foot_a := a+na*float(RUN[-1])
	var foot_b := b+nb*float(RUN[-1])
	if low>0 and (na.length_squared()+nb.length_squared())>.00001:
		_patch(_paint("624152"),Vector3(a.x,low,a.y),Vector3(b.x,low,b.y),
			Vector3(foot_b.x,low-.008,foot_b.y),Vector3(foot_a.x,low-.008,foot_a.y))

func _stair_mesh() -> void:
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for z: int in [26,29]:
		var upper := _level(Vector2i(22,z))
		for x in range(21,24):
			for i in 5:
				var h := upper-RISE*i/5.0
				var at := z+i*.2
				var tex := Rect2(Vector2(x,z)*16+Vector2(.14,i*3.2+.06),Vector2(15.72,3.04))
				_strip(tex,x,1,Vector2(h,at),Vector2(h,at+.2))
				_strip(_paint("83838b"),x,1,Vector2(h,at+.2),Vector2(h-RISE/5,at+.2))
				if x==22: continue
				var s := float(x if x==21 else x+1)
				_patch(_paint("835a5a"),Vector3(s,h,at),Vector3(s,h,at+.20),
					Vector3(s,upper-RISE,at+.20),Vector3(s,upper-RISE,at))
	_finish().name="TwoOriginalStoneStairs"

func _fences(cells: Array[Vector2i],timber: bool) -> void:
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var fence := _paint("bd948b") if timber else _paint("83838b")
	var end := _paint("835a5a") if timber else _paint("dee6ee")
	for p in cells:
		var h := _level(p)
		var pos := Vector3(p.x+.5,h,p.y+.55)
		var h0 := .52 if timber else .59
		_block(pos+Vector3.UP*h0*.50,Vector3(.15,h0,.156),fence,end)
		_block(pos+Vector3.UP*h0,Vector3(.178,.090,.179),end,fence)
		for dir: Vector2i in [Vector2i.DOWN,Vector2i.RIGHT]:
			if not cells.has(p+dir): continue
			var axis := Vector3(dir.x,0,dir.y)
			for height in [.19,.42]:
				_block(pos+axis*.5+Vector3.UP*height,axis*.95+Vector3(.064,.088,.064),fence,end)
	_finish().name="MauvilleApproachFence" if timber else "WinstrateYardFence"

func _details() -> void:
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for p in _boulders:
		var t:=_tile(p)
		var size:=.96 if t in [131,147,163] else .46
		var offset:=1.0 if size>.65 else .5
		var base: float = _height_map.get(p,_level(p))
		_boulder(Vector3(p.x+offset,base,p.y+offset),size,Rock.PEAK if size>.65 else Rock.PEBBLE)
	for p in _flower:
		var base := Vector3(p.x+.5,_level(p),p.y+.5)
		for i in 3:
			var v:=Vector3(cos(i*TAU/3),0,sin(i*TAU/3))
			var a:=base+v*.1
			var b:=a+v*.27+Vector3.UP*.17
			var c:=a+v*.36+Vector3.UP*.06
			_patch(_paint("398b31"),a,b,c,c)
			_block(b+Vector3.UP*.05,Vector3(.12,.044,.14),_paint("ffc594"),_paint("83c562"))
	_finish().name="RoadFlowersAndBoulders"
	for p in _markers:
		surface.begin(Mesh.PRIMITIVE_TRIANGLES)
		_sign(p.x,p.y)
		var node:=_finish()
		node.position.y=_level(p)
		node.name="Wayfinding%d_%d"%[p.x,p.y]

# Radius, elevation, fore/aft displacement of each horizontal section.
# The front ridge runs down from the narrow summit between two clefts.
const PEAK_SECTIONS := [
	Vector3(.79,-.025,0),Vector3(.94,.13,0),Vector3(.98,.36,0),
	Vector3(.94,.64,-.02),Vector3(.79,.93,-.055),Vector3(.55,1.17,-.09),
	Vector3(.36,1.36,-.13),Vector3(.16,1.54,-.16),Vector3(0,1.61,-.17)]
const PEBBLE_SECTIONS := [
	Vector3(.76,-.025,0),Vector3(.98,.17,0),Vector3(.98,.43,0),
	Vector3(.83,.78,-.025),Vector3(.53,1.02,-.04),Vector3(.28,1.08,-.05),Vector3(0,1.12,-.05)]
const ROCK_SIDES := 32

func _rock_point(section: Vector3,index: int,kind: int) -> Vector3:
	var angle := TAU*index/ROCK_SIDES
	var x := sin(angle)
	var z := cos(angle)
	var height := section.y
	var strength := minf(section.x*2.0,1.0)*smoothstep(.05,.45,height)
	var extent := section.x*(.98+.026*cos(5*angle)+.02*sin(7*angle))
	if kind==Rock.PEAK:
		var ridge := x-.12*height+.04
		var front := maxf(z,0.0)
		var split := exp(-100.0*pow(absf(ridge)-.46,2))
		extent+=strength*front*(.105*exp(-18.0*ridge*ridge)-.12*split)
		height+=strength*(.045*sin(3*angle+.7)+.035*cos(7*angle)-.065*front*split)
		return Vector3(x*extent+.036*height,height,z*extent*.88+section.z)
	if kind==Rock.BREAKABLE:
		# Two crossing fractures separate the lobes of the smashable rock.
		var cleft := pow(absf(cos(2.0*angle+.38)),16)
		extent-=strength*.19*cleft
		height+=strength*(.11*sin(3*angle)-.22*cleft)
		return Vector3(x*extent,height*1.12,z*extent*.87+section.z)
	height+=strength*(.07*sin(3*angle)+.04*cos(5*angle))
	return Vector3(x*extent+.07*height,height,z*extent*.91+section.z)

func _boulder(center: Vector3,r: float,kind: int) -> void:
	var sections := PEAK_SECTIONS if kind==Rock.PEAK else PEBBLE_SECTIONS
	var atlas := Vector2(art.get_size())
	var origin := Vector2(art_margin_x+[0,32,48][kind],ROCK_ATLAS_Y)
	var points := PackedVector3Array()
	var coords := PackedVector2Array()
	# Project the source along the game's 44-degree view, keeping its
	# diagonal veins continuous across adjacent triangles and the summit.
	for section: Vector3 in sections:
		for index in ROCK_SIDES:
			var p := _rock_point(section,index,kind)
			points.append(center+p*r)
			var screen_y := .695*p.z-.719*p.y
			var uv := Vector2(15.6+14.3*p.x,21.35+15.55*screen_y)
			if kind==Rock.PEBBLE: uv=Vector2(7.6+7.45*p.x,9.15+10.1*screen_y)
			if kind==Rock.BREAKABLE: uv=Vector2(8.0+7.3*p.x,10.0+8.5*screen_y)
			var limit := 31.8 if kind==Rock.PEAK else 15.8
			coords.append((origin+uv.clampf(.15,limit))/atlas)
	for level in range(sections.size()-1):
		for j in ROCK_SIDES:
			var a := level*ROCK_SIDES+j
			var b := level*ROCK_SIDES+(j+1)%ROCK_SIDES
			var c := a+ROCK_SIDES
			var d := b+ROCK_SIDES
			var shade := .76 if level==0 else 1.0
			surface.set_color(Color(shade,shade,shade))
			for k in ([a,c,b] if level==sections.size()-2 else [a,c,b,b,c,d]):
				surface.set_uv(coords[k])
				surface.add_vertex(points[k])

func _attach_gate_rocks() -> void:
	for npc: Dictionary in town.map_data.get("npc_events",[]):
		if npc.graphics_id!="OBJ_EVENT_GFX_BREAKABLE_ROCK": continue
		var p:=Vector2i(int(npc.cell.x),int(npc.cell.y))
		if p not in GATE_CELLS: continue
		var id:=StringName(npc.id)
		_gate_ids[id]=p
		surface.begin(Mesh.PRIMITIVE_TRIANGLES)
		_boulder(Vector3(p.x+.5,_level(p),p.y+.52),.50,Rock.BREAKABLE)
		var rock:=_finish()
		rock.name="BreakableRock%d_%d"%[p.x,p.y]
		_gate_meshes[p]=rock

func _forest_terraces() -> void:
	# Chunk separately by terrace so the trunks and foliage both stay
	# rooted on the stepped floor, even when the camera fades leaves.
	for n in range(GREEN_BEDS.size()+1):
		var placed: Array[Vector2i]=[]
		for p in _pinery:
			if roundi(_level(p)/RISE)==n: placed.append(p)
		var label:="Route111Saplings%d"%n
		Forest111.build_small(self,placed,[],label,"Unused")
		for child in terrain.get_children():
			if child is MultiMeshInstance3D and String(child.name).begins_with(label):
				child.position.y=n*RISE
				if DisplayServer.get_name()=="headless": continue
				# The source silhouette occupies one column and two rows.
				# Scale both batches about each trunk, never the map origin.
				var instances: MultiMesh = child.multimesh
				for i in instances.instance_count:
					var pose := instances.get_instance_transform(i)
					pose.basis = pose.basis.scaled(Vector3(.82,1.12,.78))
					instances.set_instance_transform(i,pose)

func _winstrate() -> void:
	_front=Vector2(HOUSE.position)*16
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var wall := _paint("bdb44a")
	var beam := _paint("62627b")
	var bright := _paint("eeee5a")
	var rear := 1.28
	var front := 4.955
	_block(Vector3(2.5,1.075,3.1),Vector3(4.72,2.15,3.51),_uv(2,39,76,41),wall)
	for x in [.14,4.86]:
		for z in [rear+.12,front-.11]:
			_block(Vector3(x,1.07,z),Vector3(.19,2.14,.20),bright,wall)
			_block(Vector3(x,.117,z),Vector3(.245,.234,.238),beam,wall)
	for x in [1.22,3.78]:
		var u: float = x*16.0-7.5
		_block(Vector3(x,1.17,front),Vector3(.92,.91,.11),_uv(u,50,15,18),beam)
		_block(Vector3(x,.685,front+.06),Vector3(.985,.077,.16),wall,beam)
	_block(Vector3(2.5,.695,front+.016),Vector3(1.00,1.39,.13),_uv(32,59,16,21),_paint("94626a"))
	_block(Vector3(2.50,.026,front+.08),Vector3(1.04,.052,.22),_paint("d5d5d5"),beam)
	_silver_parapet()
	var home:=_finish()
	home.name="route_111_winstrate_house"
	home.position=Vector3(HOUSE.position.x,RISE*2,HOUSE.position.y)
	occluders[home]=Rect2(HOUSE.position.x-.15,HOUSE.position.y-1.70,5.30,5.51)

func _silver_parapet() -> void:
	# Native roof is a flat silver hatch deck. A continuous gray
	# perimeter with squared coping returns closes all four corners;
	# the bright line on the source is coping, not a sloped tile ridge.
	var slate := _paint("a4a4ac")
	var rim := _paint("83838b")
	var dark := _paint("62627b")
	var bright := _paint("d5d5d5")
	var height := 2.198
	var z0 := 1.23
	var z1 := 5.005
	var front := Vector3(2.50,2.276,z1)
	var rear := Vector3(2.50,2.276,z0)
	_block(Vector3(2.5,2.126,(z0+z1)*.5),Vector3(4.93,.145,z1-z0),slate,rim)
	# Tile a native panel swatch over a level interior surface.
	var deck := _uv(16,10,48,22)
	_strip(deck,.153,4.694,Vector2(height,z0+.16),Vector2(height,z1-.16))
	for p: Vector3 in [front,rear]:
		_block(p,Vector3(5.012,.29,.190),rim,dark)
		_block(p+Vector3.UP*.185,Vector3(5.052,.105,.225),bright,slate)
		for i in 11:
			var x := .237+i*.450
			_block(Vector3(x,p.y+.074,p.z),Vector3(.211,.142,.232),slate,rim)
	for x: float in [.070,4.930]:
		var depth := z1-z0-.144
		var p := Vector3(x,2.276,(z0+z1)*.5)
		_block(p,Vector3(.180,.29,depth),rim,dark)
		_block(p+Vector3.UP*.185,Vector3(.219,.105,depth),bright,slate)
		for i in 8:
			var z := z0+.27+i*.46
			_block(Vector3(x,p.y+.075,z),Vector3(.217,.142,.197),slate,rim)
	for x in [.067,4.933]:
		for z in [z0,z1]:
			_block(Vector3(x,2.439,z),Vector3(.242,.174,.244),bright,rim)

# Extruded deck profiles in local XZ. The central bay projects from
# both faces and the roof lantern has six separately pitched panes.
func _hill_band(plan: Array, y: float, height: float, scale: float, top: Rect2, edge: Rect2) -> void:
	var center := Vector3(0,y,0)
	var up := Vector3.UP*height
	for i in plan.size():
		var a: Vector2 = plan[i]*scale
		var b: Vector2 = plan[(i+1)%plan.size()]*scale
		var u := center+Vector3(a.x,0,a.y)
		var v := center+Vector3(b.x,0,b.y)
		_patch(edge,v+up,u+up,u,v)
		_patch(top,center+up,u+up,v+up,center+up)
		_patch(edge,center,v,u,center)

func _trainer_hill() -> void:
	_front=Vector2(TRAINER_HILL.position)*16
	var mint := _paint("94decd")
	var teal := _paint("62c5b4")
	var shade := _paint("316a5a")
	var silver := _paint("a4b4c5")
	var white := _paint("dee6ee")
	var navy := _paint("29315a")
	var ice := _paint("9cd5ff")
	var frame := _paint("4a9483")
	var plan := [Vector2(-2.27,-1.28),Vector2(-1.14,-1.28),Vector2(0,-1.89),Vector2(1.14,-1.28),Vector2(2.27,-1.28),
		Vector2(2.27,1.28),Vector2(1.14,1.28),Vector2(0,1.89),Vector2(-1.14,1.28),Vector2(-2.27,1.28)]
	var hex := [Vector2(-.94,-.58),Vector2(0,-1.13),Vector2(.94,-.58),Vector2(.94,.58),Vector2(0,1.13),Vector2(-.94,.58)]
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_smooth_group(-1)
	# The rear of the tower descends to the route, the front meets
	# the raised sandstone shelf. Both share the same foundation.
	_hill_band(plan,-1.42,1.43,.983,frame,shade)
	_hill_band(plan,-1.35,.15,1.0,navy,silver)
	for side in [-1,1]:
		for z in [-1.12,0.0,1.12]:
			_block(Vector3(side*2.23,-.64,z),Vector3(.13,1.30,.17),silver,frame)
	_hill_band(plan,0,.18,1.025,silver,navy)
	_hill_band(plan,.18,2.94,1.0,teal,frame)
	for sign_x in [-1,1]:
		var sx := float(sign_x)
		for sign_z in [-1,1]:
			var sz := float(sign_z)
			var x := sx*1.70
			_block(Vector3(x,1.64,sz*1.31),Vector3(1.04,2.91,.14),silver,silver)
			_block(Vector3(x,1.65,sz*1.40),Vector3(.78,2.68,.09),ice,ice)
			for row in 12:
				_block(Vector3(x,.5+row*.206,sz*1.46),Vector3(.61,.058,.073),_paint("62627b"),white)
			for dx in [-.47,.47]:
				_block(Vector3(x+dx,1.64,sz*1.44),Vector3(.086,3.0,.14),white,silver)
			var a := Vector3(0,.18,1.91*sz)
			var b := Vector3(1.14*sx,.18,1.30*sz)
			for k in 5:
				var u := a.lerp(b,k*.2)
				var v := a.lerp(b,(k+1)*.2)
				_patch([teal,mint,teal,frame,shade][k],u+Vector3.UP*2.92,v+Vector3.UP*2.92,v,u)
			for row in 3:
				var lift := Vector3.UP*(.53+row*.77)
				var u := a.lerp(b,.22)+lift+Vector3.BACK*sz*.036
				var v := a.lerp(b,.82)+lift+Vector3.BACK*sz*.036
				_patch(navy,u+Vector3.UP*.32,v+Vector3.UP*.32,v,u)
				_patch(ice,u+Vector3.UP*.27+Vector3.BACK*sz*.012,v+Vector3.UP*.27+Vector3.BACK*sz*.012,v+Vector3.UP*.06,u+Vector3.UP*.06)
		for k in 6:
			_block(Vector3(sx*2.28,1.65,-1.08+k*.43),Vector3(.08,2.76,.34),mint,teal)
		for y in [.3,1.25,2.2,3.0]:
			_block(Vector3(2.32*sx,y,0),Vector3(.12,.08,2.61),white,silver)
	_hill_band(plan,3.1,.13,1.045,navy,navy)
	_hill_band(plan,3.23,.16,1.09,white,silver)
	_hill_band(plan,3.39,.06,1.025,mint,white)
	_hill_band(plan,3.45,.04,.953,teal,mint)
	_hill_band(hex,3.49,.17,1.16,white,navy)
	_hill_band(hex,3.66,.08,1.05,mint,frame)
	for i in 6:
		var a: Vector2=hex[i]
		var b: Vector2=hex[(i+1)%6]
		var u := Vector3(a.x,3.74,a.y)
		var v := Vector3(b.x,3.74,b.y)
		var apex := Vector3(0,4.43,0)
		_patch([teal,frame,shade,teal,mint,ice][i],u,v,apex,apex)
		_patch(white,u.lerp(v,.045)+Vector3.UP*.01,u+Vector3.UP*.01,apex+Vector3.UP*.01,apex)
	for x in [-1.63,1.63]:
		_block(Vector3(x,3.51,0),Vector3(.69,.055,.69),white,white)
		_block(Vector3(x,3.55,0),Vector3(.62,.04,.62),mint,mint)
		_strip(_uv(9,36,13,12),x-.28,.56,Vector2(3.58,-.28),Vector2(3.58,.28))
	var hill := _finish()
	hill.name="TrainerHillTower"
	hill.position=Vector3(31.5,RISE*2+1.39,13.72)
	occluders[hill]=Rect2(28.9,8.0,5.20,6.8)
	# Portal at the original road warp, independent of the upper deck.
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var door := Vector3(31.5,RISE*2,17.42)
	_block(door+Vector3(0,.69,-.25),Vector3(1.39,1.38,.56),navy,shade)
	_block(door+Vector3.UP*.68,Vector3(1.38,1.36,.34),shade,frame)
	_block(door+Vector3(0,.55,.20),Vector3(1.04,1.10,.12),navy,navy)
	for x in [-.59,.59]:
		_block(door+Vector3(x,.57,.27),Vector3(.15,1.14,.24),teal,frame)
	_block(door+Vector3(0,1.24,.23),Vector3(1.34,.31,.32),_uv(33,118,14,8),teal)
	_block(door+Vector3(0,.03,.28),Vector3(1.1,.06,.35),silver,white)
	_finish().name="TrainerHillPortal"

func _sync_terrain(focus: Vector2) -> void:
	super(focus)
	var stage_point:=focus-Vector2(terrain.position.x,terrain.position.z)
	var foot_cell:=Vector2i(stage_point.floor())
	var y:=_level(foot_cell)
	if _stairs(foot_cell): y-=RISE*fposmod(stage_point.y,1.0)
	if _cliff_fade:
		_cliff_fade.set_shader_parameter("actor_xz",focus)
		_cliff_fade.set_shader_parameter("actor_feet",y)
	for rock: MeshInstance3D in _gate_meshes.values():
		rock.visible=false
	for actor in town.entities.get_children():
		if not actors.has(actor) or not actors[actor].visible: continue
		var p: Vector2=actor.position/16.0
		var cell:=Vector2i(p.floor())
		var h:=_level(cell)
		if _stairs(cell): h-=RISE*fposmod(p.y,1.0)
		actors[actor].position.y=h
		if _gate_ids.has(actor.name):
			var key: Vector2i=_gate_ids[actor.name]
			if _gate_meshes.has(key):
				_gate_meshes[key].visible=true
				actors[actor].visible=false
