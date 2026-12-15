extends RefCounted
## The accepted Verdanturf V4.1 cylinder, used by both towns. The source
## buildings have the same five-cell artwork; only grab each town's pixels
## so every doorway and badge continues to match its own atlas.

var view: CanvasLayer
var surface: SurfaceTool
var art: Image
var lens_at: Vector2i
var badge: Rect2

func _init(source_view: CanvasLayer, lens_origin: Vector2i, badge_origin: Vector2i) -> void:
	view = source_view
	surface = view.surface
	art = view.art
	lens_at = lens_origin
	badge = Rect2(Vector2(badge_origin),Vector2(27,24))

func _uv(x: float,y: float,w := 1.0,h := 1.0) -> Rect2:
	return view._uv(x,y,w,h)

func _block(p: Vector3, size: Vector3, face: Rect2, edge: Rect2) -> void:
	view._block(p,size,face,edge)

func _patch(tex: Rect2,a: Vector3,b: Vector3,c: Vector3,d: Vector3,tint := Color.WHITE) -> void:
	view._patch(tex,a,b,c,d,tint)

func _strip(tex: Rect2,x: float,width: float,top: Vector2,bottom: Vector2) -> void:
	view._strip(tex,x,width,top,bottom)

static func prepare_texture(art: Image, plot: Vector2i, badge_origin: Vector2i, lens_origin: Vector2i) -> void:
	# Isolate the original badge so surrounding pixels never obscure ribs.
	var plaque := plot * 16 + Vector2i(27, 31)
	var bounds := [Vector2i(12, 14), Vector2i(10, 16), Vector2i(9, 17),
		Vector2i(7, 19), Vector2i(6, 20), Vector2i(6, 20), Vector2i(5, 21), Vector2i(5, 21),
		Vector2i(5, 21), Vector2i(4, 22), Vector2i(4, 22), Vector2i(4, 22),
		Vector2i(2, 24), Vector2i(1, 25), Vector2i(0, 26), Vector2i(0, 26),
		Vector2i(0, 26), Vector2i(0, 26), Vector2i(0, 26), Vector2i(0, 26),
		Vector2i(1, 25), Vector2i(2, 24), Vector2i(3, 23), Vector2i(4, 22)]
	for y in bounds.size():
		for x in 27:
			var out := badge_origin + Vector2i(x,y)
			if x >= bounds[y].x and x <= bounds[y].y:
				var c := art.get_pixelv(plaque + Vector2i(x, y))
				if c.a > .25 and c.b >= c.r * .993 and c.b >= c.g * .993:
					art.set_pixelv(out, c)
	_paint_lens(art,lens_origin)

static func sync_glazing(glazing: MeshInstance3D, faded: StandardMaterial3D) -> void:
	if not is_instance_valid(glazing): return
	var parent := glazing.get_parent() as MeshInstance3D
	var paint := glazing.material_override as ShaderMaterial
	var presence := .14 if parent.material_override == faded else 1.0
	if paint.get_shader_parameter("presence") != presence:
		paint.set_shader_parameter("presence",presence)

# Battle Tent: two solid white closures around a cylindrical glass band.
# The roof shoulder only rolls inward ABOVE the upper sill, not across the
# body; the ground outline remains circular in local map coordinates.
const TENT_AXIS := Vector3(2.5, 0.0, 2.321)
const TENT_RIB_COUNT := 8
const TENT_RIB_PHASE := PI / 8.0
const TENT_GLAZE_RADIUS := 2.296
const TENT_GLAZE_LOW := .853
const TENT_GLAZE_HIGH := 1.954
const TENT_TOP := 2.794
const TENT_LENS_EDGE := 2.951
const TENT_LENS_RADIUS := .605

func draw() -> void:
	surface.set_smooth_group(0)
	var ink := _uv(2, 55)
	var base := _uv(14, 69, 5, 4)
	var blue := _uv(15, 48)
	var sky := _uv(62, 55)
	var white := _uv(38, 14)
	var frost := _uv(64, 42)
	var pale := _uv(20, 30)
	var deep := _uv(39, 11)
	var pink := _uv(71, 40)
	var vermilion := _uv(71, 45)
	var peach := _uv(62, 23)
	# White boot shell y=.24–.86, equal-radius blue glass y=.85–1.95,
	# and the solid white roof from the upper rim to the round skylight.
	var tiers := PackedVector2Array([
		Vector2(2.371,0),Vector2(2.435,.071),Vector2(2.438,.123),Vector2(2.395,.224),
		Vector2(2.343,.295),Vector2(2.337,.455),Vector2(2.354,.698),Vector2(2.367,.817),
		Vector2(2.331,.86),Vector2(TENT_GLAZE_RADIUS,.898),Vector2(TENT_GLAZE_RADIUS,1.047),
		Vector2(TENT_GLAZE_RADIUS,1.226),Vector2(TENT_GLAZE_RADIUS,1.451),
		Vector2(TENT_GLAZE_RADIUS,1.67),Vector2(TENT_GLAZE_RADIUS,1.787),
		Vector2(TENT_GLAZE_RADIUS,1.89),Vector2(2.340,1.953),Vector2(2.366,2.02),
		Vector2(2.337,2.101),Vector2(2.269,2.238),Vector2(2.143,2.389),
		Vector2(1.987,2.508),Vector2(1.754,2.614),Vector2(1.509,2.684),
		Vector2(1.171,2.753),Vector2(.905,TENT_TOP)])
	var paint := [ink,base,base,frost,frost,white,white,frost,pale,blue,blue,sky,sky,blue,blue,
		pale,pale,frost,white,white,white,white,white,frost,frost]
	for i in 80:
		var a := TAU * i / 80.0
		var b := TAU * (i + 1) / 80.0
		for j in range(1,tiers.size()):
			var lo := tiers[j - 1]
			var hi := tiers[j]
			var tex: Rect2 = paint[j - 1]
			var tint := Color.WHITE
			if j in [2,3] and i % 10 < 3:
				tex = _uv(11,70,3,4)
			# Dark inner wall sits inboard of the real semi-transparent
			# glazing. Thin lighter verticals show the small internal bays.
			if j in [10,11,12,13,14,15,16]:
				lo.x = 2.213
				hi.x = 2.213
				tex = _uv(36,58) if (i + 1) % 10 < 2 else blue
				tint = Color(.654,.733,.804) if j < 14 else Color(.806,.849,.886)
			if j == 9:
				hi.x = 2.215
			elif j == 17:
				lo.x = 2.215
			_patch(tex,_tent_point(a,hi),_tent_point(b,hi),_tent_point(b,lo),_tent_point(a,lo),tint)
		var c := TENT_AXIS
		_patch(base,_tent_point(b,tiers[0]),_tent_point(a,tiers[0]),c,c)
	for i in TENT_RIB_COUNT:
		var angle := TENT_RIB_PHASE + TAU * i / TENT_RIB_COUNT
		var width := [.445,.625,.586,.514,.514,.586,.625,.445][i] as float
		_tent_rib(angle,width,tiers,[deep,vermilion,pink,peach],i in [1,2,5,6])
	_tent_skylight([_uv(25,19),_uv(26,18),_uv(20,30),frost])

	# Boxed lobby sits forward of the shell. Glass is inset between the
	# wide striped red brick jambs, with separate cheeks, lintel and sill.
	# The shallow vestibule is an attached solid apron. Its side
	# cheeks cross into the cloth shell and the beveled roof ties them
	# together; all rails and the glass sit inside the resulting bay.
	_block(Vector3(2.5,.091,4.256),Vector3(2.32,.182,1.532),base,ink)
	_block(Vector3(2.5,1.585,4.239),Vector3(2.341,.218,1.599),frost,ink)
	for side: int in [-1,1]:
		var x := 2.5 + side*1.023
		_block(Vector3(x,.846,4.222),Vector3(.222,1.483,1.543),vermilion,blue)
		_block(Vector3(x,.313,4.228),Vector3(.236,.11,1.51),frost,base)
		_block(Vector3(x,.779,4.228),Vector3(.238,.084,1.51),pink,vermilion)
	for side: int in [-1, 1]:
		var x := 2.5 + side * .873
		var front := 5.038
		_block(Vector3(x, .776, 4.733), Vector3(.529, 1.552, .609), vermilion, deep)
		_tent_facade(22 if side < 0 else 49, 57, 9, 23, front + .011, .071)
		_tent_facade(23 if side < 0 else 50, 67, 7, 3, front + .024, .045)
		_tent_facade(23 if side < 0 else 50, 73, 7, 3, front + .024, .045)
		for h: float in [.314, .789]:
			_block(Vector3(x - side * .263, h, 4.731), Vector3(.031, .136, .600), frost, pink)
	_block(Vector3(2.5, .723, 4.865), Vector3(1.16, 1.405, .076), _uv(31, 58, 18, 21), deep)
	_tent_facade(32, 58, 16, 20, 4.966, .037)
	_tent_facade(39, 58, 2, 18, 4.979, .044)
	_tent_facade(33, 66, 5, 4, 4.998, .04)
	_tent_facade(42, 66, 5, 4, 4.998, .04)
	_block(Vector3(2.5, .059, 5.021), Vector3(1.145, .119, .224), _uv(33, 78, 14, 2), base)
	_block(Vector3(2.5, 1.605, 4.864), Vector3(2.620, .235, .515), _uv(21, 53), ink)
	_block(Vector3(2.5, 1.732, 4.891), Vector3(2.675, .066, .514), frost, base)
	# The steep triangular housing for the crest is narrow. Leave
	# the two nearby ground-to-sky ribs visible on its sides instead of
	# replacing them with a broad orange roof plane.
	# Short tapered tack joins the trailing visor to its canvas anchor.
	# It closes the undercut in the side view, rather than leaving a
	# floating plate above the casing.
	var neck_left := Vector3(2.168,2.709,3.548)
	var neck_right := Vector3(2.832,2.709,3.548)
	var wing_left := Vector3(1.959,2.682,4.106)
	var wing_right := Vector3(3.041,2.682,4.106)
	_patch(_uv(20,30),neck_left,neck_right,wing_right,wing_left)
	for side: int in [-1,1]:
		var a := neck_left if side < 0 else neck_right
		var b := wing_left if side < 0 else wing_right
		_patch(frost,a,b,Vector3(b.x,2.379,b.z),Vector3(a.x,2.379,a.z))
	var profiles := [Vector3(2.682,4.106,.541),Vector3(2.431,4.436,.752),
		Vector3(2.105,4.724,.949),Vector3(1.763,5.004,1.118)]
	for i in range(1,profiles.size()):
		var u: Vector3 = profiles[i-1]
		var v: Vector3 = profiles[i]
		for side: int in [-1,1]:
			var a := Vector3(2.5 + u.z*side,u.x,u.y)
			var b := Vector3(2.5 + v.z*side,v.x,v.y)
			var m := Vector3(2.5 + (u.z-.098)*side,u.x+.029,u.y+.015)
			var n := Vector3(2.5 + (v.z-.098)*side,v.x+.029,v.y+.015)
			var inner := Vector3(2.5,u.x+.017,u.y+.03)
			var next := Vector3(2.5,v.x+.017,v.y+.03)
			_patch(pink,m,a,b,n)
			_patch(_uv(20,30),inner,m,n,next)
			var soak_a := Vector3(a.x,1.622,a.z)
			var soak_b := Vector3(b.x,1.622,b.z)
			_patch(frost,a,b,soak_b,soak_a)
			_patch(ink,soak_a,soak_b,Vector3(2.5,1.622,b.z),Vector3(2.5,1.622,a.z))
	_block(Vector3(2.5,1.701,5.009), Vector3(2.236,.154,.132), frost, ink)
	var bands := [Vector2(2.623,4.291),Vector2(2.47,4.491),Vector2(2.144,4.779),Vector2(1.802,5.059)]
	var rows := [0.,4.81,14.27,24.0]
	for j in range(1,bands.size()):
		var from: Vector2 = bands[j-1]
		var to: Vector2 = bands[j]
		_strip(Rect2(badge.position+Vector2(0,rows[j-1]),Vector2(27,rows[j]-rows[j-1])),
			1.651,1.698,from,to)

# Rings share an exact polar origin; the small fore-aft squash is
# applied to both shell and ribs, not painted onto the front.
func _tent_point(angle: float, section: Vector2) -> Vector3:
	return TENT_AXIS + Vector3(sin(angle) * section.x, section.y, cos(angle) * section.x * .929)

func _tent_rib(angle: float, width: float, tiers: PackedVector2Array, paints: Array, side_flare: bool) -> void:
	if side_flare:
		_tent_flared_rib(angle,width,tiers,paints)
		return
	# The angular section is pinned to shell radius for the full run.
	# The cross section begins inside the body and finishes outside it.
	var shape := PackedVector2Array([Vector2(-.46,-.061),Vector2(-.52,.039),
		Vector2(-.374,.135),Vector2(-.21,.151),
		Vector2(.21,.151),Vector2(.374,.135),Vector2(.52,.039),Vector2(.46,-.061)])
	var previous := PackedVector3Array()
	var paints_by_face := [0,1,2,3,3,2,1,0]
	for j in tiers.size():
		var v := tiers[j]
		var weight := clampf((v.y - .38) / (TENT_TOP - .38),0,1)
		var span := width * lerpf(1.0,.53,weight*weight)
		var lo := tiers[maxi(0,j-1)]
		var hi := tiers[mini(tiers.size()-1,j+1)]
		var tangent := (hi-lo).normalized()
		var normal := Vector2(tangent.y,-tangent.x)
		if j < 3:
			normal = Vector2.RIGHT
		var row := PackedVector3Array()
		for p in shape:
			var r := v.x + p.y * lerpf(.83,.67,weight) * normal.x
			var y := v.y + p.y * lerpf(.83,.67,weight) * normal.y
			row.append(_tent_point(angle + p.x * span / maxf(v.x,.5),Vector2(r,y)))
		if j > 0:
			for k in row.size():
				var next := (k + 1) % row.size()
				var paint: Rect2 = paints[paints_by_face[k]]
				if j <= 5 and k in [2,3,4]:
					paint = paints[1]
				elif j == 6 and k in [2,3,4]:
					paint = paints[2]
				_patch(paint, row[k],row[next],previous[next],previous[k])
		if j == 0 or j == tiers.size() - 1:
			var center := _tent_point(angle,v)
			for k in row.size():
				_patch(paints[1], row[k], row[(k+1)%row.size()], center, center)
		previous = row

# Unlike the four unchanged centre ribs, the four side ribs widen and
# thicken as they descend. The horizontal cross section is not swept
# around the shell's changing normal: that would reintroduce a kink
# at the pane sills. The inward edge stays inside the same shell.
func _tent_flared_rib(angle: float, width: float, tiers: PackedVector2Array, paints: Array) -> void:
	var upper := PackedFloat32Array([2.41443,2.403,2.350,2.243,2.118,1.879,1.639,1.290,1.017])
	var section := PackedVector2Array([Vector2(-.46,0),Vector2(-.52,.41),
		Vector2(-.399,.86),Vector2(-.262,1),Vector2(.262,1),Vector2(.399,.86),
		Vector2(.52,.41),Vector2(.46,0)])
	var rad := Vector2(sin(angle),cos(angle))
	var tan := Vector2(cos(angle),-sin(angle))
	var paint_order := [0,1,2,3,3,2,1,0]
	var previous := PackedVector3Array()
	for j in tiers.size():
		var y := tiers[j].y
		# The shoulder approaches a single straight run down through both
		# glass rims to the foot. No local bulge or negative transition.
		var outer := 2.573 - .0785 * y if j < 17 else upper[j-17]
		var depth := .151 + .074 * (TENT_TOP - y)
		var span := width * lerpf(1.035,.49,y/TENT_TOP)
		var row := PackedVector3Array()
		for v in section:
			var p := rad * (outer - depth * (1.0 - v.y)) + tan * (span * v.x)
			row.append(TENT_AXIS + Vector3(p.x,y,p.y*.929))
		if j > 0:
			for k in row.size():
				var n := (k+1) % row.size()
				var ink: Rect2 = paints[paint_order[k]]
				if k in [2,3,4]:
					if j <= 5:
						ink = paints[1]
					elif j == 6:
						ink = paints[2]
				_patch(ink,row[k],row[n],previous[n],previous[k])
		if j == 0 or j == tiers.size()-1:
			var mid := rad * (outer - depth*.5)
			var core := TENT_AXIS + Vector3(mid.x,y,mid.y*.929)
			for k in row.size():
				_patch(paints[1],row[k],row[(k+1)%row.size()],core,core)
		previous = row

func mount_glazing(parent: MeshInstance3D) -> MeshInstance3D:
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var lo := Vector2(TENT_GLAZE_RADIUS,TENT_GLAZE_LOW)
	var hi := Vector2(TENT_GLAZE_RADIUS,TENT_GLAZE_HIGH)
	for i in 80:
		var a := TAU * i / 80.0
		var b := TAU * (i+1) / 80.0
		_patch(Rect2(0,0,1,1),_tent_point(a,hi),_tent_point(b,hi),_tent_point(b,lo),_tent_point(a,lo))
	surface.generate_normals()
	var _tent_glazing := MeshInstance3D.new()
	_tent_glazing.name = "BluePanoramaGlass"
	_tent_glazing.mesh = surface.commit()
	_tent_glazing.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var paint := ShaderMaterial.new()
	paint.shader = preload("res://scenes/story/verdanturf_tent_glass.gdshader")
	_tent_glazing.material_override = paint
	parent.add_child(_tent_glazing)
	return _tent_glazing

func _tent_skylight(paints: Array) -> void:
	# Truly circular (not elliptically compressed with the tent), with a
	# recessed blue lens seated against its raised round retaining gasket.
	var rings := PackedVector2Array([Vector2(.902,TENT_TOP-.063),Vector2(.992,TENT_TOP+.015),
		Vector2(1.014,TENT_TOP+.084),Vector2(.967,TENT_TOP+.164),Vector2(.913,TENT_TOP+.194),
		Vector2(.716,TENT_TOP+.194),Vector2(.654,TENT_TOP+.152),Vector2(.627,TENT_LENS_EDGE-.009),
		Vector2(TENT_LENS_RADIUS-.003,TENT_LENS_EDGE-.009)])
	var ink := [0,0,1,2,2,3,0,0]
	var lens_uv := Rect2(Vector2(lens_at) + Vector2(.12,.12),Vector2(32.76,32.76))
	for i in 64:
		var theta := TAU * i / 64.0
		var phi := TAU * (i + 1) / 64.0
		var a := Vector3(sin(theta),0,cos(theta))
		var b := Vector3(sin(phi),0,cos(phi))
		for j in range(1,rings.size()):
			var lo := rings[j - 1]
			var hi := rings[j]
			_patch(paints[ink[j - 1]], _lens_ring(a,hi), _lens_ring(b,hi),_lens_ring(b,lo),_lens_ring(a,lo))
		for j in range(1,9):
			var u := float(j-1)/8
			var v := float(j)/8
			_lens_patch(lens_uv, a*u,b*u,b*v,a*v)

func _lens_ring(d: Vector3, section: Vector2) -> Vector3:
	return TENT_AXIS + d * section.x + Vector3.UP * section.y

func _lens_patch(rect: Rect2, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	var vertices := [a,b,c,d]
	surface.set_color(Color.WHITE)
	for i in [0,1,2,0,2,3]:
		var p: Vector3 = vertices[i]
		var glass_height := TENT_LENS_EDGE + .127 * (1.0 - p.length_squared())
		surface.set_uv((rect.position + (Vector2(p.x,p.z) * .5 + Vector2(.5,.5)) * rect.size) / Vector2(art.get_size()))
		surface.add_vertex(TENT_AXIS + p * TENT_LENS_RADIUS + Vector3.UP * glass_height)

# Preserve the original blue, silver and white swatches while giving the
# bent pane a reflected sky stripe, a pale edge catchlight and darker
# glass at grazing angles. The pattern applies to the pane only.
static func _paint_lens(art: Image, start: Vector2i) -> void:
	var cool := Color("528bc5")
	var gray := Color("62627b")
	var light := Color("c5deee")
	var ice := Color("e6f2f8")
	for y in 34:
		for x in 33:
			var p := (Vector2(x+.5,y+.5)/Vector2(33,34))*2-Vector2.ONE
			var r := p.length()
			var focus := p.dot(Vector2(.54,-.84))
			var sweep := p.dot(Vector2(.42,.90)) + .218 + .13*r*r
			var skylight := (1-smoothstep(.112,.345,absf(sweep))) * (1-smoothstep(.73,.985,r))
			var glint := (1-smoothstep(.023,.06,absf(sweep-.078))) * smoothstep(-.53,-.21,focus) * (1-smoothstep(.42,.68,focus))
			var rim := smoothstep(.705,1.02,r) * (.78+.21*focus)
			var color := cool.lerp(light,clampf(.216+.23*focus+.52*skylight,0,1))
			color = color.lerp(gray,.42*rim).lerp(ice,.40*glint)
			art.set_pixelv(start+Vector2i(x,y),color)


func _tent_facade(x: int, y: int, w: int, h: int, z: float, depth: float) -> void:
	var center := Vector3((x + w * .5) / 16.0, (80 - y - h * .5) * .065, z - depth * .5)
	_block(center, Vector3(w / 16.0, h * .065, depth), _uv(x, y, w, h), _uv(4, 53))
