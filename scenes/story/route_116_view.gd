extends "res://scenes/story/route_104_view.gd"
## Terrace heights are visual. Route 116 owns passage, elevation and warps.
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
					_steps[cell] = RISE if cell in [Vector2i(53,8),Vector2i(72,8)] else 0.0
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
	ledges.append_array(_rock_steps)
	_ledges(ledges)
	_hedges(_grove)
	_relief()
	_stairways()
	for cell: Vector2i in _cut:
		_mouth(cell)
	_landmarks(stones,secrets)
	_rest_house()
	_grass_field()
	_forest()

# Inclusive east end and layer of each run, traced from Route116's
# metatile rims. Only rock cells consume the runs. Doorways and stairs
# are separate openings. The switchback at x55 stays one full cell wide.
const RIDGE_ROWS := [
	[41,2,43,3,46,4,71,5,81,6],
	[41,2,43,3,46,4,71,5,81,6],
	[41,2,44,3,47,4,75,5,80,6],
	[42,2,44,3,47,4,68,5,70,4,76,5,80,6],
	[42,2,44,3,46,4,51,4,54,5,67,5,69,4,74,3,77,4,81,5],
	[42,2,45,3,53,4,68,5,70,3,73,2,76,3,83,4],
	[44,2,57,3,66,5,70,3,75,2,82,3],
	[44,2,51,3,56,2,57,3,64,4,68,3,81,2],
	[50,2,56,2,57,3,60,4,68,3,81,2],
	[55,1,56,2,57,3,60,4,61,3,69,2,74,1,81,2],
	[55,1,56,2,57,3,60,4,62,3,68,2,77,1,81,2],
	[55,1,56,2,57,3,60,4,62,3,63,2,80,1,81,2],
	[55,1,56,2,62,3,63,2,80,1,81,2],
	[55,1,60,2,62,3,63,2,80,1,81,2],
	[59,1,63,2,80,1,81,2],
	[61,1,80,1,81,2],
	[61,1,80,1,81,2],
	[61,1,80,1,81,2],
]

func _tier(c: Vector2i) -> int:
	if c.y < 0: return 5 if c.x < 72 else 6
	if c.y < RIDGE_ROWS.size():
		var runs: Array = RIDGE_ROWS[c.y]
		for i in range(0,runs.size(),2):
			if c.x <= runs[i]: return runs[i+1]
	return 4

func _turf(c: Vector2i) -> bool:
	if c.x < 64:
		return c.x <= 46 or c.y <= 7 or (c.y == 8 and c.x >= 51) or _tier(c) >= 3 or (c.x >= 56 and _tier(c)==2)
	return c.x < 82 and _tier(c) >= 2

func _relief() -> void:
	for cell: Vector2i in _ridge:
		_levels[cell] = _tier(cell)*RISE
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_smooth_group(-1)
	surface.set_uv2(Vector2.ZERO)
	for cell: Vector2i in _ridge:
		_terrace(cell)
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

void vertex() {
	location = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	rock_y = VERTEX.y;

}
void fragment() {
	vec2 d = location.xz - focus_xz;
	// Dither the nearby rock only where its projection crosses the
	// trainer's body; preserve the actual cliff when walking above it.
	float view_offset = location.y - foot_height - 0.73*d.y;
	float outline = length(vec2(d.x / 1.0, (view_offset - .44) / .88));
	if (view_offset > 0.0 && d.y > .06 && d.y < 4.0 && outline < 1.0) {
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
		// Preserve the pixel clusters in the atlas. Bright facets catch
		// warm light, while cracks retain their cooler violet shadows.
		float value = dot(ink, vec3(.32,.55,.13));
		float light = smoothstep(.10,.36,value);
		vec3 pigment = mix(vec3(.79,.77,.91),vec3(1.04,1.01,1.0),light);
		float toe = smoothstep(.72,1.0,d);
		ink *= pigment * (1.02 - .22*toe);
	}
	ALBEDO = ink;
	ROUGHNESS = 1.0;
}
"""
	_ridge_occlusion.set_shader_parameter("atlas",material.albedo_texture)
	ridge.material_override = _ridge_occlusion

func _neighbor_floor(c: Vector2i) -> float:
	if _cut.has(c): return 2*RISE
	if _steps.has(c): return float(_steps[c])+RISE
	return _levels.get(c,-.012)

# Each end of a boundary segment is one half of a quadratic corner.
# A convex turn cuts into the upper bank. A reentrant turn bends around
# the opposite (lower) quadrant. Both adjoining runs meet at t=.5.
func _rim_sample(cell: Vector2i, face: int, t: float, inset: float) -> Vector2:
	var start := Vector2(cell+CORNERS[face])
	var tangent := Vector2(CORNERS[(face+1)%4]-CORNERS[face])
	var out := Vector2(FACES[face])
	var point := start+tangent*t
	var h: float = _levels[cell]
	var exposed := _neighbor_floor(cell+FACES[face]) < h
	var first := t < .5
	var along := tangent if first else -tangent
	var side := -Vector2i(along)
	var convex := _neighbor_floor(cell+side) < h
	var concave := not convex and _neighbor_floor(cell+side+FACES[face]) >= h
	var dist := minf(t,1.0-t)
	var shift := inset if exposed else 0.0
	var reach := .49
	var corner := start if first else start+tangent
	if not exposed:
		# All three upper quadrants must end at the same arc midpoint.
		# Otherwise the cap leaves a thin triangular crack at the return.
		var diagonal_low := _neighbor_floor(cell+side+FACES[face]) < h
		if convex != diagonal_low:
			var toward_low := -along + (out if diagonal_low else -out)
			point += toward_low*(.25*reach-.75*inset)*(1.0-2.0*dist)
		elif convex:
			point += along*inset*(1.0-2.0*dist)
		return point
	point -= out*shift
	if not convex and not concave: return point
	if dist >= reach: return point
	var sign_turn := 1.0 if convex else -1.0
	var control := corner-out*shift+along*shift*sign_turn
	var a := corner+along*reach-out*shift
	var b := corner-out*reach*sign_turn+along*shift*sign_turn
	return a.bezier_interpolate(a.lerp(control,2.0/3.0),b.lerp(control,2.0/3.0),b,.5*(1.0-dist/reach))

# Distance across the bank, then drop from the lawn. Keep most of the
# width in exposed stone, with a shallow shoulder and a flared foot.
const BANK_PROFILE := [
	Vector2(0,0),Vector2(.065,.009),Vector2(.35,.065),
	Vector2(.59,.29),Vector2(.69,.55),Vector2(.86,.80),Vector2(1,1),
]
const BANK_SHADE := [1.0,1.13,1.04,.94,1.0,.82]
const ROCK_ROWS := [0,1,4,7,10,13,16]

# Project a skewed stone joint through the shoulder and lower face.
# Displace only interior samples: endpoints shared by two runs, the
# grass silhouette, stair openings and the rock foot stay registered.
func _facet_ring(inside: Vector2, outside: Vector2, h: float, depth: float,
		t: float, phase: float) -> PackedVector3Array:
	var ring := PackedVector3Array()
	var weight := minf(1.0,minf(t,1.0-t)*5.0)
	for f: Vector2 in BANK_PROFILE:
		var u := f.x
		var drop := f.y
		if u > .06 and u < 1.0 and weight > 0.0:
			var joint := absf(fposmod(t*1.65 + drop*.56 + phase,1.0)-.5)*2.0
			var fold := clampf(1.5-3.4*joint,-.8,1.0)
			var strength := weight * minf(1.0,minf(u*3.0,(1.0-u)*4.0))
			u += .087*strength*fold
			drop += strength * (.043*joint-.028*fold)
		var v := inside.lerp(outside,u)
		ring.append(Vector3(v.x,h-depth*drop,v.y))
	return ring

func _terrace(cell: Vector2i) -> void:
	var h: float = _levels[cell]
	var grass := _turf(cell)
	var base := Vector2(art_margin_x,0) if grass else Vector2(_sources[113])
	var tint := Color(.86,.93,.85) if grass else Color(1.08,1.01,.89)
	var center := Vector2(cell)+Vector2(.5,.5)
	var mid := Vector3(center.x,h,center.y)
	var ink: Vector2 = _sources[124]
	# Interior cells need no edge profile.
	var interior := true
	for d in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN,Vector2i(-1,-1),Vector2i(1,-1),Vector2i(-1,1),Vector2i(1,1)]:
		if _neighbor_floor(cell+d)<h:
			interior = false
			break
	if interior:
		var a := Vector3(cell.x,h,cell.y)
		_patch(Rect2(base,Vector2(16,16)).grow(-.24),a,a+Vector3.RIGHT,a+Vector3(1,0,1),a+Vector3.BACK,tint)
		return
	for face in 4:
		var neighbor: Vector2i = cell+FACES[face]
		var low := _neighbor_floor(neighbor)
		var wall := low < h-.001
		var last := PackedVector3Array()
		var count := 8 if wall else 2
		var phase := fposmod(cell.x*.38197+cell.y*.61803+face*.23,1.0)
		var side := face in [1,3]
		var origin: Vector2 = _sources[115 if face==3 else 117] if side else ink
		for n in range(count+1):
			var t := float(n)/count
			var inside := _rim_sample(cell,face,t,.435)
			var outside := _rim_sample(cell,face,t,-.14)
			var ring := _facet_ring(inside,outside,h,h-low,t,phase) if wall else PackedVector3Array([Vector3(inside.x,h,inside.y)])
			if n > 0:
				for pt: Vector3 in [mid,last[0],ring[0]]:
					var local := (Vector2(pt.x,pt.z)-Vector2(cell)).clamp(Vector2(.015,.015),Vector2(.985,.985))
					surface.set_color(tint)
					surface.set_uv((base+local*16.0)/Vector2(art.get_size()))
					surface.add_vertex(pt)
				if wall:
					surface.set_uv2(Vector2(h,low))
					for k in BANK_SHADE.size():
						var shade: float = BANK_SHADE[k]
						var color := Color(shade,shade*.98,shade*.96)
						var row: int = ROCK_ROWS[k]
						var span: int = ROCK_ROWS[k+1]-row
						var strip := 2*(n-1)
						if k==0 and grass:
							_patch(Rect2(base+Vector2(n,2),Vector2(2,2)),ring[k],last[k],last[k+1],ring[k+1],Color(.79,.88,.76))
						elif side:
							color *= .78 if face==3 else .95
							var x := 16-row-span if face==3 else row
							var uv := Rect2(origin+Vector2(x,16-strip-2 if face==3 else strip),Vector2(span,2)).grow(-.06)
							if face==3:
								_patch(uv,ring[k+1],ring[k],last[k],last[k+1],color)
							else:
								_patch(uv,last[k],last[k+1],ring[k+1],ring[k],color)
						else:
							var uv := Rect2(origin+Vector2(14-strip,row),Vector2(2,span)).grow(-.06)
							_patch(uv,ring[k],last[k],last[k+1],ring[k+1],color)
					surface.set_uv2(Vector2.ZERO)
			last = ring

func _stairways() -> void:
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var uv: Vector2 = _sources[175]
	for cell: Vector2i in _steps:
		var low: float = _steps[cell]
		var rise := RISE
		for x in [cell.x,cell.x+1]:
			var a := Vector3(x,low+rise,cell.y)
			var b := a+Vector3.BACK
			_patch(Rect2(_sources[121],Vector2(16,16)).grow(-.15),a,b,b-Vector3.UP*rise,a-Vector3.UP*rise)
		for i in 5:
			var hi := low+rise*(5-i)/5.0
			var start := cell.y+i*.2
			_strip(Rect2(uv+Vector2(0,(i%3)*5),Vector2(16,2)).grow(-.1),cell.x,1,Vector2(hi,start),Vector2(hi,start+.2))
			_strip(Rect2(uv+Vector2(0,(i%3)*5+2),Vector2(16,3)).grow(-.1),cell.x,1,Vector2(hi,start+.2),Vector2(hi-rise/5,start+.2))
	_finish().name = "Stairways"

func _mouth(cell: Vector2i) -> void:
	var p := Vector3(cell.x+.5,0,cell.y+1)
	var frame: Vector2 = _sources[167]
	var dark := Rect2(frame+Vector2(7,10),Vector2.ONE)
	var stone := Rect2(_sources[121]+Vector2(1,2),Vector2(13,11))
	var arch := [Vector2(-.43,0),Vector2(-.43,.76),Vector2(-.36,.96),
		Vector2(-.21,1.10),Vector2(0,1.15),Vector2(.21,1.10),
		Vector2(.36,.96),Vector2(.43,.76),Vector2(.43,0)]
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var prev := PackedVector3Array()
	for i in arch.size():
		var v: Vector2 = arch[i]
		var x := clampf(v.x*1.5,-.5,.5)
		var outer := p+Vector3(x,0.0 if i in [0,8] else 2*RISE,0)
		var lip := p+Vector3(v.x*1.16,v.y*1.095,.085)
		var edge := p+Vector3(v.x,v.y,.05)
		var inner := edge+Vector3.FORWARD*.66
		if i>0:
			_patch(stone,prev[0],outer,lip,prev[1])
			_patch(stone,prev[1],lip,edge,prev[2],Color(1.15,1.04,.94))
			_patch(stone,prev[2],edge,inner,prev[3],Color(.42,.36,.39))
		prev = PackedVector3Array([outer,lip,edge,inner])
	_patch(dark,p+Vector3(-.5,1.3,-.61),p+Vector3(.5,1.3,-.61),p+Vector3(.5,0,-.61),p+Vector3(-.5,0,-.61),Color(.16,.13,.18))
	_strip(dark,cell.x,1,Vector2(.004,cell.y),Vector2(.004,cell.y+1.04),Color(.34,.29,.34))
	var roof := Vector2(art_margin_x,0) if cell.x==65 else Vector2(_sources[113])
	_strip(Rect2(roof,Vector2(16,16)).grow(-.2),cell.x,1,Vector2(2*RISE,cell.y),Vector2(2*RISE,cell.y+1),Color(.76,.81,.75) if cell.x==65 else Color(.96,.89,.79))
	_finish().name = "Mouth%d" % cell.x

func _sync_terrain(focus: Vector2) -> void:
	super(focus)
	for actor in town.entities.get_children():
		if not actors.has(actor) or not actors[actor].visible: continue
		var pos: Vector2 = actor.position/16.0
		var cell := Vector2i(pos.floor())
		if _steps.has(cell):
			actors[actor].position.y = float(_steps[cell])+RISE*(1.0-fposmod(pos.y,1.0))
		else:
			actors[actor].position.y = float(_levels.get(cell,0.0))
	_ridge_occlusion.set_shader_parameter("focus_xz",focus)
	var local := focus - Vector2(terrain.position.x,terrain.position.z)
	var player_cell := Vector2i(local.floor())
	var feet := float(_levels.get(player_cell,0.0))
	if _steps.has(player_cell):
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
	# Small flower heads on the high, inaccessible garden above the bend.
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var petal := Rect2(_sources[175]+Vector2(4,1),Vector2.ONE)
	for spot: Vector2 in [Vector2(58.95,9.45),Vector2(60.05,9.45),Vector2(59.5,9.88),
			Vector2(58.95,10.36),Vector2(60.05,10.36),Vector2(59.5,10.8)]:
		var root := Vector3(spot.x,_levels[Vector2i(spot)],spot.y)
		for offset: Vector2 in [Vector2(-.09,0),Vector2(.09,0),Vector2(0,-.09),Vector2(0,.09),Vector2.ZERO]:
			var bud := root+Vector3(offset.x,.08,offset.y)
			var color := Color(1.5,1.1,.34) if offset==Vector2.ZERO else Color(1.42,.43,.36)
			_patch(petal,bud+Vector3(-.065,.04,-.07),bud+Vector3(.065,.04,-.07),
				bud+Vector3(.065,-.04,.07),bud+Vector3(-.065,-.04,.07),color)
	_finish().name = "TerraceFlowers"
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
