extends "res://scenes/story/sunlit_town.gd"
## Rusturf Tunnel. Passage floors follow the original metatile's stair
## graph; the shell, cutaway and material colors are presentation only.
const CARDINAL := [Vector2i.UP,Vector2i.RIGHT,Vector2i.DOWN,Vector2i.LEFT]
const OFFSETS := [Vector2i.ZERO,Vector2i.RIGHT,Vector2i.ONE,Vector2i.DOWN]
const STEP_TILE := 543
const RISE := .48
const BEDROCK := 1.12
const ROUND_ROCK := [515,516,517,518]
const FRONT := [536,537,538,539,540]
const CROWN := [545,563,564,572,576,577]
const EXITS := [Vector2i(4,10),Vector2i(18,20),Vector2i(29,16)]

# Retain the shapes and grain of the original pixels, not the fluorescent
# palette. A cool gray-green accent survives only within the dark stone.
const SAND := {
	"9cac52":"b19a79", "839439":"998369", "73c583":"aa9476",
	"5aac62":"a18c71", "5a835a":"8c795f", "94cda4":"baaa8d",
	"b4c56a":"c5ac87",
}
const STONE := {
	"314139":"3e3734", "52625a":"5a514b", "5a835a":"69645b",
	"5aac62":"706963", "73c583":"81756c", "94cda4":"94857a",
	"9cac52":"82776a", "839439":"746659", "b4c56a":"9b8b75",
	"394a00":"453c32", "526208":"665849", "6a7b20":"81725f",
	"deee9c":"d3bd97",
}
var _floor_uv := {}
var _ranks := {}
var _steps := {}
var _wall_top := {}
var _cutaway: ShaderMaterial
var _breakable := {}
var _w: int
var _h: int

func _prepare_art() -> void:
	_w = int(town.map_data.width)
	_h = int(town.map_data.height)
	art_margin_x = 16*_w
	art = Image.create(art_margin_x+128,_h*16,false,Image.FORMAT_RGBA8)
	_map_pixels(_w,_h)
	for z in _h:
		for x in _w:
			var t := _tile(Vector2i(x,z))
			if not _floor_uv.has(t):
				_floor_uv[t] = Vector2(x,z)*16
	for t: int in [513,514,515,516,517,518,519,521,529,537,543,593]:
		_grade_tile(t)
	art.fill_rect(Rect2i(art_margin_x,0,2,2),Color("372e28"))
	_bake_shelf()
	_resolve_terraces()

# Break up the diagonal 529 hatch with contiguous, pixel-sized mineral
# patches. Sample wall courses separately from the original 537 tile.
func _bake_shelf() -> void:
	var grain := Vector2i(_floor_uv[529])
	var noise := FastNoiseLite.new()
	noise.seed = 116
	noise.frequency = .072
	noise.fractal_octaves = 3
	for y in 128:
		for x in 128:
			var n := noise.get_noise_2d(x,y*1.6)
			var sample := art.get_pixelv(grain+Vector2i((x+y/3)%16,(y+x/5)%16))
			var base := Color("726863").lerp(Color("a69889"),clampf(.52+snappedf(n,.24)*.7,0,1))
			art.set_pixel(art_margin_x+x,16+y,base.lerp(sample,.42))

func _grade_tile(tile: int) -> void:
	var pos := Vector2i(_floor_uv[tile])
	var palette := SAND if tile in [513,514,519] else STONE
	for y in 16:
		for x in 16:
			var pixel := pos+Vector2i(x,y)
			var original := art.get_pixelv(pixel)
			var source := original.to_html(false)
			var value := Color(palette[source]) if palette.has(source) else Color("746c63")
			# Faint mineral or lichen flecks, not a green field.
			if tile in [521,529,537,517,518] and source=="5aac62" and (x*9+y*13)%23==0:
				value = Color("69766e")
			art.set_pixelv(pixel,value)

func _configure_daylight() -> void:
	super()
	camera.environment.background_color = Color("171617")
	camera.environment.ambient_light_color = Color.WHITE
	camera.environment.ambient_light_energy = .64
	var key := world.get_node("TownSun") as DirectionalLight3D
	key.light_color = Color("fbf1e7")
	key.light_energy = .104
	key.rotation_degrees = Vector3(-54,-73,0)
	key.shadow_opacity = .72
	var bounce := world.get_node("TownSkyBounce") as DirectionalLight3D
	bounce.light_color = Color("ebecef")
	bounce.light_energy = .024
	for exit: Vector2i in EXITS:
		var spill := OmniLight3D.new()
		spill.name = "ExitLight%d" % exit.x
		spill.light_color = Color("ffe8ca")
		spill.light_energy = .19
		spill.light_specular = 0.0
		spill.omni_range = 2.7
		spill.position = Vector3(exit.x+.49,.48,exit.y+.91)
		world.add_child(spill)

func _tile(cell: Vector2i) -> int:
	if cell.x<0 or cell.x>=_w or cell.y<0 or cell.y>=_h: return 529
	return int(town.map_data.grid[cell.y][cell.x].metatile_id)

func _walkable(cell: Vector2i) -> bool:
	if cell.x<0 or cell.x>=_w or cell.y<0 or cell.y>=_h: return false
	return not town.map_data.grid[cell.y][cell.x].collision_blocked

# Split the walkable grid at the three actual stair metatiles. Solve their
# connecting constraint (north platform one step-rank above south) and
# flood each component. No world coordinate or sprite color encodes height.
func _resolve_terraces() -> void:
	var stair_cells: Array[Vector2i] = []
	var component := {}
	var count := 0
	for z in _h:
		for x in _w:
			var cell := Vector2i(x,z)
			if not _walkable(cell): continue
			if _tile(cell)==STEP_TILE:
				stair_cells.append(cell)
				continue
			if component.has(cell): continue
			var queue: Array[Vector2i] = [cell]
			component[cell] = count
			var head := 0
			while head<queue.size():
				var current := queue[head]
				head += 1
				for dir: Vector2i in CARDINAL:
					var n := current+dir
					if _walkable(n) and not component.has(n) and _tile(n)!=STEP_TILE:
						component[n] = count
						queue.append(n)
			count += 1
	var ranks := {}
	# The long gallery is the most extensive terrace. Use its floor for
	# datum zero; the exact origin has no effect on the puzzle or warps.
	var area := {}
	for cell in component:
		var island: int = component[cell]
		area[island] = int(area.get(island,0))+1
	var datum := 0
	for island in area:
		if area[island]>area[datum]: datum=island
	ranks[datum] = 0
	for iteration in count:
		for cell in stair_cells:
			var a: int = component[cell+Vector2i.UP]
			var b: int = component[cell+Vector2i.DOWN]
			if ranks.has(a): ranks[b] = ranks[a]-1
			elif ranks.has(b): ranks[a] = ranks[b]+1
	for cell in component:
		_ranks[cell] = int(ranks[component[cell]])
	for cell in stair_cells:
		_steps[cell] = Vector2(_ranks[cell+Vector2i.UP],_ranks[cell+Vector2i.DOWN])*RISE

func _height_at(p: Vector2) -> float:
	var cell := Vector2i(p.floor())
	if _steps.has(cell):
		var span: Vector2 = _steps[cell]
		return lerpf(span.x,span.y,floorf(fposmod(p.y,1)*4.0)*.25)
	return float(_ranks.get(cell,0))*RISE

func _stone_foot(cell: Vector2i) -> float:
	var ranks := []
	for offset: Vector2i in CARDINAL:
		var adjacent := cell+offset
		if _ranks.has(adjacent):
			ranks.append(_ranks[adjacent])
	# A cluster can have an inner rock with no directly adjacent sand.
	if ranks.is_empty():
		for corner in [Vector2i.ONE,Vector2i(-1,1),Vector2i(1,-1),-Vector2i.ONE]:
			if _ranks.has(cell+corner): ranks.append(_ranks[cell+corner])
	return float(ranks.min())*RISE if not ranks.is_empty() else 0.0

func _area(t: int) -> Rect2:
	return Rect2(_floor_uv[t],Vector2(16,16)).grow(-.12)

func _build_environment() -> void:
	# Light setup precedes mesh setup in SunlitTown; resolve each exit spill
	# again now that the terrace graph has its final heights.
	for exit: Vector2i in EXITS:
		var lamp := world.get_node("ExitLight%d" % exit.x) as OmniLight3D
		lamp.position.y = _height_at(Vector2(exit)+Vector2(.5,.5))+.48
	var rocks: Array[Vector2i] = []
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_smooth_group(-1)
	for z in range(-12,_h+12):
		for x in range(-12,_w+12):
			var cell := Vector2i(x,z)
			var t := _tile(cell)
			if t in ROUND_ROCK: rocks.append(cell)
			if _steps.has(cell): continue
			if _walkable(cell) or t in [515,516]:
				var shade := .975+.025*cos(x*.23-z*.31)
				var h := _height_at(Vector2(cell)+Vector2(.5,.5)) if _walkable(cell) else _stone_foot(cell)
				_quad_floor(cell,h-.006,_area(514 if t in [514,519] else 513),Color(shade,shade,shade))
			else:
				_wall_top[cell] = _shelf_height(cell)
				# Back the cutaway with stone rather than an empty view or
				# the original 2D map when the near rock face is stippled.
				_quad_floor(cell,-RISE-.054,_area(529),Color(.68,.666,.646))
	_finish().name = "CavernFloor"
	_wall_mesh()
	_stairs()
	for cell: Vector2i in EXITS:
		_exit(cell)
	_rocks(rocks)
	for event: Dictionary in town.map_data.npc_events:
		if String(event.get("graphics_id"))!="OBJ_EVENT_GFX_BREAKABLE_ROCK": continue
		var actor: Node = town.entities.get_node_or_null(String(event.id))
		if actor==null: continue
		var cell := Vector2i(event.cell.x,event.cell.y)
		surface.begin(Mesh.PRIMITIVE_TRIANGLES)
		surface.set_smooth_group(-1)
		_rock_shape(Vector3.ZERO,.47,.84,_area(515),false)
		var model := _finish()
		model.name = "Breakable%d" % cell.y
		model.position = Vector3(cell.x+.5,_height_at(Vector2(cell)+Vector2(.5,.5)),cell.y+.5)
		_breakable[event.id] = model

func _quad_floor(cell: Vector2i,h: float,texel: Rect2,color: Color) -> void:
	var a := Vector3(cell.x,h,cell.y)
	_patch(texel,a,a+Vector3.RIGHT,a+Vector3(1,0,1),a+Vector3.BACK,color)

func _shelf_height(cell: Vector2i) -> float:
	var t := _tile(cell)
	if t in CROWN: return BEDROCK+.38
	# 536..540 are the front run and its corner returns. The lower
	# row of a two-row escarpment has its own continuous landing.
	if t in FRONT:
		for dx in [-1,0,1]:
			var neighbor := cell+Vector2i(dx,0)
			if _tile(neighbor) in FRONT and _tile(neighbor+Vector2i.UP) in FRONT:
				return .48
	# Recess the near edge behind the path. Leave the adjoining mass
	# high enough to see the second ledge behind this one.
	var north := cell+Vector2i.UP
	if _tile(north) in [515,516]: return _stone_foot(north)+.38
	if _ranks.has(north):
		return float(_ranks[north])*RISE+.38
	return BEDROCK

func _shelf_cap(cell: Vector2i,h: float) -> void:
	var uv := Vector2(art_margin_x+posmod(cell.x,8)*16,16+posmod(cell.y,8)*16)
	var a := Vector3(cell.x,h,cell.y)
	var light := .69 if h==BEDROCK else .78
	var tint := Color(light,light,light)
	# Inset the top along exposed edges. Join neighboring rims at a
	# shared diagonal instead of overlaying strips on coplanar rock.
	var corners := PackedVector3Array()
	var exposed := []
	for i in 4:
		var n: Vector2i = cell+CARDINAL[i]
		exposed.append(float(_wall_top.get(n,-1.0))<h)
		corners.append(a+Vector3(OFFSETS[i].x,0,OFFSETS[i].y))
	var inner := corners.duplicate()
	for i in 4:
		if not exposed[i]: continue
		var inset := Vector3(-CARDINAL[i].x,0,-CARDINAL[i].y)*.085
		inner[i] += inset
		inner[(i+1)%4] += inset
	_patch(Rect2(uv,Vector2(16,16)).grow(-.08),inner[0],inner[1],inner[2],inner[3],tint)
	for i in 4:
		if not exposed[i]: continue
		var j := (i+1)%4
		_patch(Rect2(uv+Vector2(.1,.1),Vector2(15.8,2.8)),corners[i],corners[j],inner[j],inner[i],Color(.98,.93,.87))

func _wall_mesh() -> void:
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_smooth_group(-1)
	for cell: Vector2i in _wall_top:
		var h: float = _wall_top[cell]
		_shelf_cap(cell,h)
		for i in 4:
			var n: Vector2i = cell+CARDINAL[i]
			if not _wall_top.has(n) and (n.x < 0 or n.y < 0 or n.x >= _w or n.y >= _h): continue
			var low: float = _wall_top.get(n,_height_at(Vector2(n)+Vector2(.5,.5)))
			if _tile(n) in [515,516]: low = _stone_foot(n)
			if _steps.has(n):
				var span: Vector2 = _steps[n]
				low = span.y if i!=2 else span.x
			if low>=h-.008: continue
			if not _wall_top.has(n): low -= .012
			# The actual opening is modeled independently behind its trigger.
			if n in EXITS and i==0: continue
			var p: Vector2i = cell+OFFSETS[i]
			var q: Vector2i = cell+OFFSETS[(i+1)%4]
			var a := Vector3(p.x,h,p.y)
			var b := Vector3(q.x,h,q.y)
			var d: Vector2i = CARDINAL[i]
			_rock_face(a,b,low,Vector3(d.x,0,d.y),i)
	var wall := _finish()
	wall.name = "CavernWalls"
	_cutaway = ShaderMaterial.new()
	_cutaway.shader = Shader.new()
	_cutaway.shader.code = """
shader_type spatial;
render_mode cull_disabled, specular_disabled;
uniform sampler2D atlas : source_color, filter_nearest;
uniform vec2 focus_xz;
uniform float focus_height = 0.0;
varying vec3 room_position;
void vertex() {
	room_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	vec2 offset = room_position.xz - focus_xz;
	// Elliptical, distance-weighted cutaway only in the camera's shadow
	// of the trainer. Fine irregular coverage avoids visible comb stripes.
	vec2 ellipse = vec2((offset.x + offset.y * .04)*1.16,(offset.y - 1.19)*.80);
	float cut = (1.0 - smoothstep(.22,1.0,length(ellipse)));
	cut *= smoothstep(.18,.60,offset.y);
	cut *= smoothstep(.06,.32,room_position.y - focus_height - .86*offset.y);
	vec2 frag = floor(FRAGCOORD.xy);
	float noise = fract(52.9829189 * fract(dot(frag,vec2(.06711056,.00583715))));
	if (noise < .76*cut) {
		discard;
	}
	ALBEDO = texture(atlas,UV).rgb * COLOR.rgb * 1.25;
	ROUGHNESS = 1.0;
}
"""
	_cutaway.set_shader_parameter("atlas",material.albedo_texture)
	wall.material_override = _cutaway

# A 537 metatile contains two 8px beds. Keep their joints level across
# cells and taper relief to zero at corners so adjoining faces meet.
const PROFILE := [Vector2(0,0),Vector2(.14,.72),Vector2(.34,1),
	Vector2(.72,.84),Vector2(.91,.34),Vector2(1,0)]
const BAND_LIGHT := [1.0,.92,.81,.69,.55]

func _rock_face(a: Vector3,b: Vector3,low: float,out: Vector3,side: int) -> void:
	var cuts := [a.y]
	for y: float in [BEDROCK,.80,.48,0.0]:
		if y<a.y-.13 and y>low+.13: cuts.append(y)
	cuts.append(low)
	var light := .86 if side in [0,3] else 1.0
	for bed in range(cuts.size()-1):
		var high: float = cuts[bed]
		var depth: float = high-cuts[bed+1]
		var seed := sin(a.x*7.2+a.z*3.17+high*18.7)
		var joint := .5+.18*seed
		var widths := [0.0,.10,joint-.055,joint,joint+.055,.91,1.0]
		var bulge := [0.0,.78,1.0,.42,.94,.79,0.0]
		var previous := PackedVector3Array()
		for row in PROFILE.size():
			var ring := PackedVector3Array()
			for k in widths.size():
				var u: float = widths[k]
				var point := a.lerp(b,u)
				point.y = high-depth*PROFILE[row].x
				point += out*minf(.115,depth*.39)*PROFILE[row].y*float(bulge[k])
				ring.append(point)
			if row>0:
				var start: float = PROFILE[row-1].x*8.0
				var end: float = PROFILE[row].x*8.0
				for j in range(6):
					var tone: float = light*BAND_LIGHT[row-1]*(1.0+.07*seed)
					if j in [2,3]: tone *= .81
					var uv: Vector2 = _floor_uv[537]
					uv += Vector2(.09+float(widths[j])*15.82,start+.035)
					var size := Vector2((widths[j+1]-widths[j])*15.82,end-start-.07)
					_patch(Rect2(uv,size),previous[j+1],previous[j],ring[j],ring[j+1],Color(tone,tone,tone))
			previous = ring

func _stairs() -> void:
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_smooth_group(-1)
	var tex := _area(543).position
	for cell: Vector2i in _steps:
		var span: Vector2 = _steps[cell]
		for i in 4:
			var z := cell.y+i*.25
			var h := lerpf(span.x,span.y,i*.25)
			var next := lerpf(span.x,span.y,(i+1)*.25)
			_strip(Rect2(tex+Vector2(1,(i%2)*8+1),Vector2(14,4)),cell.x,1,Vector2(h,z),Vector2(h,z+.25))
			_strip(Rect2(tex+Vector2(1,(i%2)*8+5),Vector2(14,3)),cell.x,1,Vector2(h,z+.25),Vector2(next,z+.25))
	_finish().name = "CavernStairs"

func _exit(cell: Vector2i) -> void:
	var floor_h := _height_at(Vector2(cell)+Vector2(.5,.5))
	var stone := _area(537)
	var lip := _area(593)
	var dark := Rect2(art_margin_x+.25,.25,1.5,1.5)
	var p := Vector3(cell.x+.5,floor_h,cell.y+1)
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_smooth_group(-1)
	for x: float in [-.589,.589]:
		_block(p+Vector3(x,.27,.265),Vector3(.33,.54,.51),stone,lip)
		_block(p+Vector3(x*.94,.51,.27),Vector3(.29,.19,.5),stone,lip)
	_block(p+Vector3(0,.24,.80),Vector3(.97,.49,.04),dark,dark)
	var arch := PackedVector2Array()
	var inner := PackedVector2Array()
	for i in 9:
		var angle := i*PI/8.0
		arch.append(Vector2(.745*cos(angle),.503+.46*sin(angle)))
		inner.append(Vector2(.435*cos(angle),.503+.249*sin(angle)))
	for i in 8:
		var front_a := p+Vector3(arch[i].x,arch[i].y,.028)
		var front_b := p+Vector3(arch[i+1].x,arch[i+1].y,.028)
		var inner_a := p+Vector3(inner[i].x,inner[i].y,.042)
		var inner_b := p+Vector3(inner[i+1].x,inner[i+1].y,.042)
		var depth := Vector3.BACK*.49
		_patch(stone,front_a,front_b,inner_b,inner_a)
		_patch(lip,front_b+depth,front_a+depth,front_a,front_b)
		_patch(stone,inner_a,inner_b,inner_b+depth,inner_a+depth)
		_patch(dark,inner_a+depth,inner_b+depth,p+Vector3(0,.46,.55),p+Vector3(0,.46,.55))
	_strip(_area(514),cell.x+.086,.828,Vector2(floor_h+.012,cell.y+.69),Vector2(floor_h+.012,cell.y+1.67))
	_finish().name = "Exit%d" % cell.x

func _rocks(cells: Array[Vector2i]) -> void:
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_smooth_group(-1)
	for cell in cells:
		var t := _tile(cell)
		var h: float = _wall_top.get(cell,_stone_foot(cell))
		var p := Vector3(cell.x+.5,h,cell.y+.5)
		if t in [515,517]:
			_rock_shape(p,.463,.67 if t==515 else .53,_area(t),t==517)
		else:
			for j in 3:
				var pos := p+Vector3(sin(j*2.09)*.25,0,cos(j*2.09)*.21)
				_rock_shape(pos,.23,.32+.055*j,_area(t),t==518)
	_finish().name = "CavernRocks"

func _rock_shape(p: Vector3,r: float,h: float,texel: Rect2,lichen: bool) -> void:
	var earlier := PackedVector3Array()
	var tone := Color(.90,.92,.91) if lichen else Color(.975,.946,.918)
	for tier in 4:
		var ring := PackedVector3Array()
		var phi := .14*cos(p.x+p.z)
		for i in 7:
			var angle := TAU*i/7 + phi
			var radius := r*float([.79,1.0,.77,.29][tier])*(.92+.08*sin(i*2.91+p.z))
			ring.append(p+Vector3(radius*cos(angle),h*float([0,.23,.73,.95][tier]),radius*sin(angle)*.81))
		if not earlier.is_empty():
			for i in 7:
				var j := (i+1)%7
				var sample := texel.position+Vector2(5+i%4*2,5+tier*2)
				_patch(Rect2(sample,Vector2(2,2)),ring[j],ring[i],earlier[i],earlier[j],tone.darkened(.038*(i%4)))
		earlier=ring
	for i in 7:
		var q := p+Vector3(-.06,h,.08)
		_patch(Rect2(texel.position+Vector2(6,5),Vector2(4,4)),earlier[(i+1)%7],earlier[i],q,q,tone)

func _sync_terrain(focus: Vector2) -> void:
	super(focus)
	_cutaway.set_shader_parameter("focus_xz",focus)
	_cutaway.set_shader_parameter("focus_height",_height_at(focus))
	for actor in town.entities.get_children():
		if not actors.has(actor) or not actors[actor].visible: continue
		actors[actor].position.y = _height_at(actor.position/16.0)
	for id: String in _breakable:
		var actor: Node = town.entities.get_node_or_null(id)
		var show_rock: bool = actor!=null and actors.has(actor) and actors[actor].visible
		_breakable[id].visible = show_rock
		if show_rock:
			actors[actor].visible = false
