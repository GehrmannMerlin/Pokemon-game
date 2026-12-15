extends "res://scenes/story/route_104_view.gd"
## Render the original track at the foot of the ridge. Elevation 4 and 5
## remain the only walkable terraces; the rest is authored collision.
## Never add a path from Route 116 to Verdanturf through the mountain.
const RISE := .68
const ROCK := [104,105,107,109,112,113,114,115,116,117,120,121,123,124,125,137,
	145,147,148,155,156,159,162,167,169,175,182,190,191,225,432,496,497,827,828]
const HOUSE := Rect2i(36,5,5,4)
const FACES := [Vector2i.UP,Vector2i.RIGHT,Vector2i.DOWN,Vector2i.LEFT]
const CORNERS := [Vector2i.ZERO,Vector2i.RIGHT,Vector2i.ONE,Vector2i.DOWN]
var _ridge := {}
var _steps := {}
var _levels := {}
var _distance := {}
var _cut := {}
var _ridge_occlusion: ShaderMaterial

func _padded_rows() -> Vector2i:
	return Vector2i(-14,map_height+16)

func _columns(y: int) -> Vector2i:
	return Vector2i(0, 80 if y>=map_height else map_width+12)

func _water_extension(_x: int,_y: int) -> bool:
	return false

func _collect_trees() -> void:
	for z in map_height:
		for x in map_width-1:
			if not TREE_TOP_LEFT.has(_tile(Vector2i(x,z))) or not TREE_TOP_RIGHT.has(_tile(Vector2i(x+1,z))):
				continue
			trees.append(Vector2i(x,z))
	for z in range(-14,map_height+16,2):
		# Verdanturf owns the decorative hedge just beyond this point.
		# Leave original on-map crowns and the ground apron intact.
		var limit := 40 if z<0 else 64 if z>=map_height else 0
		for x in range(0,limit,2):
			trees.append(Vector2i(x,z))
	for root_cell in trees:
		for z in 2:
			for x in 2:
				shadows[root_cell+Vector2i(x,z)] = root_cell

func _tile(cell: Vector2i) -> int:
	if not Rect2i(0,0,map_width,map_height).has_point(cell):
		return 113 if cell.y<0 and cell.x>=41 or cell.x>=map_width else 1
	return int(town.map_data.grid[cell.y][cell.x].metatile_id)

func _tint_floor(tile: int, cell: Vector2i) -> Rect2:
	var origin := Vector2(art_margin_x,0)
	if shadows.has(cell):
		origin += Vector2(0,64)+Vector2(cell-shadows[cell])*16
	elif HEDGE.has(tile):
		origin += Vector2(0,64)+Vector2(cell.x%2,cell.y%2)*16
	return Rect2(origin,Vector2(16,16)).grow(-.25)

func _build_environment() -> void:
	var ledges: Array[Vector2i] = []
	var stones: Array[Vector2i] = []
	var secrets: Array[Vector2i] = []
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for z in range(-14,map_height+16):
		for x in range(_columns(z).y):
			var cell := Vector2i(x,z)
			var tile := _tile(cell)
			if ROCK.has(tile):
				# The solid skirt under the cliffs remains visible when
				# rock above it is being dithered for the player.
				var lower := Vector3(x,-.048,z)
				_patch(Rect2(_sources[113],Vector2(16,16)).grow(-.16),lower,lower+Vector3.RIGHT,
					lower+Vector3(1,0,1),lower+Vector3.BACK,Color(.70,.63,.65))
				if tile==175:
					_steps[cell] = RISE if x==53 else 0.0
				elif tile==167:
					_cut[cell] = true
				else:
					_ridge[cell] = tile
					if tile==225 or tile in [147,148,155,156]:
						stones.append(cell)
					elif tile==432:
						secrets.append(cell)
				continue
			if HEDGE.has(tile):
				_grove.append(cell)
			elif LEDGE.has(tile):
				ledges.append(cell)
			elif tile in [111,133,141,254]:
				_rock_steps.append(cell)
			elif tile==3:
				_sign(x,z)
			elif tile==27:
				_post(x,z)
			elif PATH_ART.has(tile):
				_strip(Rect2(x*16,z*16,16,16).grow(-.06),x,1,Vector2(0,z),Vector2(0,z+1))
			var a := Vector3(x,-.012,z)
			_patch(_tint_floor(tile,cell),a,a+Vector3.RIGHT,a+Vector3(1,0,1),a+Vector3.BACK,Color(.83,.88,.89))
	_finish().name = "Lawn"
	_ledges(ledges)
	_west_ledges()
	_sources[15] = _sources[14]
	_sources[22] = _sources[23]
	_hedges(_grove)
	_relief()
	_stairways()
	for cell: Vector2i in _cut:
		_mouth(cell)
	_landmarks(stones,secrets)
	_rest_house()
	_grass_field()
	_forest()

func _relief() -> void:
	# Distance bands supply the shape of the unwalkable mountain behind
	# the source rims. Walkable heights still come directly from the grid.
	var todo: Array[Vector2i] = []
	for cell: Vector2i in _ridge:
		var tile := int(_ridge[cell])
		var actual := _elevation(cell)
		if tile==113 and actual>0:
			_levels[cell] = _lift(actual)
		for step: Vector2i in FACES:
			var neighbor := cell+step
			if not _ridge.has(neighbor) or _elevation(neighbor)>0:
				_distance[cell] = 0
				todo.append(cell)
				break
	var i := 0
	while i<todo.size():
		var cell := todo[i]
		i += 1
		for step: Vector2i in FACES:
			var next := cell+step
			if _ridge.has(next) and not _distance.has(next):
				_distance[next] = int(_distance[cell])+1
				todo.append(next)
	for cell: Vector2i in _ridge:
		if _levels.has(cell): continue
		var tier := int(_distance.get(cell,8))
		var tile := int(_ridge[cell])
		var h := 1.15+.62*floorf(minf(tier,9)*.68)
		if tile==159:
			h = 1.68
		elif tile in [225,147,148,155,156]:
			h = .75 if cell.x>=65 or cell.x in [42,43] else 1.34
		# Line the true landing areas with a raised shoulder, not a
		# high column whose front might hide the treads entirely.
		for step: Vector2i in FACES:
			var n := cell+step
			if _steps.has(n):
				h = maxf(float(_steps[n])+RISE,.78)
			elif _elevation(n)>=4:
				h = _lift(_elevation(n))+.43
		if tile==159:
			h = 1.74
		_levels[cell] = h
	var summit: Vector2 = _sources[113]
	var stratum: Vector2 = _sources[121]
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_uv2(Vector2.ZERO)
	for cell: Vector2i in _ridge:
		var h: float = _levels[cell]
		var tile: int = _ridge[cell]
		var cap := Rect2(summit+Vector2(.12,.12),Vector2(15.76,15.76))
		if tile in [113,182,190,191] and cell.x<map_width and cell.y>=0:
			cap.position = Vector2(cell)*16+Vector2(.12,.12)
		if tile in [190,191]:
			cap = Rect2(summit+Vector2(.12,.12),Vector2(15.76,15.76))
		var a := Vector3(cell.x,h,cell.y)
		var shade := .94-.07*sin(cell.x*.19+cell.y*.7) if _elevation(cell)==0 else .97
		var tint := Color(shade,shade,shade)
		_patch(cap,a,a+Vector3.RIGHT,a+Vector3(1,0,1),a+Vector3.BACK,tint)
		for face in 4:
			var n: Vector2i = cell+FACES[face]
			var below: float = _levels.get(n,0.0)
			if _steps.has(n): below = float(_steps[n])
			if _cut.has(n) and face==2: below = 1.36
			if below>=h-.005: continue
			var s: Vector2i = cell+CORNERS[face]
			var e: Vector2i = cell+CORNERS[(face+1)%4]
			var upper := Vector3(s.x,h,s.y)
			var end := Vector3(e.x,h,e.y)
			# Only fully opaque rock samples. Edge sprite pixels with
			# baked turf would cut cyan holes through the mountain.
			var side_uv: Vector2 = _sources.get(tile,stratum) if tile in [121,124,137,169] else stratum
			_fold_rock(upper,end,below,side_uv,face)
	var ridge := _finish()
	ridge.name = "Terraces"
	_ridge_occlusion = ShaderMaterial.new()
	_ridge_occlusion.shader = Shader.new()
	_ridge_occlusion.shader.code = """
shader_type spatial;
render_mode cull_disabled, specular_disabled;
uniform sampler2D atlas : source_color, filter_nearest;
uniform vec2 focus_xz;
uniform float foot_height;
varying vec3 location;
varying float rock_y;
varying vec2 rock_xz;
void vertex() {
	location = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	rock_y = VERTEX.y;
	rock_xz = VERTEX.xz;
}
void fragment() {
	vec2 d = location.xz - focus_xz;
	// Dither the nearby rock only where its projection crosses the
	// trainer's body; preserve the actual cliff when walking above it.
	float view_offset = location.y - foot_height - 0.73*d.y;
	float outline = length(vec2(d.x / 1.0, (view_offset - .44) / .88));
	if (d.y > .06 && d.y < 4.0 && outline < 1.0) {
		float stipple = mod(floor(FRAGCOORD.x) + 2.0*floor(FRAGCOORD.y), 7.0);
		if (stipple > floor(smoothstep(.65, 1.0, outline) * 4.0))
			discard;
	}
	vec3 ink = texture(atlas, UV).rgb * COLOR.rgb * vec3(0.94, 0.93, 0.94);
	// UV2 stores the existing upper and lower elevations of each face.
	// Caps keep the original material exactly, including their normals.
	float bed_height = UV2.x - UV2.y;
	if (bed_height > .001) {
		float d = clamp((UV2.x - rock_y) / bed_height, 0.0, 1.0);
		float ridge = sin(dot(rock_xz, vec2(4.18, -3.33)) + 0.75 * sin(rock_xz.x * 7.3 + rock_xz.y * 5.93));
		float broken_edge = .50 + .075 * ridge + .035 * sin(rock_xz.x*10.82 - rock_xz.y*11.65);
		float cleavage = 1.0 - smoothstep(.015, .10, abs(d - broken_edge));
		float lip = 1.0 - smoothstep(.012, .075, abs(d - broken_edge + .098));
		float recess = smoothstep(.052, .16,d) * (1.0 - smoothstep(.32,.47,d));
		float toe = smoothstep(.71, 1.0, d);
		float strength = smoothstep(.12,.58,bed_height);
		float shade = 1.0 + strength * (
			.104 * lip * (.82 + .18 * ridge) - .14 * recess - .135 * cleavage - .235 * toe
		);
		ink *= vec3(shade,shade,shade);
	}
	ALBEDO = ink;
	ROUGHNESS = 1.0;
}
"""
	_ridge_occlusion.set_shader_parameter("atlas",material.albedo_texture)
	ridge.material_override = _ridge_occlusion

func _fold_rock(a: Vector3,b: Vector3,base: float,origin: Vector2,edge: int) -> void:
	# Slanted shelves and inset belts avoid a checkerboard of solid cubes.
	var depth := a.y-base
	var normal := Vector3(FACES[edge].x,0,FACES[edge].y)
	var step := Vector3.DOWN * depth
	var toe := normal * minf(.10,depth*.10)
	var rim := minf(.1,depth*.20)
	var t0 := Vector3.DOWN*rim
	var t1 := step+Vector3.UP*minf(.19,depth*.24)
	# Material metadata only: don't move a vertex or change a source UV.
	surface.set_uv2(Vector2(a.y,base))
	_patch(Rect2(origin,Vector2(16,3)).grow(-.1),b,a,a+t0,b+t0,Color(.9,.87,.86))
	_patch(Rect2(origin+Vector2(0,3),Vector2(16,10)).grow(-.1),b+t0,a+t0,a+t1+toe,b+t1+toe)
	_patch(Rect2(origin+Vector2(0,13),Vector2(16,3)).grow(-.1),b+t1+toe,a+t1+toe,a+step,b+step,Color(.79,.74,.73))
	surface.set_uv2(Vector2.ZERO)

func _elevation(cell: Vector2i) -> int:
	if not Rect2i(0,0,map_width,map_height).has_point(cell): return 0
	return int(town.map_data.grid[cell.y][cell.x].elevation)

func _lift(elevation: int) -> float:
	return maxf(elevation-3,0)*RISE

func _stairways() -> void:
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var uv: Vector2 = _sources[175]
	for cell: Vector2i in _steps:
		var low: float = _steps[cell]
		var rise := RISE if cell.x<54 else .5
		for i in 5:
			var hi := low+rise*(5-i)/5.0
			var start := cell.y+i*.2
			_strip(Rect2(uv+Vector2(0,(i%3)*5),Vector2(16,2)).grow(-.1),cell.x,1,Vector2(hi,start),Vector2(hi,start+.2))
			_strip(Rect2(uv+Vector2(0,(i%3)*5+2),Vector2(16,3)).grow(-.1),cell.x,1,Vector2(hi,start+.2),Vector2(hi-rise/5,start+.2))
	_finish().name = "Stairways"

func _mouth(cell: Vector2i) -> void:
	# The cavity recedes inside the rock. Two jutting cheeks and a cut
	# lintel replace the original black sprite, keeping the portal centred.
	var frame: Vector2 = _sources[167]
	var rock: Vector2 = _sources[145]
	var dark := Rect2(frame+Vector2(7,10),Vector2.ONE)
	var stone := Rect2(rock,Vector2(16,16)).grow(-.18)
	var p := Vector3(cell.x+.5,0,cell.y+1)
	var steps := [Vector2(-.35,0),Vector2(-.35,.82),Vector2(-.24,1.07),Vector2(.23,1.07),Vector2(.35,.82),Vector2(.35,0)]
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 5:
		var a: Vector2 = steps[i]
		var b: Vector2 = steps[i+1]
		var q := p+Vector3(a.x,a.y,-.16)
		var r := p+Vector3(b.x,b.y,-.16)
		var s := p+Vector3(a.x*1.53,a.y+.3,-.045)
		var t := p+Vector3(b.x*1.53,b.y+.3,-.045)
		if i in [0,4]:
			s.y -= .3 if i==0 else 0.0
			t.y -= .3 if i==4 else 0.0
		_patch(stone,s,t,r,q)
		_patch(stone,q,r,r-Vector3.BACK*.72,q-Vector3.BACK*.72,Color(.62,.59,.63))
	_patch(dark,p+Vector3(-.39,1.2,-.88),p+Vector3(.39,1.2,-.88),p+Vector3(.39,0,-.88),p+Vector3(-.39,0,-.88))
	_strip(stone,cell.x,1,Vector2(.001,cell.y),Vector2(.001,cell.y+1))
	_strip(stone,cell.x-.075,1.15,Vector2(1.52,cell.y),Vector2(1.36,cell.y+.954))
	_finish().name = "Mouth%d" % cell.x

func _sync_terrain(focus: Vector2) -> void:
	super(focus)
	for actor in town.entities.get_children():
		if not actors.has(actor) or not actors[actor].visible: continue
		var pos: Vector2 = actor.position/16.0
		var cell := Vector2i(pos.floor())
		if _steps.has(cell) and cell.x<54:
			actors[actor].position.y = float(_steps[cell])+RISE*(1.0-fposmod(pos.y,1.0))
		else:
			actors[actor].position.y = _lift(_elevation(cell))
	_ridge_occlusion.set_shader_parameter("focus_xz",focus)
	var local := focus - Vector2(terrain.position.x,terrain.position.z)
	var player_cell := Vector2i(local.floor())
	var feet := _lift(_elevation(player_cell))
	if _steps.has(player_cell) and player_cell.x<54:
		feet = float(_steps[player_cell])+RISE*(1.0-fposmod(local.y,1.0))
	_ridge_occlusion.set_shader_parameter("foot_height",feet)

func _landmarks(stones: Array[Vector2i], secrets: Array[Vector2i]) -> void:
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var light: Vector2 = _sources[113]
	var face: Vector2 = _sources[225]
	var side := Rect2(face+Vector2(3,4),Vector2(10,9))
	for cell in stones:
		var tile := _tile(cell)
		if tile in [148,155,156]: continue
		var wide := tile==147
		var p := Vector3(cell.x+(1.0 if wide else .5),float(_levels[cell]),cell.y+(.9 if wide else .49))
		var size := 1.16 if wide else .49
		var prior := PackedVector3Array()
		for tier in 4:
			var ring := PackedVector3Array()
			for i in 8:
				var angle := TAU*i/8
				var scale: float = [.83,1.0,.73,.28][tier]
				scale *= size*(.88+.12*cos(i*2.2+cell.x))
				ring.append(p+Vector3(cos(angle)*scale, size*tier*.28, sin(angle)*scale*.66))
			if not prior.is_empty():
				for i in 8:
					var j := (i+1)%8
					_patch(side,ring[i],ring[j],prior[j],prior[i],Color(.86,.82,.84) if i>4 else Color.WHITE)
			prior = ring
		for i in 8:
			_patch(Rect2(light,Vector2(13,13)),prior[i],prior[(i+1)%8],p+Vector3.UP*size*.9,p+Vector3.UP*size*.9)
	_finish().name = "RidgeBoulders"
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var uv: Vector2 = _sources[432]
	var hole := Rect2(uv+Vector2(6,5),Vector2(5,6))
	for cell in secrets:
		var p := Vector3(cell.x+.5,0,cell.y+1.015)
		var h: float = _levels[cell]
		_block(p+Vector3(0,h-.45,.025),Vector3(.42,.44,.14),hole,Rect2(uv+Vector2(4,3),Vector2.ONE))
		_block(p+Vector3(0,h-.19,.037),Vector3(.48,.09,.18),Rect2(uv+Vector2(4,3),Vector2(8,2)),side)
	_finish().name = "SecretBaseHollows"

func _rest_house() -> void:
	_front = Vector2(HOUSE.position)*16
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var plank := _piece(3,43,2,18)
	var shade := _piece(8,40)
	var amber := _piece(6,58)
	_block(Vector3(2.5,.95,1.46),Vector3(4.79,1.9,2.75),_piece(1,39,78,25),plank)
	for x: float in [.23,4.77]:
		for z: float in [.23,1.45,2.88]:
			_block(Vector3(x,.96,z),Vector3(.29,1.92,.29),_piece(4,40,6,24),shade)
			_block(Vector3(x,.22,z),Vector3(.34,.44,.32),_piece(4,57,6,7),shade)
		_block(Vector3(x,.46,1.44),Vector3(.33,.09,2.6),amber,amber)
	for x in [16,48]:
		var p := Vector3((x+8)/16.0,1.22,2.875)
		_block(p,Vector3(.91,1.04,.12),_piece(x+1,41,14,13),shade)
		_block(p+Vector3(0,-.53,.065),Vector3(1.0,.115,.24),_piece(x,55,16,1),plank)
		for drop in [-.17,.18]:
			_block(p+Vector3(0,drop,.063),Vector3(.9,.061,.05),shade,shade)
		_block(p+Vector3(0,0,.071),Vector3(.067,1.03,.049),shade,shade)
	_block(Vector3(2.5,.77,2.85),Vector3(.92,1.54,.095),_piece(32,45,16,18),shade)
	_block(Vector3(2.095,.52,2.915),Vector3(.11,.12,.095),_piece(34,55),_piece(34,55))
	_block(Vector3(2.5,.035,2.87),Vector3(1.04,.07,.32),_piece(33,62),shade)

	var ridge := Vector2(3.16,.89)
	var eave := Vector2(1.95,3.07)
	var back := Vector2(1.95,.012)
	var border := _piece(2,35,76,3)
	for end: Vector2 in [eave,back]:
		_strip(_piece(4,31),0,5,ridge,end)
		for x: float in [0,5]:
			_patch(plank,Vector3(x,ridge.x,ridge.y),Vector3(x,end.x,end.y),
				Vector3(x,1.89,end.y),Vector3(x,1.89,ridge.y))
		for row in 7:
			var a := ridge.lerp(end,float(row)/7)
			var b := ridge.lerp(end,float(row+1)/7)+Vector2(.044,0)
			var v := 3+row*3 if row<3 else 17+(row-3)*4
			for column in 10:
				var x := column*.5
				var u := 2+column*7
				_strip(_piece(u,v,7,4),x,.5,a+Vector2(.045,0),b+Vector2(.05,0))
				_strip(_piece(u+1,v,2,4),x+.055,.116,a+Vector2(.091,0),b+Vector2(.091,0))
				_strip(_piece(u,v+3,7,1),x,.5,b+Vector2(.05,0),b-Vector2(.061,0))
		var crease := ridge.lerp(end,3.0/7)
		_block(Vector3(2.5,crease.x+.04,crease.y),Vector3(5.03,.16,.12),_piece(2,11,76,3),_piece(3,11))
	_block(Vector3(2.5,3.23,.89),Vector3(5.03,.13,.16),_piece(1,1,78,2),_piece(2,2))
	_block(Vector3(2.5,1.97,1.54),Vector3(5.025,.16,3.07),border,shade)
	var home := _finish()
	home.name = "RestHouse"
	home.position = Vector3(HOUSE.position.x,0,HOUSE.position.y+1)
	occluders[home] = Rect2(35.77,3.68,5.44,2.66)
