extends "res://scenes/story/oldale_town.gd"
## Emerald's Mauville, from the local General__Mauville map atlas.
## The source cutouts only supply paint; walls, overhangs and bikes have volume.
const CoastalWater := preload("res://scenes/story/early_route.gd")
const SHOPS := {
	"mauville_gym": Rect2i(5, 1, 6, 5),
	"mauville_center": Rect2i(21, 2, 4, 4),
	"mauville_bike_shop": Rect2i(34, 2, 5, 4),
	"mauville_mart": Rect2i(22, 11, 4, 4),
	"mauville_house_1": Rect2i(31, 11, 5, 4),
	"mauville_house_2": Rect2i(18, 11, 4, 4),
	"mauville_game_corner": Rect2i(5, 10, 7, 4),
	"MauvilleAnnex": Rect2i(36, 11, 4, 5),
}
const HEDGE := [14, 22, 198, 199]
const FENCE := [627, 640, 642, 648, 650, 656, 657, 658, 689, 690, 698]
const BIKES := [664, 665, 666]
const POND := [368, 392, 393, 400]
var clip_east := false
var clip_south := false

func _collect_trees() -> void:
	trees.clear()
	shadows.clear()

func _prepare_art() -> void:
	super._prepare_art()
	# Solid inks sampled from the original hedge, flower and bike pixels.
	var inks := ["395200", "398b31", "83c562", "b4ff83", "ffc594", "cd4152",
		"414a6a","83838b","dee6ee","9cb4de","d5b46a"]
	for i in inks.size():
		art.fill_rect(Rect2i(art_margin_x + i * 3, 303, 3, 3), Color(inks[i]))

func _ink(i: int) -> Rect2:
	return Rect2(art_margin_x + i*3 + 1,304,1,1)

func _build_environment() -> void:
	var footprint := {}
	for label: String in SHOPS:
		var box: Rect2i = SHOPS[label]
		for y in range(box.position.y, box.end.y):
			for x in range(box.position.x, box.end.x):
				footprint[Vector2i(x, y)] = true
		_source = Vector2(box.position * 16)
		surface.begin(Mesh.PRIMITIVE_TRIANGLES)
		if label not in ["mauville_center","mauville_mart"]:
			surface.set_smooth_group(-1)
		match label:
			"mauville_center", "mauville_mart": _public_building(label == "mauville_center")
			"mauville_gym": _gym_block(box.size)
			_: _roofed_block(box.size, label)
		var model := _finish()
		model.name = label
		var depth := 3.0 if label in ["mauville_center", "mauville_mart"] else 3.55
		model.position = Vector3(box.position.x, 0, box.end.y - depth)
		var h := model.mesh.get_aabb().size.y
		occluders[model] = Rect2(box.position.x - .13, model.position.z - h * .96, box.size.x + .26, h * .96 + .5)
	_ground(footprint)
	_details(footprint)
	_bike_display()
	_pond()

func _roofed_block(size: Vector2i, label: String) -> void:
	var w := float(size.x)
	var px := size.x * 16
	var py := size.y * 16
	var games := label == "mauville_game_corner"
	var annex := label == "MauvilleAnnex"
	var split := 34 if games else (39 if annex else 40)
	var eaves := 2.02 if games else 1.87
	var wall := _uv(px - 12, py - 15)
	var trim := _uv(3 if games else 7, split - 2)
	_block(Vector3(w * .5, eaves * .5, 1.78), Vector3(w - .24, eaves, 3.47),
		_uv(2, split, px - 4, py - split), wall)
	_block(Vector3(w*.5, .07, 1.83), Vector3(w-.10, .14, 3.4), _uv(2, py-3, px-4, 3), wall)
	for x in [.19, w-.19]:
		for z in [.12, 3.46]:
			_block(Vector3(x, eaves*.51, z), Vector3(.16, eaves*.98, .15), _uv(6, split+2, 2, 12), wall)
	# Glass, door frames and storefront mullions keep their distinct source bays.
	if not annex:
		var x_door := 56 if games else 24
		_block(Vector3(x_door/16., .60, 3.52), Vector3(.88 if games else .79, 1.2, .14),
			_uv(x_door-6, py-18, 12, 18), trim)
		if games:
			for x in [2.55, 4.44]:
				_block(Vector3(x,1.13,3.55),Vector3(.16,1.73,.20),_uv(41,39,3,23),trim)
			_block(Vector3(3.5, 1.74, 3.56), Vector3(1.93,.20,.18), _uv(40,34,32,4), trim)
	if annex:
		_annex_parapet(w,eaves)
	elif games:
		_game_corner_roof(w,eaves,wall,trim)
	else:
		_mauville_clay_roof(w,eaves,wall,trim)

func _mauville_clay_roof(w: float,eaves: float,wall: Rect2,trim: Rect2) -> void:
	# Three buildings share this pink source motif (8 px per rib/pan).
	# Keep the lighter upper band of the Emerald sprite on the front,
	# and close the short, steep rear slope so its lip is properly occluded.
	var ridge := Vector2(eaves+1.50,1.185)
	var chin := Vector2(eaves+.05,3.655)
	var rear := Vector2(eaves+.05,-.105)
	var knee := ridge.lerp(chin,.226)+Vector2(.045,0)
	var wood := _uv(9,39)
	var tint := _uv(11,19)
	_mauville_roof_shell(w,eaves,ridge,knee,chin,rear,wall,tint,trim)
	# Start at the eave: the next course casts a distinct lip and
	# extends DOWNHILL over the previous one, including at the back.
	for row in 8:
		var u := float(8-row)/8.
		var v := float(7-row)/8.
		_mauville_tiles(w,_profile_pos(ridge,knee,chin,v),_profile_pos(ridge,knee,chin,u),v<.23,false,row)
	for row in 6:
		var u := float(6-row)/6.
		var v := float(5-row)/6.
		_mauville_tiles(w,ridge.lerp(rear,v),ridge.lerp(rear,u),v<.20,true,row)
	# Separate front hanging edge, rear fascia and two rake closures.
	for edge: Vector2 in [chin,rear]:
		_block(Vector3(w*.5,edge.x-.046,edge.y),Vector3(w+.16,.133,.125),wood,trim)
	# Terra-cotta ridge cover, pitched both ways and broken into
	# individual ridge cap sections. No sheet extends through the crown.
	var count := roundi(w*2)
	for i in count:
		var a := float(i)*(w+.18)/count-.09
		var span := (w+.18)/count-.008
		var crown := ridge+Vector2(.139,0)
		for sign in [-1.,1.]:
			var side := ridge+Vector2(.041,float(sign)*.134)
			var paint := _uv(4,9) if i%4!=0 else _uv(5,8)
			_strip(paint,a,span,crown,side)
			_strip(_uv(6,9),a,span,side,side-Vector2(.069,0))
		_block(Vector3(a+span*.50,ridge.x+.019,ridge.y),Vector3(span,.04,.23),_uv(6,11),tint)

func _profile_pos(ridge: Vector2,knee: Vector2,edge: Vector2,t: float) -> Vector2:
	return ridge.lerp(knee,t/.226) if t<.226 else knee.lerp(edge,(t-.226)/.774)

func _mauville_roof_shell(w: float,base: float,ridge: Vector2,knee: Vector2,front: Vector2,
		back: Vector2,wall: Rect2,paint: Rect2,trim: Rect2) -> void:
	# Opaque supporting substrate under the courses. Give the ends
	# full gables, plus soffits under both overhangs.
	for pair: Array in [[ridge,knee],[knee,front],[back,ridge]]:
		var a: Vector2 = pair[0]
		var b: Vector2 = pair[1]
		_strip(paint,-.077,w+.154,a-Vector2(.035,0),b-Vector2(.035,0))
		for x: float in [-.078,w+.078]:
			_patch(trim,Vector3(x,a.x-.026,a.y),Vector3(x,b.x-.026,b.y),
				Vector3(x,b.x-.105,b.y),Vector3(x,a.x-.105,a.y))
		for x: float in [.12,w-.12]:
			_patch(wall,Vector3(x,a.x-.085,a.y),Vector3(x,b.x-.085,b.y),
				Vector3(x,base,b.y),Vector3(x,base,a.y),Color(.70,.75,.86))
	var body_front := 3.515
	var body_back := .045
	for eave in [front,back]:
		var end: Vector2 = eave
		var z0 := body_front if end.y>2. else body_back
		_patch(trim,Vector3(-.08,end.x-.105,end.y),Vector3(w+.08,end.x-.105,end.y),
			Vector3(w+.08,base-.023,z0),Vector3(-.08,base-.023,z0))

func _mauville_tiles(w: float,a: Vector2,b: Vector2,lighter: bool,back: bool,row: int) -> void:
	const CROSS := [Vector2(0,.012),Vector2(.10,.012),Vector2(.18,.078),
		Vector2(.31,.078),Vector2(.40,.022),Vector2(.78,.007),Vector2(1,.012)]
	var overlap := (b-a).normalized()*(.026 if row==0 else .067)
	var count := roundi(w*2)
	var size := (w+.155)/count
	var top := a+Vector2(.017,0)
	var tip := b+overlap+Vector2(.082,0)
	var tone := Color(.94,.91,.93) if back else Color.WHITE
	var colors: Array[Rect2] = [
		_uv(6,7 if lighter else 16),
		_uv(7,7 if lighter else 16),
		_uv(4,6 if lighter else 16),
		_uv(7,8 if lighter else 16),
		_uv(3,6 if lighter else 26),
		_uv(3,6 if lighter else 26)]
	var nose := _uv(3,10 if lighter else 34)
	var seam := _uv(6,11 if lighter else 35)
	for column in count:
		var x := column*size-.0775
		for i in CROSS.size()-1:
			var ca: Vector2 = CROSS[i]
			var cb: Vector2 = CROSS[i+1]
			var p := Vector3(x+size*ca.x,top.x+ca.y*.82,top.y)
			var q := Vector3(x+size*cb.x,top.x+cb.y*.82,top.y)
			var r := Vector3(q.x,tip.x+cb.y,tip.y)
			var s := Vector3(p.x,tip.x+ca.y,tip.y)
			var fall := Vector3.DOWN*.086
			var h := r+fall
			var j := s+fall
			var ink: Rect2 = colors[i]
			# Two slightly different panel tones from the same RGB ramp.
			var glaze := tone if column%6!=3 else tone*Color(.985,.974,.989)
			if back:
				_patch(ink,q,p,s,r,glaze)
				_patch(nose if i>=2 else seam,s,r,h,j,glaze)
			else:
				_patch(ink,p,q,r,s,glaze)
				_patch(nose if i>=2 else seam,r,s,j,h,glaze)
			if (column==0 and i==0) or (column==count-1 and i==CROSS.size()-2):
				var outside := p if column==0 else q
				var outer_end := s if column==0 else r
				_patch(seam,outside,outer_end,outer_end+fall,outside+fall,glaze)

func _game_corner_roof(w: float,eaves: float,wall: Rect2,trim: Rect2) -> void:
	# A pressed metal arcade canopy. Reuse the closed ridge/sturdy
	# gables, but retain the twelve long light slots rather than clay ribs.
	var ridge := Vector2(eaves+1.48,1.23)
	var front := Vector2(eaves+.045,3.67)
	var back := Vector2(eaves+.045,-.09)
	var knee := ridge.lerp(front,.235)
	var px := w*16.
	var pink := _uv(9,11)
	var steel := _uv(28,30)
	_mauville_roof_shell(w,eaves,ridge,knee,front,back,wall,pink,steel)
	_strip(_uv(4,4,px-8,27),-.079,w+.158,ridge+Vector2(.02,0),front+Vector2(.045,0))
	# Relief touches only the original one-pixel left bezel, so the
	# windows printed on this panel do not appear doubled or moved.
	for slot in 12:
		var origin := 10.0 + slot*8.0
		var x := (origin-4.)*(w+.158)/(px-8.)-.079
		var a := ridge.lerp(front,.066)+Vector2(.052,0)
		var b := ridge.lerp(front,.704)+Vector2(.069,0)
		_strip(_uv(origin,9),x,.049,a,b)
		_strip(_uv(origin,9),x,.049,b,b-Vector2(.021,0))
	for row in 6:
		var a := ridge.lerp(back,row/6.)
		var b := ridge.lerp(back,(row+1)/6.)
		_strip(pink,-.08,w+.16,b+Vector2(.061,-.038),a+Vector2(.014,0))
		_strip(_uv(6,19),-.08,w+.16,b+Vector2(.061,-.038),b-Vector2(.023,.038))
	for edge: Vector2 in [front,back]:
		_block(Vector3(w*.5,edge.x-.037,edge.y),Vector3(w+.184,.147,.138),steel,trim)
	_block(Vector3(w*.5,ridge.x+.064,ridge.y),Vector3(w+.162,.132,.173),pink,steel)
	_strip(_uv(4,26,px-8,6),-.084,w+.168,front+Vector2(.043,-.006),front-Vector2(.143,-.002))

func _annex_parapet(w: float,base: float) -> void:
	# The non-enterable yellow annex has a grey square coping around
	# a flat roof in the source. No added ridge or sloped clay tiles.
	var outer := _uv(4,5)
	var edge := _uv(5,34)
	var lip := _uv(2,9)
	_block(Vector3(w*.5,base+.13,1.76),Vector3(w-.17,.27,3.50),edge,outer)
	_block(Vector3(w*.5,base+.245,1.76),Vector3(w+.078,.17,3.70),_uv(3,35,58,4),edge)
	_patch(_uv(8,9,48,23),Vector3(.04,base+.335,-.028),Vector3(w-.04,base+.335,-.028),
		Vector3(w-.04,base+.337,3.548),Vector3(.04,base+.337,3.548))
	for x: float in [.048,w-.048]:
		_block(Vector3(x,base+.435,1.76),Vector3(.223,.39,3.685),edge,outer)
	for z: float in [-.045,3.574]:
		_block(Vector3(w*.5,base+.435,z),Vector3(w+.08,.39,.223),_uv(3,31,58,6),outer)
		for i in 8:
			_block(Vector3((i+.5)*w*.125,base+.575,z),Vector3(.29,.16,.267),outer,lip)
	for x: float in [.046,w-.046]:
		for i in 6:
			_block(Vector3(x,base+.575,lerpf(.09,3.45,(i+.5)/6.)),Vector3(.267,.16,.26),outer,lip)

func _gym_block(size: Vector2i) -> void:
	var w := float(size.x)
	var px := size.x*16
	var zinc := _uv(9,57)
	var ochre := _uv(20,20)
	var fascia := _uv(8,40)
	_block(Vector3(w*.5, .97, 1.77), Vector3(w-.31,1.94,3.44), _uv(3,46,px-6,34), zinc)
	_block(Vector3(w*.5, .11, 1.80), Vector3(w-.20,.22,3.42), _uv(4,76,px-8,4), zinc)
	# The Emerald Gym has a shallow, ochre rectangular roof with a
	# symmetrical setback, a pale metal fascia and no projecting tunnel.
	var rear := Vector2(2.83,.05)
	var front := Vector2(1.99,3.51)
	for i in 10:
		var a := rear.lerp(front,i/10.)
		var b := rear.lerp(front,(i+1)/10.)
		var v := i*4.
		_strip(_uv(1, v+.12, px-2, 3.7), .02, w-.04, a+Vector2(.03,0), b+Vector2(.03,0))
		_strip(_uv(1, v+3.3, px-2, .45), .02, w-.04, b+Vector2(.03,0), b-Vector2(.027,0))
	for x in [.021,w-.021]:
		_patch(fascia,Vector3(x,rear.x,rear.y),Vector3(x,front.x,front.y),
			Vector3(x,front.x-.18,front.y),Vector3(x,rear.x-.18,rear.y))
		_patch(ochre,Vector3(x,rear.x-.18,rear.y),Vector3(x,front.x-.18,front.y),
			Vector3(x,1.82,front.y),Vector3(x,1.82,rear.y))
	_block(Vector3(w*.5,1.98,3.47),Vector3(w,.16,.14),_uv(1,40,px-2,3),fascia)
	for x in [.29, w-.29]:
		_block(Vector3(x,.98,3.507),Vector3(.22,1.96,.16),_uv(6,49,3,28),zinc)
	_block(Vector3(3.5,.70,3.49),Vector3(1.41,1.40,.23),_uv(39,57,24,23),zinc)
	_block(Vector3(3.5,1.52,3.53),Vector3(1.75,.14,.29),_uv(38,50,27,3),fascia)
	_block(Vector3(1.25,1.19,3.52),Vector3(1.3,.36,.18),_uv(9,58,20,6),zinc)

func _tile_rect(cell: Vector2i) -> Rect2:
	return Rect2(Vector2(cell) * 16.0 + Vector2(.12,.12), Vector2(15.76,15.76))

func _ground(mask: Dictionary) -> void:
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var turf := Rect2(art_margin_x+.16,.16,15.68,15.68)
	var east := map_width if clip_east else map_width + 7
	for y in range(0 if clip_north else -7, map_height if clip_south else map_height + 7):
		for x in range(0, east):
			var cell := Vector2i(x,y)
			var inside := x < map_width and y >= 0 and y < map_height
			var tile := int(town.map_data.grid[y][x].metatile_id) if inside else -1
			var water := POND.has(tile) or (y >= map_height and x >= 36) or (x >= map_width and y >= 18)
			if water:
				continue
			var a := Vector3(x,-.017,y)
			_patch(turf, a, a+Vector3.RIGHT, a+Vector3(1,0,1), a+Vector3.BACK, Color(.83,.88,.89).lerp(Color(.98,1.04,1.01), smoothstep(0, 5, x)))
			if inside and not mask.has(cell) and tile != 1 and not (FENCE.has(tile) or HEDGE.has(tile) or BIKES.has(tile) or tile in [3,4,304,305]):
				a.y = .001
				_patch(_tile_rect(cell),a,a+Vector3.RIGHT,a+Vector3(1,0,1),a+Vector3.BACK,Color(.94,.97,.94))

	_finish().name = "MauvilleTownGround"

func _details(mask: Dictionary) -> void:
	var wood := Rect2(art_margin_x+.5,268.5,5,5)
	var post := _tile_rect(Vector2i(1,4)).grow(-6)
	var metal := _tile_rect(Vector2i(11,6)).grow(-6)
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for y in map_height:
		for x in map_width:
			var cell := Vector2i(x,y)
			if mask.has(cell):
				continue
			var tile := int(town.map_data.grid[y][x].metatile_id)
			var p := Vector3(x+.5,0,y+.5)
			if HEDGE.has(tile):
				_hedge(p, tile in [198,199])

			elif FENCE.has(tile):
				var vertical := tile in [648,650]
				var horizontal := tile in [627,640,642,656,657,658,689,690,698]
				for step in [-.31,.29]:
					var off := Vector3(step if horizontal else 0,0,step if vertical else 0)
					_block(p+off+Vector3(0,.26,0),Vector3(.115,.52,.115),post,wood)
				_block(p+Vector3(0,.30,0),Vector3(.99 if horizontal else .10,.13,.99 if vertical else .10),wood,post)
			elif tile == 4:
				for off in [Vector2(-.22,-.15),Vector2(.19,.13),Vector2(.22,-.28)]:
					var q := p+Vector3(off.x,0,off.y)
					_block(q+Vector3(0,.106,0),Vector3(.052,.21,.052),_ink(2),_ink(1))
					_block(q+Vector3(0,.252,0),Vector3(.21,.13,.079),_ink(5),_ink(4))
					_block(q+Vector3(0,.252,0),Vector3(.083,.13,.23),_ink(4),_ink(5))
					_block(q+Vector3(0,.318,0),Vector3(.071,.046,.070),_ink(10),_ink(10))
			elif tile == 3:
				_sign(x,y)
			elif tile == 305:
				_block(p+Vector3(0,.33,-.37),Vector3(.15,.66,.17),metal,metal)
				_block(p+Vector3(0,.94,-.37),Vector3(.72,.82,.14),Rect2(x*16+2,(y-1)*16+7,12,19),metal)
	_finish().name = "OriginalMauvilleLandscaping"

func _hedge(pos: Vector3, mature: bool) -> void:
	var size := 1.0 if mature else .68
	_block(pos + Vector3.UP*.20*size,Vector3(.15,.4,.15)*size,_ink(0),_ink(0))
	for i in 4:
		var y := (.33 + .23*i)*size
		var radius := (.56 - .079*i)*size
		var center := pos + Vector3.UP*y
		for j in 8:
			var angle := TAU*(j+float(i)*.36)/8.0
			var r := Vector3(cos(angle),0,sin(angle))
			var side := r.rotated(Vector3.UP,PI*.5)
			var top := center + Vector3.UP * .45 * size
			var foot := center + r*radius
			var shoulder := center + (r*.58 + Vector3.UP*.23) * radius
			_patch(_ink(2+int(i>1)),top,top,shoulder+side*radius*.35,shoulder-side*radius*.35)
			_patch(_ink(1+int(j%3==0)),shoulder-side*radius*.35,shoulder+side*radius*.35,foot,foot)
			_patch(_ink(j%2),shoulder+side*radius*.35,center,center,foot)
			_patch(_ink(j%2),center,shoulder-side*radius*.35,foot,foot)

func _bike_display() -> void:
	var tire := _ink(6)
	var silver := _ink(8)
	var blue := _ink(9)
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for y in [3,4]:
		for x in [26.54,28.02,30.54,32.02]:
			var center := Vector3(x,0,y+.55)
			for side in [-1.,1.]:
				var hub := center+Vector3(side*.30,.218,side*.05)
				for i in 10:
					var a := TAU*i/10.
					var b := TAU*(i+1)/10.
					var u := Vector3(cos(a),sin(a),cos(a)*.17)
					var v := Vector3(cos(b),sin(b),cos(b)*.17)
					_rod(hub+u*.205,hub+v*.205,.035,tire)
					if i%2 == 0:
						_rod(hub,hub+u*.19,.010,silver)
			var pedal := center+Vector3(-.05,.231,0)
			var seat := center+Vector3(-.16,.51,-.02)
			var neck := center+Vector3(.22,.55,.037)
			_rod(center+Vector3(-.30,.22,-.05),seat,.036,blue)
			_rod(center+Vector3(-.30,.22,-.05),pedal,.03,silver)
			_rod(seat,pedal,.048,blue)
			_rod(neck,pedal,.042,blue)
			_rod(seat,neck,.03,blue)
			_rod(neck,center+Vector3(.30,.22,.05),.028,silver)
			_block(seat+Vector3(-.045,.021,0),Vector3(.22,.052,.075),tire,tire)
			_block(neck+Vector3(.04,.088,0),Vector3(.068,.045,.22),silver,tire)
	_finish().name = "OriginalBikeDisplay"

func _rod(a: Vector3, b: Vector3, radius: float, paint: Rect2) -> void:
	var side := (b-a).normalized().cross(Vector3.BACK).normalized()*radius
	var depth := Vector3.BACK*radius
	_patch(paint,a-side+depth,b-side+depth,b+side+depth,a+side+depth)
	_patch(paint,b-side-depth,a-side-depth,a+side-depth,b+side-depth)
	_patch(paint,a+side+depth,b+side+depth,b+side-depth,a+side-depth)
	_patch(paint,b-side+depth,a-side+depth,a-side-depth,b-side-depth)

func _pond() -> void:
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var east := map_width if clip_east else map_width + 7
	var atlas := Vector2(art.get_size())
	var continuous := clip_east or clip_south
	for y in range(18, map_height if clip_south else map_height + 7):
		for x in range(36, east):
			if x < map_width and y < map_height and not POND.has(int(town.map_data.grid[y][x].metatile_id)):
				continue
			var p := Vector3(x,-.093,y)
			if continuous:
				# The harbor extends into Route 118: don't render an artificial
				# shore at x=40. The two sides use one phase and the same ink.
				var edges := Color(float(x == 36), 0, float(y == 18), 0)
				_patch(Rect2(Vector2.ZERO, atlas),p,p+Vector3.RIGHT,p+Vector3(1,0,1),p+Vector3.BACK,edges)
			else:
				_patch(_tile_rect(Vector2i(clampi(x,36,39),clampi(y,18,19))),p,p+Vector3.RIGHT,p+Vector3(1,0,1),p+Vector3.BACK)
	var pool := _finish()
	pool.name = "MauvillePond"
	if continuous:
		pool.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pool.material_override = CoastalWater._wave_material(material.albedo_texture,
			(Vector2(37,19)*16+Vector2(.5,.5))/atlas, true)
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for x in range(36, east):
		_strip(Rect2(38*16+.14,18*16+.12,15.72,2.5),x,1.,Vector2(.02,18),Vector2(-.09,18.058))
	_finish().name = "MauvillePondLip"
