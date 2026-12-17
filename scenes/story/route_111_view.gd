extends "res://scenes/story/early_route.gd"
## Route 111 south: original rows 96–139. The paths, stairs, doorway
## and breakable-rock entities stay registered in the GridActor grid.
## The plateau meshes only dress that grid, with real rock faces at the
## authored turns instead of moving its edges or adding 3D collision.
const Forest111 := preload("res://scenes/story/verdanturf_forest.gd")
const RISE := .53
const HOUSE := Rect2i(11,13,5,5)
const TRAINER_HILL := Rect2i(29,9,5,9)
const HILL_PORTAL := Vector2i(31,17)
const ROCK_ART := [104,105,106,107,108,109,112,113,114,115,116,117,120,121,122,
	123,124,125,128,129,130,131,132,136,137,138,139,140,144,145,146,147,148,
	155,156,190,191,224,225,226,540,541,543,549,587,610,611,802]
const SMALL_TREES := [22,23,198,199]
const METAL_FENCE := [312,314,320,322,328,329,330]
const TIMBER_FENCE := [640,642,648,650,657,689,697]
const PATHS := [256,257,258,264,265,266,273,274,280,281,282,288,289,290,296,297,
	298,464,465,466,473,474,480,481,482,537,538,539,542,545,546,550,555,557,
	584,585,586,592,593,600,601,602]
const DIRS := [Vector2i.UP,Vector2i.RIGHT,Vector2i.DOWN,Vector2i.LEFT]
const VERTS := [Vector2i.ZERO,Vector2i.RIGHT,Vector2i.ONE,Vector2i.DOWN]
const FACE_ART := [121,124,121,112]
const COURSES := [0.0,.11,.34,.59,.82,1.0]
const RECESS := [0.0,.013,.078,.031,.052,0.0]
const SHADE := [1.02,.92,.98,.91,.77]
const CHEEK_RADIUS := .15
const CHEEK_SEGMENTS := 4
const GATE_CELLS := [Vector2i(18,5),Vector2i(19,4)]
const INK := ["d5d5d5","a4a4ac","83838b","62627b","414a6a","eeee5a","bdb44a",
	"d5d541","d58bde","e6c5f6","94626a","accde6","ffffff","dee6ee","62c5b4",
	"4a9483","94decd","29315a","835a5a","bd948b","624152","deb4a4","316a5a",
	"9cd5ff","a4b4c5","ffc594","83c562","398b31","7b7b83","eed5cd"]
var _paints := {}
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
var _hill_logo := Rect2()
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
	# Color-key the original Trainer Hill crest only. No surrounding cliff
	# pixels remain on the façade, and its signs keep Emerald's exact art.
	var logo := Image.create(60,42,false,Image.FORMAT_RGBA8)
	var start := TRAINER_HILL.position*16+Vector2i(10,5)
	var out := Vector2i(art_margin_x+2,328)
	for y in 42:
		for x in 60:
			var col := art.get_pixelv(start+Vector2i(x,y))
			if col.r<=col.g+.026 and col.a>.5:
				logo.set_pixel(x,y,col)
	art.blit_rect(logo,Rect2i(Vector2i.ZERO,logo.get_size()),out)
	_hill_logo=Rect2(Vector2(out),Vector2(logo.get_size())).grow(-.06)
	var ref: Vector2 = _sources[161]
	var calm := art.get_pixelv(Vector2i(ref)).darkened(.14)
	var chip := Vector2i(art_margin_x+4,378)
	art.fill_rect(Rect2i(chip,Vector2i(4,4)),calm)
	_pond_color=(Vector2(chip)+Vector2(2,2))/Vector2(art.get_size())

func _tile(p: Vector2i) -> int:
	return int(town.map_data.grid[p.y][p.x].metatile_id)

func _on_map(p: Vector2i) -> bool:
	return Rect2i(0,0,map_width,map_height).has_point(p)

func _stairs(p: Vector2i) -> bool:
	return p.x>=21 and p.x<=23 and p.y in [26,29]

func _level(p: Vector2i) -> float:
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
				if p.y in [15,16]:
					_stone[p]=113
				else:
					ground[p]=1
				continue
			if t in ROCK_ART:
				if valid and t in [131,147,225,226,224]:
					_boulders.append(p)
				var data: Dictionary=town.map_data.grid[p.y][p.x] if valid else {}
				if t in [131,132,139,140,147,148,155,156,224,225,226] and int(data.get("elevation",0))==3:
					ground[p]=1
				else:
					_stone[p]=t
				continue
			ground[p]=t
			if t in SMALL_TREES: _pinery.append(p)
			elif t in METAL_FENCE: _iron.append(p)
			elif t in TIMBER_FENCE: _wood.append(p)
			elif t==4: _flower.append(p)
			elif t==3: _markers.append(p)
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
		var h := _level(p)
		var a := Vector3(p.x,h-.012,p.y)
		var turf := Rect2(art_margin_x+.16,.16,15.68,15.68)
		if t in SMALL_TREES:
			turf.position=Vector2(art_margin_x+8,72)
		_patch(turf,a,a+Vector3.RIGHT,a+Vector3(1,0,1),a+Vector3.BACK,Color(.83,.88,.89))
		if t in PATHS:
			var tex := Rect2(Vector2(p)*16+Vector2(.14,.14),Vector2(15.72,15.72))
			_strip_ink(self,tex,p.x,1,Vector2(h,p.y),Vector2(h,p.y+1),Color(.94,.95,.96))
	# A few stepped, non-walkable tree verges touch lower grass.
	# Close the height difference instead of leaving a sky-coloured slot.
	for p: Vector2i in ground:
		var top := _level(p)-.012
		for i in 4:
			var neighbor: Vector2i = p+DIRS[i]
			if not ground.has(neighbor): continue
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
		var h := _level(p)+(.84 if n<=1 else (1.50 if n<=3 else (2.17 if n<=6 else 2.72)))
		# Maintain the source's shared terrace platform under the summit
		# sign, and a true lower niche where the second painted door sits.
		if TRAINER_HILL.has_point(p):
			h=RISE*2+1.39
		if p.y>35 and not _on_map(p): h=.84
		_height_map[p]=h

func _dressed_cliff() -> void:
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_smooth_group(-1)
	var rock_top := Rect2(_sources[113]+Vector2(.13,.13),Vector2(15.74,15.74))
	for p: Vector2i in _stone:
		var h: float=_height_map[p]
		var a := Vector3(p.x,h,p.y)
		var tone := Color(.94,.915,.907)
		var cheek := p.x in [20,24] and p.y in [26,29]
		var inner := 1 if p.x==20 else 3
		if cheek:
			_stair_cheek(p,h,inner,rock_top,tone)
		else:
			_patch(rock_top,a,a+Vector3.RIGHT,a+Vector3(1,0,1),a+Vector3.BACK,tone)
		for i in 4:
			if cheek and i in [inner,2]: continue
			var q: Vector2i = p+DIRS[i]
			var low := _cliff_foot(q)
			if low>=h-.012: continue
			var u: Vector2i = p+VERTS[(i+1)%4]
			var v: Vector2i = p+VERTS[i]
			_face_courses(Vector3(u.x,h,u.y),Vector3(v.x,h,v.y),DIRS[i],low,_cliff_uv(i))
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
	if(d.y>.12 && d.y<3.8 && edge<1.0 &&
		mod(floor(FRAGCOORD.x)+floor(FRAGCOORD.y)*2.0,7.0)>2.4) discard;
	ALBEDO=texture(atlas,UV).rgb*COLOR.rgb*vec3(.94,.93,.94);
	ROUGHNESS=1.0;
}
"""
	_cliff_fade.set_shader_parameter("atlas",material.albedo_texture)
	cliffs.material_override=_cliff_fade

func _cliff_foot(q: Vector2i) -> float:
	if _lake.has(q): return RISE*2+WATER_LEVEL-.10
	if _stairs(q): return _level(q)-RISE
	return float(_height_map.get(q,_level(q)-.02))

func _cliff_uv(side: int) -> Rect2:
	return Rect2(_sources[FACE_ART[side]]+Vector2(.14,.14),Vector2(15.72,15.72))

func _face_courses(a: Vector3,b: Vector3,d: Vector2i,base: float,tex: Rect2) -> void:
	# Each wall face has a shallow cleft and rim of its own. Both outer
	# edges remain fixed so turns connect with no zigzag or checker gaps.
	var depth:=a.y-base
	var normal:=Vector3(d.x,0,d.y)
	for i in COURSES.size()-1:
		var y0: float=a.y-COURSES[i]*depth
		var y1: float=a.y-COURSES[i+1]*depth
		var c:=Vector3(a.x,y0,a.z)
		var e:=Vector3(b.x,y0,b.z)
		var u:=Vector3(a.x,y1,a.z)
		var v:=Vector3(b.x,y1,b.z)
		var m: Vector3=(c+e)*.5-normal*RECESS[i]
		var n: Vector3=(u+v)*.5-normal*RECESS[i+1]
		var shade: float=SHADE[i]
		var bank:=Rect2(tex.position+Vector2(0,i*3.12),Vector2(7.84,3.11))
		_patch(bank,c,m,n,u,Color(shade,shade,shade))
		bank.position.x+=7.84
		_patch(bank,m,e,v,n,Color(shade,shade,shade))

# Only the four blocked stair cheeks turn inboard at their south/inner
# corner. The other three corners, top plane, and neighboring rocks remain
# on the original grid. Both exposed walls share a cross-section so the
# turn cannot open a seam where the south neighbor is a lower rock cap.
func _stair_cheek(p: Vector2i,h: float,inner: int,top_uv: Rect2,tone: Color) -> void:
	var left := inner==1
	var sign_x := -1.0 if left else 1.0
	var corner := Vector2(p.x+1 if left else p.x,p.y+1)
	var r := CHEEK_RADIUS
	var outline: Array[Vector2] = [corner+Vector2(sign_x*r,0),corner+Vector2(sign_x,0),
		corner+Vector2(sign_x,-1),corner+Vector2(0,-1),corner+Vector2(0,-r)]
	for i in range(CHEEK_SEGMENTS-1,0,-1):
		outline.append(_cheek_arc_point(corner,sign_x,r,i))
	if not left: outline.reverse()
	surface.set_color(tone)
	var middle := Vector2(p)+Vector2(.5,.5)
	var atlas := Vector2(art.get_size())
	for i in outline.size():
		for v: Vector2 in [middle,outline[i],outline[(i+1)%outline.size()]]:
			surface.set_uv((top_uv.position+(v-Vector2(p))*top_uv.size)/atlas)
			surface.add_vertex(Vector3(v.x,h,v.y))

	var south := _cliff_foot(p+Vector2i.DOWN)
	var inward := _cliff_foot(p+DIRS[inner])
	var shared := maxf(south,inward)
	var fade := minf(.26,(h-shared)*.55)
	var rows: Array[float] = [shared,shared+fade]
	for base: float in [south,inward]:
		for f: float in COURSES:
			rows.append(lerpf(h,base,f))
	rows.sort()
	for row in range(rows.size()-1,0,-1):
		var hi := rows[row]
		var lo := rows[row-1]
		if is_equal_approx(hi,lo): continue
		var r0 := r*smoothstep(shared,shared+fade,hi)
		var r1 := r*smoothstep(shared,shared+fade,lo)
		for i: int in [2,inner]:
			var base := south if i==2 else inward
			if lo < base-.00001: continue
			var tex := _cliff_uv(i)
			var upper := _cheek_course(h,base,hi)
			var lower := _cheek_course(h,base,lo)
			var shade: float = SHADE[mini(floori((upper.x+lower.x)*2.5),SHADE.size()-1)]
			var a := Vector2(p+VERTS[(i+1)%4])
			var b := Vector2(p+VERTS[i])
			var start := (i==2) != left
			var normal := Vector2(DIRS[i])
			var lip0 := a.lerp(b,.5)-normal*upper.y
			var lip1 := a.lerp(b,.5)-normal*lower.y
			var ab0: Array[Vector2] = [a.lerp(b,r0 if start else 0.0),lip0,b.lerp(a,0.0 if start else r0)]
			var ab1: Array[Vector2] = [a.lerp(b,r1 if start else 0.0),lip1,b.lerp(a,0.0 if start else r1)]
			var u0: Array[float] = [r0 if start else 0.0,.5,1.0 if start else 1.0-r0]
			var u1: Array[float] = [r1 if start else 0.0,.5,1.0 if start else 1.0-r1]
			for k in 2:
				_cheek_wall_quad(ab0[k],ab0[k+1],ab1[k+1],ab1[k],hi,lo,
					Vector4(u0[k],u0[k+1],u1[k+1],u1[k]),Vector2(upper.x,lower.x),tex,shade)
			if r0<=.00001: continue
			for k in CHEEK_SEGMENTS:
				var on_south := k<CHEEK_SEGMENTS/2
				if on_south!=(i==2): continue
				var fraction0 := 2.0*k/CHEEK_SEGMENTS
				var fraction1 := 2.0*(k+1)/CHEEK_SEGMENTS
				var u := fraction0 if on_south else fraction0-1.0
				var v := fraction1 if on_south else fraction1-1.0
				if on_south:
					u=1.0-u
					v=1.0-v
				if left==on_south:
					u=-u; v=-v
				var edge := 1.0 if left==on_south else 0.0
				_cheek_wall_quad(_cheek_arc_point(corner,sign_x,r0,k),
					_cheek_arc_point(corner,sign_x,r0,k+1),_cheek_arc_point(corner,sign_x,r1,k+1),
					_cheek_arc_point(corner,sign_x,r1,k),hi,lo,
					Vector4(edge+u*r0,edge+v*r0,edge+v*r1,edge+u*r1),Vector2(upper.x,lower.x),tex,shade,not left)

func _cheek_arc_point(corner: Vector2,sign_x: float,r: float,index: int) -> Vector2:
	var theta := PI*.5*index/CHEEK_SEGMENTS
	return corner+Vector2(sign_x*(1.0-sin(theta)),cos(theta)-1.0)*r

# Project the same sandstone face art onto the retained straight facet
# and its shortened end. The original course slopes are sampled at Y.
func _cheek_course(h: float,base: float,y: float) -> Vector2:
	var t := clampf((h-y)/(h-base),0.0,1.0)
	for i in range(1,COURSES.size()):
		if t<=COURSES[i]:
			var alpha := inverse_lerp(COURSES[i-1],COURSES[i],t)
			return Vector2((i-1+alpha)/(COURSES.size()-1),lerpf(RECESS[i-1],RECESS[i],alpha))
	return Vector2(1,0)

func _cheek_wall_quad(a: Vector2,b: Vector2,c: Vector2,d: Vector2,hi: float,lo: float,
		u: Vector4,v: Vector2,tex: Rect2,shade: float,flip := false) -> void:
	var points: Array[Vector3] = [Vector3(a.x,hi,a.y),Vector3(b.x,hi,b.y),
		Vector3(c.x,lo,c.y),Vector3(d.x,lo,d.y)]
	var uv: Array[Vector2] = [Vector2(u.x,v.x),Vector2(u.y,v.x),Vector2(u.z,v.y),Vector2(u.w,v.y)]
	var indices := [1,0,3,1,3,2] if flip else [0,1,2,0,2,3]
	var atlas := Vector2(art.get_size())
	surface.set_color(Color(shade,shade,shade))
	for j in [0,3]:
		if (points[indices[j+1]]-points[indices[j]]).cross(points[indices[j+2]]-points[indices[j]]).length_squared()<1e-10:
			continue
		for k in range(j,j+3):
			var i: int = indices[k]
			surface.set_uv((tex.position+uv[i]*tex.size)/atlas)
			surface.add_vertex(points[i])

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
		var size:=.86 if t in [131,147] else .44
		var offset:=1.0 if size>.65 else .51
		_boulder(Vector3(p.x+offset,_level(p),p.y+offset),size,int(hash(p)))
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

func _boulder(center: Vector3,r: float,seed: int) -> void:
	var rows := [Vector2(.72,0),Vector2(1.0,.20),Vector2(.78,.67),Vector2(.42,1.03),Vector2(0,1.09)]
	var uv := [_paint("624152"),_paint("835a5a"),_paint("bd948b"),_paint("deb4a4")]
	var old:=PackedVector3Array()
	for level in rows.size():
		var data: Vector2=rows[level]
		var row:=PackedVector3Array()
		for j in 9:
			var a:=j*TAU/9+sin(float(seed))*.40
			var r0:=r*data.x*(.93+.11*sin(j*1.61+float(seed%19)))
			row.append(center+Vector3(cos(a)*r0+.11*data.y*r,data.y*r,sin(a)*r0*.83))
		if not old.is_empty():
			for j in 9:
				var k:=(j+1)%9
				_patch(uv[level-1],row[j],row[k],old[k],old[j])
		old=row

func _attach_gate_rocks() -> void:
	for npc: Dictionary in town.map_data.get("npc_events",[]):
		if npc.graphics_id!="OBJ_EVENT_GFX_BREAKABLE_ROCK": continue
		var p:=Vector2i(int(npc.cell.x),int(npc.cell.y))
		if p not in GATE_CELLS: continue
		var id:=StringName(npc.id)
		_gate_ids[id]=p
		surface.begin(Mesh.PRIMITIVE_TRIANGLES)
		_boulder(Vector3(p.x+.5,_level(p),p.y+.52),.54,int(hash(p)))
		var rock:=_finish()
		rock.name="BreakableRock%d_%d"%[p.x,p.y]
		_gate_meshes[p]=rock

func _forest_terraces() -> void:
	# Chunk separately by terrace so the trunks and foliage both stay
	# rooted on the stepped floor, even when the camera fades leaves.
	for n in 3:
		var placed: Array[Vector2i]=[]
		for p in _pinery:
			if roundi(_level(p)/RISE)==n: placed.append(p)
		var label:="Route111Saplings%d"%n
		Forest111.build_small(self,placed,[],label,"Unused")
		for child in terrain.get_children():
			if child is MultiMeshInstance3D and String(child.name).begins_with(label):
				child.position.y=n*RISE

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

func _trainer_hill() -> void:
	var teal:=_paint("62c5b4")
	var light:=_paint("94decd")
	var shade:=_paint("316a5a")
	var offwhite:=_paint("dee6ee")
	var bright:=_paint("ffffff")
	var stone:=_paint("a4b4c5")
	var dark:=_paint("29315a")
	var base:=RISE*2+1.39
	var x:=31.5
	var front:=15.12
	var p:=Vector3(x,base,front)
	_front=Vector2(TRAINER_HILL.position)*16
	# Upper entrance monument is a closed five-sided glass body and a
	# floating-outline placard, with the real source diamond emblem.
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	_block(p+Vector3(0,1.21,-.96),Vector3(4.59,2.42,1.92),teal,shade)
	for side in [-1,1]:
		var va:=p+Vector3(float(side)*2.22,2.31,-.064)
		var vb:=p+Vector3(0,2.51,.23)
		var d:=Vector3.DOWN*2.22
		_patch(_uv(20.0 if side<0 else 42.0,48,20,43),va,vb,vb+d,va+d)
		_block(p+Vector3(float(side)*2.02,1.21,.034),Vector3(.18,2.43,.16),offwhite,stone)
		_block(p+Vector3(float(side)*1.76,1.12,.051),Vector3(.32,1.48,.10),_paint("9cd5ff"),_paint("4a9483"))
	_block(p+Vector3(0,1.22,.279),Vector3(.142,2.44,.163),shade,teal)
	var crest:=p+Vector3(0,2.96,.19)
	var outline: Array[Vector2]=[Vector2(-2.38,-.53),Vector2(-2.38,.75),Vector2(-1.00,.75),
		Vector2(0,1.25),Vector2(1.00,.75),Vector2(2.38,.75),Vector2(2.38,-.53),
		Vector2(.89,-.53),Vector2(0,-1.04),Vector2(-.89,-.53)]
	for i in outline.size():
		var a:=outline[i]
		var b:=outline[(i+1)%outline.size()]
		var u:=crest+Vector3(a.x,a.y,0)
		var v:=crest+Vector3(b.x,b.y,0)
		_patch(offwhite,crest,u,v,v)
		_patch(stone,u,v,v+Vector3.FORWARD*.18,u+Vector3.FORWARD*.18)
		var u0:=crest+Vector3(a.x*.943,a.y*.86,.019)
		var v0:=crest+Vector3(b.x*.943,b.y*.86,.019)
		_patch(_paint("ffffff" if i%2==0 else "94decd"),crest+Vector3.BACK*.019,u0,v0,v0)
	var top:=crest+Vector3(-2.19,1.19,.051)
	_patch(_hill_logo,top,top+Vector3.RIGHT*4.38,top+Vector3(4.38,-2.21,0),top+Vector3.DOWN*2.21)
	var hill:=_finish()
	hill.name="TrainerHillMonument"
	occluders[hill]=Rect2(28.9,11.17,5.20,3.67)

	# The lower terminal is an original disabled landmark, not a warp.
	# Its doorway is recessed, with colored jambs and dark recess floor.
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var threshold:=Vector3(HILL_PORTAL.x+.5,RISE*2,HILL_PORTAL.y+.97)
	var opening: Array[Vector2]=[Vector2(-.43,0),Vector2(-.43,.77),Vector2(-.30,1.08),
		Vector2(.30,1.08),Vector2(.43,.77),Vector2(.43,0)]
	for j in opening.size()-1:
		var p0:=threshold+Vector3(opening[j].x,opening[j].y,0)
		var p1:=threshold+Vector3(opening[j+1].x,opening[j+1].y,0)
		var q0:=threshold+Vector3(opening[j].x*1.21,opening[j].y*1.16,.02)
		var q1:=threshold+Vector3(opening[j+1].x*1.21,opening[j+1].y*1.16,.02)
		_patch(teal,q0,q1,p1,p0)
		_patch(shade,p0,p1,p1+Vector3.FORWARD*.57,p0+Vector3.FORWARD*.57)
	_patch(dark,threshold+Vector3(-.45,1.09,-.52),threshold+Vector3(.45,1.09,-.52),
		threshold+Vector3(.45,0,-.52),threshold+Vector3(-.45,0,-.52))
	_block(threshold+Vector3(0,.015,-.252),Vector3(.86,.030,.58),stone,dark)
	_finish().name="TrainerHillClosedPortal"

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
