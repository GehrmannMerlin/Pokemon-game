extends RefCounted
## The broad Emerald tree (468/469/476/477), not a scaled-up sapling.
## One shared bark mesh and one shared opaque crown mesh. The map owns
## all positioning, lighting, occlusion and collision; this is pure art.

const ATLAS := Vector2(64,40)
const LEAF := [Vector2(25.5,35.5),Vector2(29.5,35.5),Vector2(33.5,35.5),Vector2(37.5,35.5)]
const BARK := [Vector2(3.5,35.5),Vector2(11.5,35.5),Vector2(7.5,35.5)]
const BRANCHES := [0.27,1.43,2.66,3.89,5.11]
const ROOTS := [0.43,1.56,2.81,4.05,5.36]
const SIDES := 9

static func trunk() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Swollen trunk foot out of a real root network, a narrow, slightly
	# leaning bole, then an uneven fork supporting the surrounding arms.
	_pipe(st,[
		Vector3(0,0,0),Vector3(-.012,.087,-.009),Vector3(-.022,.24,-.004),
		Vector3(-.044,.51,.014),Vector3(-.021,.77,.016),Vector3(.028,1.025,-.03),
		Vector3(.056,1.30,-.031),Vector3(.092,1.57,-.048),Vector3(.12,1.79,-.056)
	],[.253,.228,.175,.134,.121,.111,.094,.063,.025],14,0,1.0)
	for i in ROOTS.size():
		var angle: float = ROOTS[i]
		var away := Vector3(sin(angle),0,cos(angle)*.9)
		var cross := away.rotated(Vector3.UP,PI*.5)
		var reach := .405 + .044*cos(i*2.9)
		_pipe(st,[
			away*.085+Vector3.UP*(.19+.03*sin(float(i))),away*.205+Vector3.UP*.101,
			away*(reach-.104)+cross*.022+Vector3.UP*.045,away*reach+cross*.051+Vector3.UP*.012
		],[.105,.103,.066,.014],5,i+1,.61)
	for i in BRANCHES.size():
		var direction: float = BRANCHES[i]
		var open := Vector3(sin(direction),0,cos(direction)*.86)
		var bend := open.rotated(Vector3.UP,PI*.5)
		var h := .59+.085*cos(i*2.4)
		var reach := .593+.033*cos(i*1.85)
		_pipe(st,[
			Vector3(-.026,h,.016),open*.205+Vector3.UP*(h+.14),
			open*.377 + bend*.046 + Vector3.UP*(h+.31),
			open*reach - bend*.042 + Vector3.UP*(h+.55),
		],[.078,.068,.053,.025],6,i+4,1.0)
		if i in [0,2,4]:
			_pipe(st,[
				open*.30+Vector3.UP*(h+.226),open*.354+bend*.111+Vector3.UP*(h+.360),
				open*.445+bend*.164+Vector3.UP*(h+.505)
			],[.043,.032,.014],4,i+8,1.0)
	# Two separate upper forks emerge from the continuation of the bole.
	_pipe(st,[Vector3(-.015,1.02,0), Vector3(-.204,1.25,-.125),
		Vector3(-.393,1.56,-.24), Vector3(-.46,1.79,-.26)],[.068,.054,.033,.015],6,11,1.0)
	_pipe(st,[Vector3(.04,1.19,.026), Vector3(.184,1.43,.141),
		Vector3(.357,1.68,.21)],[.066,.041,.013],6,12,1.0)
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

static func crown() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# The chunky umbrella-shaped bottom tier resolves into individual
	# lobes, then smaller offset boughs and a broken apex. All shells
	# overlap their neighbours, not an inner sphere hiding behind them.
	for i in BRANCHES.size():
		var theta: float = BRANCHES[i]
		var from_root := _out(theta)
		var center := from_root*(.50+.035*sin(i*2.37))+Vector3.UP*(.96+.049*cos(i*1.63))
		if i==0: center.y += .036
		var size := Vector3(.468+.031*sin(i*3.0),.415+.026*cos(i*2.30),.457+.023*cos(i*2.71))
		_bough(st,center,size,theta,0,i)
	for i in 5:
		var theta := .83+i*TAU/5 + .078*cos(i*1.51)
		var center := _out(theta)*(.40+.031*cos(i*2.19))+Vector3.UP*(1.453+.057*cos(i*2.62))
		_bough(st,center,Vector3(.456,.404,.421),theta,1,i+5)
	for i in 3:
		var theta := .23+i*TAU/3
		var center := _out(theta)*(.268 if i!=1 else .217)+Vector3.UP*(1.824+.039*sin(i*2.17))
		_bough(st,center,Vector3(.374,.372,.371),theta,2,i+10)
	_bough(st,Vector3(.07,1.958,-.014),Vector3(.357,.321,.357),.91,2,13)
	st.generate_normals()
	st.index()
	return st.commit()

static func _out(theta: float) -> Vector3:
	return Vector3(sin(theta),0,cos(theta)*.89)

static func _bough(st: SurfaceTool, center: Vector3, span: Vector3, angle: float, layer: int, seed: int) -> void:
	var forward := Vector3(sin(angle),0,cos(angle))
	var across := Vector3(forward.z,0,-forward.x)
	var crown_shape := [
		Vector2(.12,-.94),Vector2(.68,-.62),Vector2(.98,-.25),
		Vector2(.963,.27),Vector2(.732,.76),Vector2(.32,.993),
	]
	var prior := PackedVector3Array()
	for ring_i in crown_shape.size():
		var curve: Vector2 = crown_shape[ring_i]
		var ring := PackedVector3Array()
		for k in SIDES:
			var theta := TAU*k/SIDES+.115*cos(seed*2.8)
			var flutes := 1.0+.073*cos(k*2.18+seed)+.051*sin(k*3.47-ring_i*.57)
			var lobe := across*cos(theta)*span.x+forward*sin(theta)*span.z*.96
			var spot := center+lobe*curve.x*flutes+Vector3.UP*(curve.y*span.y+.022*sin(seed+k*2.21+ring_i*.4))
			# The highlight catches the offset shoulder, not a constant
			# sphere ring. Deep undercuts keep the separate boughs readable.
			spot -= forward * curve.y * .079
			ring.append(spot)
		if ring_i>0:
			for k in SIDES:
				var n := (k+1)%SIDES
				var uv_x := 25.3+float(posmod(seed*13+k*5+ring_i*3,21))
				var uv_y := float([26,23,17,11,6,2][ring_i])
				uv_y = maxf(.2,uv_y+float(posmod(k+seed,5))*.44-layer*1.56)
				var ink := Vector2(uv_x,uv_y)
				var mix_light := .89+.067*cos(seed*.96+k*.85)
				if ring_i<=2:
					mix_light *= .83+.049*float(layer)
				elif ring_i>=4:
					mix_light += .05
				_quad(st,ring[k],ring[n],prior[n],prior[k],ink,
					ink+Vector2(7.5,.40),ink+Vector2(7.5,6.6),ink+Vector2(0,6.6),
					Color(mix_light,mix_light,mix_light*.955))
		else:
			for k in SIDES:
				var n := (k+1)%SIDES
				_tri(st,center-Vector3.UP*span.y,ring[n],ring[k],LEAF[0],LEAF[0],LEAF[1],Color(.81,.83,.81))
		if ring_i==crown_shape.size()-1:
			for k in SIDES:
				var n := (k+1)%SIDES
				var tip := center+Vector3.UP*span.y-forward*.085
				var highlight: Vector2 = LEAF[2 if layer==0 else 3]
				_tri(st,tip,ring[k],ring[n],highlight,LEAF[2],LEAF[2],Color(.91,.98,.91))
		prior = ring
	# Short broad blades at the exposed shoulders and edges, folded
	# around a raised vein. They suggest sprays, not scattered spikes.
	for i in 5:
		var d := angle + (i-2)*.43+.11*cos(i+seed)
		var v := _out(d).normalized()
		var root := center+v*(span.z*(.47+.06*cos(i*2.5+seed)))+Vector3.UP*span.y*(.39-.15*float(i%2))
		if i in [1,3]:
			root = center + v * span.z * .65 - Vector3.UP*span.y*.04
		for l in 3:
			var yaw := d+(l-1)*.68
			var out := _out(yaw).normalized()
			var spread := (.225 if i%2==0 else .186) - absf(l-1)*.021
			spread *= .91+.13*sin(seed*.83+i*.32)
			var tip := root + out * spread + Vector3.UP*(.018 + .075*sin(i*.96+seed*1.37+l*.27))
			var ink := 1 if (layer==0 and i%2==1) else 2
			if i%2==0 and layer==2:
				ink = 3
			_leaf(st,root,tip,.075+.011*cos(i*2.31+l*.61),ink,seed+i+l)
	# A folded pair lies over the outer surface of the bough itself.
	# This breaks up the main round clump, not only its outer silhouette.
	for i in 2:
		var normal := _out(angle+(float(i)-.5)*.63).normalized()
		var sideways := Vector3(normal.z,0,-normal.x)
		var leaf_base := center+normal*span.z*.855+Vector3.UP*span.y*.32
		var leaf_tip := leaf_base + normal*.096 + sideways*(.083 if i==0 else -.086)-Vector3.UP*.172
		_leaf(st,leaf_base,leaf_tip,.102,2 if layer==0 else 3,seed+i)

static func _leaf(st: SurfaceTool,base: Vector3,tip: Vector3,width: float,ink: int,seed: int) -> void:
	var v := tip-base
	var slit := Vector3(-v.z,0,v.x).normalized()*width
	var seam := base+v*.53+Vector3.UP*.064
	var shoulder := base+v*.61+Vector3.UP*.019
	var left := shoulder-slit+Vector3.UP*(.008*cos(seed))
	var right := shoulder+slit+Vector3.UP*(.012*sin(seed))
	var face: Vector2 = LEAF[ink]
	var shade: Vector2 = LEAF[maxi(ink-1,0)]
	var sheen := .94+.052*cos(seed*2.4)
	var count := Color(sheen,sheen,sheen)
	_tri(st,base,left,seam,shade,face,face,count)
	_tri(st,seam,left,tip,face,face,face,count)
	_tri(st,base,seam,right,shade,face,shade,count)
	_tri(st,seam,tip,right,shade,face,shade,count)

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

