extends RefCounted
## The broad Emerald tree (468/469/476/477), not a scaled-up sapling.
## One shared bark mesh and one shared opaque crown mesh. The map owns
## all positioning, lighting, occlusion and collision; this is pure art.

const ATLAS := Vector2(64,40)
const LEAF := [Vector2(25.5,35.5),Vector2(29.5,35.5),Vector2(33.5,35.5),Vector2(37.5,35.5)]
const BARK := [Vector2(3.5,35.5),Vector2(11.5,35.5),Vector2(7.5,35.5)]
# Opposite branch pairs give the round species a centered, open fork.
# Varying the flare by depth keeps the root from looking like a wheel.
const ARMS := [.51, PI*.5, PI-.51]
const ROOTS := [.43, 1.47, 2.60]

static func trunk() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_pipe(st,[
		Vector3.ZERO,Vector3(0,.075,-.008),Vector3(.006,.212,-.004),
		Vector3(-.008,.463,.013),Vector3(0,.693,.016),Vector3(0,1.00,-.012),
		Vector3(.012,1.386,-.04),Vector3(0,1.81,-.05)
	],[.247,.224,.183,.145,.126,.105,.074,.022],14,0,1.0)
	for sign_x: float in [-1,1]:
		for i in ROOTS.size():
			var angle: float = ROOTS[i]
			var away := Vector3(sign_x*sin(angle),0,cos(angle)*.9)
			var cross := away.rotated(Vector3.UP,sign_x*PI*.5)
			var reach: float = [.407,.446,.387][i]
			_pipe(st,[
				away*.085+Vector3.UP*.205,away*.203+Vector3.UP*.106,
				away*(reach-.107)+cross*.022+Vector3.UP*.045,away*reach+cross*.051+Vector3.UP*.012
			],[.105,.097,.059,.012],5,i+1,.61)
		for i in ARMS.size():
			var angle: float = ARMS[i]
			var out := Vector3(sign_x*sin(angle),0,cos(angle)*.86)
			var bend := out.rotated(Vector3.UP,sign_x*PI*.5)
			var h: float = [.597,.534,.616][i]
			var elbow := out*.34 + bend*.029 + Vector3.UP*(h+.30)
			_pipe(st,[
				Vector3(0,h,.01),out*.182+Vector3.UP*(h+.118),elbow,
				out*.580 - bend*.027 + Vector3.UP*(h+.57),
			],[.080,.070,.051,.019],5,i+4,1.0)
			if i==1:
				_pipe(st,[elbow,out*.403+bend*.11+Vector3.UP*(h+.40),
					out*.471+bend*.191+Vector3.UP*(h+.565)],[.043,.029,.012],4,i+8,1.0)
		_pipe(st,[Vector3(0,.946,0),Vector3(sign_x*.197,1.21,-.08),
			Vector3(sign_x*.372,1.50,-.138),Vector3(sign_x*.452,1.71,-.121)],
			[.070,.052,.030,.014],5,11,1.0)
	st.generate_normals()
	st.index()
	return st.commit()

static func _pipe(st: SurfaceTool, line: Array, radii: Array, sides: int, seed: int, flatten: float) -> void:
	var prior := PackedVector3Array()
	for j in line.size():
		var p: Vector3 = line[j]
		var tangent: Vector3 = (line[mini(j+1,line.size()-1)] - line[maxi(0,j-1)]).normalized()
		var direction := Vector3.BACK if absf(tangent.z)<.85 else Vector3.RIGHT
		var a := tangent.cross(direction).normalized()
		var b := a.cross(tangent).normalized()
		var r: float = radii[j]
		var ring := PackedVector3Array()
		for k in sides:
			var angle := TAU * k / sides
			var fissure := .86 if (k+seed)%4==1 else 1.04+.036*sin(k*3.4+seed+j*.4)
			var offset := (a*cos(angle)+b*sin(angle)) * r * fissure
			var point := p+Vector3(offset.x,offset.y*flatten,offset.z)
			point.y = maxf(0,point.y)
			ring.append(point)
		if j==0:
			for k in sides:
				var n := (k+1)%sides
				_tri(st,p,ring[k],ring[n],BARK[0],BARK[0],BARK[0],Color(.74,.70,.66))
		else:
			for k in sides:
				var n := (k+1)%sides
				var lane := (k+seed)%4
				var ink_index := [1,0,2,1][lane] as int
				var age := .82 + .10*cos(seed*.51+k*.64)
				# A short strip of real grey bark grain on the lit side,
				# with the dark run continuing along each modeled groove.
				var ink: Vector2 = BARK[ink_index]
				var upper := ink
				if lane==2:
					var x := 41.5 + float(posmod(seed*7+k*3,15))
					ink = Vector2(x,36.9)
					upper = Vector2(x+.55,34.15)
				_quad(st,ring[k],ring[n],prior[n],prior[k],upper,upper,ink,ink,Color(age,age*.952,age*.88))
		if j==line.size()-1:
			for k in sides:
				var n := (k+1)%sides
				_tri(st,ring[k],p,ring[n],BARK[1],BARK[2],BARK[1],Color.WHITE)
		prior = ring

# The leafy edge follows the sprite's broad shoulders, rather than
# tapering to a point made from several stacked, individually offset balls.
# Only the tips of the sprays vary; the canopy and its six main scallops
# stay centered over the paired root cells in all four directions.
const DEPTH := .915
const SECTORS := 24
const BANDS := 8
const SPRAYS := [5,8,11,13,14,14,13,11,8]

static func crown() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_inner_foliage(st)
	st.set_smooth_group(-1)
	for row in SPRAYS.size():
		var count: int = SPRAYS[row]
		for i in count:
			var angle := TAU*(i+.5*(row%2))/count + .048*sin(2.13*i+row)
			var arc := .104 + row*.273 + .071*cos(6*angle + row*.82)
			_spray(st,arc,angle,row,i)
	# Two small crossed terminal shoots cover the last visible pocket at
	# the apex, without a pointed leader or a radiating, bare center.
	for i in 9:
		var phi := i*2.4+.59
		var run := Vector3(sin(phi),-.08,cos(phi)).normalized()
		var bud := Vector3(.011*sin(i*3.4),2.179+i*.002,.019*cos(i*2.4))-run*.056
		_leaf(st,bud,run,Vector3(run.z,0,-run.x),Vector3.UP,
			.238+.037*cos(phi),.081+.009*sin(i*1.84),2 if i%3==0 else 3,.937)
	st.generate_normals()
	st.index()
	return st.commit()

# A continuous understorey catches contact shade through the gaps between
# sprays. Narrow clefts separate low boughs; the apex has no central spike.
static func _site(arc: float, angle: float) -> Vector3:
	var reach := sin(arc)
	var flank := cos(angle*6.0)
	var r := reach*(.901+.014*reach+.032*flank*reach-.045*cos(arc))
	var height := 1.425+.786*cos(arc) - .052*flank*reach*reach
	return Vector3(r*sin(angle),height,r*cos(angle)*DEPTH)

static func _inner_foliage(st: SurfaceTool) -> void:
	var prev := PackedVector3Array()
	for band in range(1,BANDS+1):
		var ring := PackedVector3Array()
		for i in SECTORS:
			ring.append(_site(PI*band/(BANDS+1),TAU*i/SECTORS))
		var shade: Vector2 = LEAF[0 if band>=7 else 1]
		var light := .74+.19*cos(PI*band/(BANDS+1))
		var tint := Color(light,light,light*.96)
		for i in SECTORS:
			var n := (i+1)%SECTORS
			if band==1:
				_tri(st,Vector3.UP*2.211,ring[n],ring[i],shade,shade,shade,tint)
			else:
				_quad(st,prev[i],prev[n],ring[n],ring[i],shade,shade,shade,shade,tint)
			if band==BANDS:
				_tri(st,Vector3.UP*.639,ring[i],ring[n],shade,shade,shade,tint)
		prev = ring

# Three blades spread from the same outward-facing bud. Stagger the buds
# in adjacent rows; steer each fan along the local dome, not world down.
static func _spray(st: SurfaceTool, arc: float, angle: float, row: int, index: int) -> void:
	var out := Vector3(sin(angle),0,cos(angle))
	var side := Vector3(out.z,0,-out.x)
	var normal := (out*sin(arc) + Vector3.UP*cos(arc)).normalized()
	var along := out*cos(arc)-Vector3.UP*sin(arc)
	var phase := index*2.377 + row*1.89
	var span := .299+.027*cos(phase)-(.058 if row==0 else .0)
	var width := .099+.008*sin(phase)
	var base := _site(arc,angle)-normal*.031
	var light := .904+.057*cos(angle*6-.4*row)+.024*sin(phase)
	var shade := 3 if row < 2 else (2 if row < 5 else 1)
	var young := cos(angle*6+row*1.10)>.30
	if young and row in [2,3,5]:
		shade += 1
	if row in [4,5] and sin(phase)<-.55:
		shade = 1
	for blade: int in [-1,1,0]:
		var offset := float(blade)*.786 + .26*sin(phase) + .052*cos(phase*2+blade)
		var run := along*cos(offset) + side*sin(offset)
		var lateral := side*cos(offset) - along*sin(offset)
		var middle := blade==0
		var stem := base+side*float(blade)*.017
		var pigment := shade
		if not middle and shade>1 and (row+index+blade)%3==0:
			pigment = maxi(shade-1,0)
		_leaf(st,stem,run,lateral,normal,span*(1.087 if middle else .98+.106*sin(phase+blade)),
			width*(1.04 if middle else .96),pigment,light+(.048 if middle else .0))
	# Alternate short shoots between the main sprays. Their back leaves
	# fold away from the long axis, breaking up the sunflower pattern.
	if (row in [1,2,3,4,5,6] and (row+index)%2==0) or row==7:
		var turn := .46*sin(phase*2.47)
		_leaf(st,base+normal*.009,-along*cos(turn)+side*sin(turn),
			-side*cos(turn)-along*sin(turn),normal,span*.71,width*.8,shade,light*.95)

# A pointed ovate blade with a raised central crease, two separate
# shoulders and a turned-down tip. One palette swatch per face prevents
# stretched pixels across leaves, especially at the crown's apex.
static func _leaf(st: SurfaceTool, stem: Vector3, run: Vector3, lateral: Vector3,
		normal: Vector3, length: float, width: float, ink: int, light: float) -> void:
	var mid := stem+run*length*.51+normal*(.083+width*.25)
	var tip := stem+run*length+normal*.057
	var uv: Vector2 = LEAF[ink]
	for sign_x: float in [-1,1]:
		var side := lateral * sign_x * width
		var a := stem+run*length*.29+side*.94+normal*.060
		var b := stem+run*length*.695+side*.82+normal*.063
		var value := light*(.80 if sign_x<0 else 1.0)
		st.set_uv(uv/ATLAS)
		# Lift the ridge of each blade and roll both margins into shadow.
		# The paired gradients keep the vein visible even in flat light.
		var edge := Color(value*.80,value*.83,value*.77)
		var ridge := Color(value*1.13,value*1.16,value*1.04)
		var end := edge.lerp(ridge,.46)
		var corners := [stem,a,b,tip] if sign_x>0 else [tip,b,a,stem]
		for j in 3:
			st.set_color(ridge)
			st.add_vertex(mid)
			st.set_color(end if corners[j]==tip else edge)
			st.add_vertex(corners[j])
			st.set_color(end if corners[j+1]==tip else edge)
			st.add_vertex(corners[j+1])

static func _tri(st: SurfaceTool,a: Vector3,b: Vector3,c: Vector3,ua: Vector2,ub: Vector2,uc: Vector2,color: Color) -> void:
	st.set_color(color)
	st.set_uv(ua/ATLAS)
	st.add_vertex(a)
	st.set_uv(ub/ATLAS)
	st.add_vertex(b)
	st.set_uv(uc/ATLAS)
	st.add_vertex(c)

static func _quad(st: SurfaceTool,a: Vector3,b: Vector3,c: Vector3,d: Vector3,ua: Vector2,ub: Vector2,uc: Vector2,ud: Vector2,tint: Color) -> void:
	_tri(st,a,b,c,ua,ub,uc,tint)
	_tri(st,a,c,d,ua,uc,ud,tint)

