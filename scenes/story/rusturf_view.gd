extends "res://scenes/story/sunlit_town.gd"
## Rusturf Tunnel. Passage floors follow the original metatile's stair
## graph; the shell, cutaway and material colors are presentation only.
const CARDINAL := [Vector2i.UP,Vector2i.RIGHT,Vector2i.DOWN,Vector2i.LEFT]
const OFFSETS := [Vector2i.ZERO,Vector2i.RIGHT,Vector2i.ONE,Vector2i.DOWN]
const STEP_TILE := 543
const RISE := .48
const BEDROCK := .85
const ROUND_ROCK := [515,516,517,518]
const CROWN := [563,564,572,576,577]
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
	art = Image.create(art_margin_x+32,_h*16,false,Image.FORMAT_RGBA8)
	_map_pixels(_w,_h)
	for z in _h:
		for x in _w:
			var t := _tile(Vector2i(x,z))
			if not _floor_uv.has(t):
				_floor_uv[t] = Vector2(x,z)*16
	for t: int in [513,514,515,516,517,518,519,521,529,537,543,593]:
		_grade_tile(t)
	art.fill_rect(Rect2i(art_margin_x,0,2,2),Color("372e28"))
	# Split different crops of the original stone grain into broad erosion
	# surfaces. The front faces shouldn't repeat the 2D tile's outline as
	# a high-contrast brick pattern at the end of each world cell.
	var grain := Vector2i(_floor_uv[529])
	for y in 16:
		for x in 16:
			var sample := art.get_pixelv(grain+Vector2i((x+y/4)%16,(6+x/3+y)%16))
			var wear := 1.0-.13*smoothstep(.34,1.0,y/15.0)
			art.set_pixel(art_margin_x+x,16+y,sample*Color(wear,wear,wear))
	_resolve_terraces()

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
				# A flat common shelf, then only the protuberances identified
				# by the original raised cap tiles. No noise- or row-height bumps.
				_wall_top[cell] = BEDROCK+(.29 if t in CROWN else 0.0)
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

func _cap_uv(cell: Vector2i,raised: bool) -> Rect2:
	var tile := _area(521 if raised else 529)
	var key := absi(cell.x*36749+cell.y*19891+cell.x*cell.y*173)
	# Mirrored crops of the same source, with no change to shelf height.
	if key%2==1:
		tile.position.x += tile.size.x
		tile.size.x = -tile.size.x
	if key%5<2:
		tile.position.y += tile.size.y
		tile.size.y = -tile.size.y
	return tile

func _wall_mesh() -> void:
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_smooth_group(-1)
	for cell: Vector2i in _wall_top:
		var h: float = _wall_top[cell]
		var t := _tile(cell)
		var luminosity := .884+.053*cos(cell.x*.325+cell.y*.312)
		if t in CROWN: luminosity += .038
		_quad_floor(cell,h,_cap_uv(cell,t in CROWN),Color(luminosity,luminosity,luminosity))
		for i in 4:
			var n: Vector2i = cell+CARDINAL[i]
			var low: float = _wall_top.get(n,_height_at(Vector2(n)+Vector2(.5,.5)))
			if _tile(n) in [515,516]: low = _stone_foot(n)
			if _steps.has(n):
				var span: Vector2 = _steps[n]
				low = span.y if i==0 else span.x
			if low>=h-.008: continue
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
	cut *= smoothstep(.22,.64,room_position.y - focus_height);
	vec2 frag = floor(FRAGCOORD.xy);
	float noise = fract(52.9829189 * fract(dot(frag,vec2(.06711056,.00583715))));
	if (noise < .76*cut) {
		discard;
	}
	ALBEDO = texture(atlas,UV).rgb * COLOR.rgb;
	ROUGHNESS = 1.0;
}
"""
	_cutaway.set_shader_parameter("atlas",material.albedo_texture)
	wall.material_override = _cutaway

# Geological bedding lines use world-height datums. Adjacent walls meet
# cleanly at the same courses; the shallow bevel is on the face, never
# an individual raised nub along the passage floor or shelf surface.
func _rock_face(a: Vector3,b: Vector3,low: float,out: Vector3,side: int) -> void:
	var cuts := [a.y]
	for c: float in [.85,.48,.08,-.26]:
		if c<a.y-.025 and c>low+.026: cuts.append(c)
	cuts.append(low)
	var tex := Vector2(art_margin_x,16)
	for i in range(cuts.size()-1):
		var high: float = cuts[i]
		var bottom: float = cuts[i+1]
		var chisel := lerpf(high,bottom,.28)
		var top_a := Vector3(a.x,high,a.z)
		var top_b := Vector3(b.x,high,b.z)
		var base_a := Vector3(a.x,bottom,a.z)
		var base_b := Vector3(b.x,bottom,b.z)
		var seam := minf((high-bottom)*.23,.059)
		var n := out*seam+Vector3.UP*(chisel-high)
		var light := .84 if side in [0,3] else 1.0
		# Chisel one diagonal joint into each stratum. Endpoints stay
		# shared with the next wall face, but the inner facets are set
		# back / rotated; shelves don't look like a tiled fence.
		var wave := sin(a.x*4.813+a.z*3.17+high*2.6)
		var u := .485+.171*wave
		var start_middle := top_a.lerp(top_b,u)
		var crest_middle := start_middle+n-out*seam*(.65+.45*wave)+Vector3.UP*wave*.028
		var base_middle := base_a.lerp(base_b,u)
		var hair := Color(light,light*.987,light*.976)
		var dark := hair.darkened(.045)
		_patch(Rect2(tex+Vector2(.22,.31),Vector2(u*15.45,4.05)),start_middle,top_a,top_a+n,crest_middle,hair)
		_patch(Rect2(tex+Vector2(.22+u*15.45,.31),Vector2((1.0-u)*15.45,4.05)),top_b,start_middle,crest_middle,top_b+n,dark)
		_patch(Rect2(tex+Vector2(.22,4.4),Vector2(u*15.45,11.46)),crest_middle,top_a+n,base_a,base_middle,hair)
		_patch(Rect2(tex+Vector2(.22+u*15.45,4.4),Vector2((1.0-u)*15.45,11.46)),top_b+n,crest_middle,base_middle,base_b,dark)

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
