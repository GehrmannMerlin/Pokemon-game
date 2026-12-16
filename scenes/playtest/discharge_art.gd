extends RefCounted
## Closed-circuit burst. Combat supplies phase and footprint; this artist never
## queries opponents or random state. Contact and paralysis are separate events.
const LIFE := {"cast":22, "hit":13, "status":22}
const FLOOR := preload("res://scenes/playtest/arena_art.gd").FLOOR
const COURT := [FLOOR.position, Vector2(FLOOR.end.x, FLOOR.position.y),
	FLOOR.end, Vector2(FLOOR.position.x, FLOOR.end.y)]
const NIGHT := Color("#28204f")
const AZURE := Color("#348dff")
const ICE := Color("#61f8ff")
const GOLD := Color("#ffca17")
const LEMON := Color("#fff85e")
const CORE := Color("#ffffec")
const STEPS := 96
const SPOKE_R := [.14,.29,.46,.40,.64,.78,.735,.905,.987]
const SPOKE_TURN := [0.0,.135,-.077,.155,-.049,.086,-.103,.004,0.0]


static func _age(e: Dictionary) -> float:
	if e.phase == "windup": return clampf(e.progress, 0.0, 1.0)
	return 1.0 - clampf(float(e.left) / maxf(1.0, e.max), 0.0, 1.0)


# Clip each small ribbon rather than drawing a fake radius where the court ends.
static func _clip(c, points: PackedVector2Array, tint: Color, a: float) -> void:
	if a <= .01: return
	for v in points:
		if not FLOOR.has_point(v):
			for part in Geometry2D.intersect_polygons(points, COURT):
				if not Geometry2D.triangulate_polygon(part).is_empty():
					c.draw_colored_polygon(part, Color(tint, a))
			return
	c.draw_colored_polygon(points, Color(tint, a))


static func _band(c, p: Vector2, rim: PackedVector2Array, start: int, count: int,
		outer: float, inner: float, tint: Color, alpha: float) -> void:
	if alpha <= .01: return
	var band := PackedVector2Array()
	for i in range(start,start+count+1):
		band.append(p.lerp(rim[i%STEPS], outer))
	for i in range(start+count,start-1,-1):
		band.append(p.lerp(rim[i%STEPS], inner))
	_clip(c, band, tint, alpha)


static func draw_ground(c, e: Dictionary) -> void:
	var live: bool = e.phase == "windup"
	if not live and e.phase != "cast": return
	var t := _age(e)
	var p: Vector2 = e.ground_point
	var r := float(e.radius)
	if r <= 0 or (not live and t >= .57): return
	var power := smoothstep(.15,.94,t) if live else 1.0 - smoothstep(.04, .57, t)
	var neon := .6 + .4*power if live else power
	var rim := PackedVector2Array()
	for i in STEPS:
		rim.append(p + Vector2.from_angle(TAU*i/STEPS)*r)
	_clip(c, rim, AZURE if live else GOLD, (.064+.04*power) if live else power*.14)
	for i in 8:
		var v := 12*i
		_band(c, p, rim, v, 12, 1.0, .969, NIGHT, .67*neon)
		_band(c, p, rim, v, 12, 1.0, .984, ICE if live else LEMON, .96*neon)
		_band(c, p, rim, v, 12, .984, .90, ICE if live else LEMON, .13*neon)
		if live:
			# Interrupted capacitor plates close along the existing radius.
			var start := v + roundi(t * 7)
			_band(c, p, rim, start, 6, .978, .952, CORE, .85*neon)
			_band(c, p, rim, start, 2, .952, .920, GOLD, neon)
			_band(c, p, rim, start + 8, 1, .948, .913, ICE, .72*neon)
		else:
			_band(c, p, rim, v + i % 4, 7, .978, .935, GOLD, .87*power)
			_band(c, p, rim, v+1, 4, .932, .922, CORE, .87*power)


static func _spark(c, p: Vector2, axis: Vector2, size: float, tint: Color, a: float) -> void:
	if a < .025 or size < .4: return
	var d := axis*size
	var n := d.orthogonal()
	c.draw_colored_polygon(PackedVector2Array([p-d,p+n*.31,p+d,p-n*.31]),Color(tint,a))
	c.draw_colored_polygon(PackedVector2Array([p-n*.62,p+d*.16,p+n*.62,p-d*.16]),Color(CORE,a))


# A dark outer return and a thin incandescent core keep branches readable on
# both stages. The strokes are deliberately short-lived, not a second pulse.
static func _streak(c, path: PackedVector2Array, width: float, a: float, cold := false) -> void:
	if a <= .02 or path.size() < 2: return
	var tint := ICE if cold else GOLD
	c.draw_polyline(path,Color(AZURE if cold else LEMON,.17*a),maxf(2.0,width*2.2))
	c.draw_polyline(path,Color(NIGHT,.68*a),maxf(1.6,width*1.22))
	c.draw_polyline(path,Color(tint,a),maxf(1.2,width))
	c.draw_polyline(path,Color(CORE,a),maxf(.85,width*.43))


# Small live arcs on the caster or status recipient. Keep the silhouette open.
static func _corona(c, at: Vector2, k: float, t: float, status: bool) -> void:
	var a := 1.0-smoothstep(.52,1,t) if status else .45+.55*t
	var spin := int(t * 8)
	var r := k*(34 + 10*t if not status else 29 + 5*sin(PI*t))
	var count := 3 if status else 5
	for i in count:
		var base := TAU*i/count + .42 + t * (1.35 if status else -1.9)
		var arc := PackedVector2Array()
		for j in 6:
			var angle := base + j*(.20 if status else .151)
			var u := 1.0+.19*sin(j*3.6+spin*2.3+i)
			arc.append(at + Vector2.from_angle(angle)*Vector2(1,.82)*r*u)
		_streak(c, arc, k*(3.2 if status else 4.6), a, not status and i%2==0)
		_spark(c, arc[3], Vector2.from_angle(base), k*(4+3*sin(t*PI+i)), CORE if status else ICE, a)


# A mid-air fan collapses to real points on the ground ring. Branches stop at
# the wall instead of wrapping around or stretching into the grandstands.
static func _arc_limit(origin: Vector2, dir: Vector2, radius: float) -> float:
	var reach := radius
	for i in 2:
		if absf(dir[i]) < .0001: continue
		var wall: float = FLOOR.end[i] if dir[i] > 0 else FLOOR.position[i]
		reach = minf(reach,(wall - origin[i]) / dir[i])
	return maxf(0.0,reach)


static func _web(c, view, event: Dictionary, k: float, t: float) -> void:
	var p: Vector2 = event.ground_point
	var h := float(event.lift) + 30.0 * float(event.sprite_scale)
	var radius := float(event.radius)
	var power := 1.0 - smoothstep(.11,.57,t)
	var ice := 1.0 - smoothstep(.21,.78,t)
	var embers := 1.0 - smoothstep(.54,1.0,t)
	var step := int(t*9)
	for i in 11:
		var angle := TAU*(i+.2)/11 + .095 * sin(8.8*i)
		var d := Vector2.from_angle(angle)
		var span := _arc_limit(p, d, radius)
		if span < 60: continue
		# Only a handful of points remain once the return current has cooled.
		for j in 2:
			var seed := i*9.88 + j*4.92
			var part := (.62+.18*cos(seed)) + t*.17
			var dir := d.rotated(.18*sin(seed))
			var q := p + dir*minf(span*part, _arc_limit(p,dir,radius))
			var rise := (21.0+18.0*sin(seed))*sin(t*PI) + h*(1.0-t)*.2
			var ember: Vector2 = view.screen_point(q,rise)
			_spark(c,ember,d,k*(7.5+4*sin(t*PI+seed)),ICE if j else LEMON,embers)
		if ice <= .02: continue
		var pts := PackedVector2Array()
		var arc := 14.0 + 39.0 * (.5+.5*sin(i*4.18))
		for j in SPOKE_R.size():
			# Two hooked elbows per arm, with a stable profile throughout hit stop.
			var ratio: float = SPOKE_R[j]
			var bend: float = SPOKE_TURN[j]
			bend *= -1.0 if i%2 else 1.0
			bend += sin(j*8.7 + i*15.2 + step*2.8)*.038
			var direction := d.rotated(bend)
			var pos := p + direction*minf(span*ratio, _arc_limit(p, direction, radius))
			var z := h*(1.0-ratio) + arc*sin(PI*ratio)*(1.0-.5*t)
			pts.append(view.screen_point(pos,z))
		var branch_a := (1.0-.19*sin(i*7.4+step*.43))*.82
		var w := k*(10.6+2*sin(i*3.48)) * (1.0-.58*t)
		_streak(c,pts,w,power*branch_a)
		for j in 2:
			var sub := PackedVector2Array([pts[2+j*3]])
			var side := (1.0 if (i+j)%2 else -1.0)
			var turn := side*(.43 if j==0 else .21)
			for m in 5:
				var u := (.41 if j == 0 else .74) + (.1 if j == 0 else .058) * (m+.35)
				var dir := d.rotated(turn * ((m+1.0)/5.0) + .043*sin(step*1.6+i+m*3.46))
				var q := p + dir*minf(span*u, _arc_limit(p,dir,radius))
				var rise := (1-u)*(h + 19+35*sin(4*m+i))
				sub.append(view.screen_point(q,rise))
			_streak(c,sub,w*.50,ice*branch_a,true)
		# Part of the terminal current flashes sideways along the circumference.
		if span >= radius-.2 and i%4 != 2:
			var chain := PackedVector2Array([pts[8]])
			for j in range(1,8):
				var s := d.rotated(.062*j)
				var extent := radius * (.947 + .026 * sin(j*3.6+i*4+step))
				if _arc_limit(p,s,radius) < extent: break
				chain.append(view.screen_point(p+s*extent,4.0))
			_streak(c,chain,w*.61,ice*.87,i%3==1)


static func _contact(c, view, event: Dictionary, t: float) -> void:
	var pt: Vector2 = event.target_point
	var k: float = view.screen_scale(pt) * float(event.target_scale)
	var at: Vector2 = view.screen_point(pt, float(event.target_height)+30.0*event.target_scale)
	var a := 1 - smoothstep(.12,1,t)
	var from: Vector2 = view.screen_point(event.ground_point, event.lift + 30.0*event.sprite_scale)
	var d := at.direction_to(from)
	if d.is_zero_approx(): d = Vector2.LEFT
	var radius := minf(at.distance_to(from), 109*k)
	var stem := PackedVector2Array([at])
	for i in range(1,7):
		stem.append(at + d*radius*(i/6.0) + d.orthogonal()*sin(i*2.43+int(t*4))*radius*.12)
	if radius > .5: _streak(c,stem,7.0*k,a)
	for i in 7:
		var ray := d.rotated(i*TAU/7+.21*sin(i*7))
		var edge := (23.0 + 24.0*sin(t*PI*.5) + sin(i*3.61)*8)*k
		var tip := at + ray*edge
		var path := PackedVector2Array([at+ray*edge*(.1+.56*t),at+ray.rotated(.19)*edge*.55,
			at+ray.rotated(-.15)*edge*.41,tip])
		_streak(c,path,k*4.3,a,i%3==0)
		_spark(c,tip,ray,k*(7.0-4*t),CORE,a)


static func draw_event(c, view, event: Dictionary) -> void:
	var t := _age(event)
	if event.phase != "windup" and t >= 1.0: return
	var point: Vector2 = event.ground_point
	var h := float(event.lift)
	var size := float(event.sprite_scale)
	if event.phase == "hit":
		_contact(c,view,event,t)
		return
	if event.phase == "cast":
		_web(c,view,event,view.screen_scale(point),t)
		return
	if event.phase not in ["windup","status"]: return
	var f = event.get("fighter")
	if f != null:
		if not f is Dictionary and not is_instance_valid(f): return
		if not f.visible or f.hp <= 0 or (event.phase == "status" and f.major != "麻痹"): return
		point = f.position
		h = f.height
		size = f.sprite_scale
	var center: Vector2 = view.screen_point(point,h + 30.0*size)
	_corona(c, center, view.screen_scale(point)*size, t, event.phase == "status")
