extends "res://scenes/story/oldale_town.gd"
## Emerald's Mauville, from the local General__Mauville map atlas.
## The source cutouts only supply paint; walls, overhangs and bikes have volume.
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
	# Break each pitch at the little upper eave in the original. The two
	# courses close over a solid rear plane, so rear trim doesn't peek through.
	var crown := Vector2(eaves + 1.21, 1.22)
	var shoulder := Vector2(eaves + .86, 1.67)
	var nose := Vector2(eaves + .07, 3.57)
	var rear := Vector2(eaves + .01, .02)
	var ranges := [[crown, shoulder, 0, 10], [shoulder, nose, 10, split - 10]]
	for section in ranges:
		var a: Vector2 = section[0]
		var b: Vector2 = section[1]
		for k in 4:
			var p := a.lerp(b,k/4.)
			var q := a.lerp(b,(k+1)/4.)
			var v: float = section[2] + section[3]*k/4.
			var dh: float = section[3]/4.
			var width := 4 if annex else 8
			for i in range(0, px, width):
				var x0 := float(i)/16
				var x1 := float(i+width)/16
				var paint := _uv(i + .12, v+.06, width-.24, dh-.12)
				_patch(paint, Vector3(x0,p.x+.02,p.y),Vector3(x1,p.x+.02,p.y),
					Vector3(x1,q.x+.069,q.y+.025),Vector3(x0,q.x+.069,q.y+.025))
				_patch(_uv(i+.22,v+dh-.55,width-.45,.5),Vector3(x0,q.x+.069,q.y+.025),
					Vector3(x1,q.x+.069,q.y+.025),Vector3(x1,q.x-.019,q.y+.025),Vector3(x0,q.x-.019,q.y+.025))
	_patch(_uv(2,12,px-4,split-12),Vector3(w,crown.x,crown.y),Vector3(0,crown.x,crown.y),
		Vector3(0,rear.x,rear.y),Vector3(w,rear.x,rear.y))
	for x in [0., w]:
		_patch(wall,Vector3(x,crown.x,crown.y),Vector3(x,nose.x,nose.y),Vector3(x,eaves,nose.y),Vector3(x,eaves,crown.y))
		_patch(wall,Vector3(x,rear.x,rear.y),Vector3(x,crown.x,crown.y),Vector3(x,eaves,crown.y),Vector3(x,eaves,rear.y))
	_block(Vector3(w*.5,nose.x,3.542),Vector3(w+.035,.15,.15),_uv(2,split-2,px-4,2),trim)
	_block(Vector3(w*.5,crown.x+.03,crown.y),Vector3(w+.025,.10,.155),_uv(1,1,px-2,2),trim)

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
	for y in range(-7, map_height+7):
		for x in range(0, map_width+7):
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
	for y in range(18, map_height+7):
		for x in range(36, map_width+7):
			if x < map_width and y < map_height and not POND.has(int(town.map_data.grid[y][x].metatile_id)):
				continue
			var p := Vector3(x,-.093,y)
			_patch(_tile_rect(Vector2i(clampi(x,36,39),clampi(y,18,19))),p,p+Vector3.RIGHT,p+Vector3(1,0,1),p+Vector3.BACK)
			if y == 18:
				_strip(Rect2(38*16+.14,18*16+.12,15.72,2.5),x,1.,Vector2(.02,y),Vector2(-.09,y+.058))
	_finish().name = "MauvillePond"
