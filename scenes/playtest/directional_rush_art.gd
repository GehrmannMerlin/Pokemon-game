extends RefCounted
## Elemental lock-on rushes: screen-space projection and paint only.

const Arena = preload("res://scenes/playtest/arena_perspective.gd")
const Fighter = preload("res://scenes/playtest/fighter.gd")
const Dragon = preload("res://scenes/playtest/dragon_rush_art.gd")
const CELL := 128.0
const CONTACT_LIFE := 18
const LAUNCH_LIFE := 9
# Custom rushes share one artist for caster, true swept path and close finish.
const ShadowToxin = preload("res://scenes/playtest/shadow_toxin_rush_art.gd")
const WaterfallHeadbutt = preload("res://scenes/playtest/waterfall_headbutt_rush_art.gd")
const Flail = preload("res://scenes/playtest/flail_rush_art.gd")
const RoughSlam = preload("res://scenes/playtest/rough_slam_art.gd")
const FangHammer = preload("res://scenes/playtest/fang_hammer_rush_art.gd")
const ARTISTS := {"sucker_punch": ShadowToxin, "cross_poison": ShadowToxin,
	"waterfall": WaterfallHeadbutt, "headbutt": WaterfallHeadbutt, "flail": Flail,
	"play_rough": RoughSlam, "body_slam": RoughSlam,
	"ice_fang": FangHammer, "zen_headbutt": FangHammer, "head_smash": FangHammer}
const CLOSE_FINISH := ["poison_jab", "aqua_tail", "sucker_punch", "cross_poison", "waterfall", "headbutt", "flail", "play_rough", "body_slam",
	"ice_fang", "zen_headbutt", "head_smash"]
const TINT := {"aqua_jet":Color("#5feeff"), "drill_run":Color("#ffbc71"),
	"flame_wheel":Color("#ff8a41"), "dragon_rush":Color("#bf80ff"),
	"poison_jab":Color("#ef5bcc"), "aqua_tail":Color("#54eedf"),
	"sucker_punch":ShadowToxin.SCARLET, "cross_poison":ShadowToxin.PINK,
	"waterfall":WaterfallHeadbutt.SKY, "headbutt":WaterfallHeadbutt.HONEY, "flail":Flail.AMBER,
	"play_rough":RoughSlam.ROSE, "body_slam":RoughSlam.OCHRE,
	"ice_fang":FangHammer.AZURE, "zen_headbutt":FangHammer.VIOLET, "head_smash":FangHammer.OCHRE}
const INK := {"aqua_jet":Color("#287fa5"), "drill_run":Color("#88533e"),
	"flame_wheel":Color("#ac3b48"), "dragon_rush":Color("#54238a"),
	"poison_jab":Color("#541273"), "aqua_tail":Color("#1364ac"),
	"sucker_punch":ShadowToxin.BLACK, "cross_poison":ShadowToxin.PLUM,
	"waterfall":WaterfallHeadbutt.DEPTH, "headbutt":WaterfallHeadbutt.OCHRE, "flail":Flail.INK,
	"play_rough":RoughSlam.PLUM, "body_slam":RoughSlam.UMBER,
	"ice_fang":FangHammer.ABYSS, "zen_headbutt":FangHammer.INDIGO, "head_smash":FangHammer.BASALT}
const LIGHT := {"aqua_jet":Color("#e4ffff"), "drill_run":Color("#ffedb8"),
	"flame_wheel":Color("#fff0a9"), "dragon_rush":Color("#edddff"),
	"poison_jab":Color("#ffc4ff"), "aqua_tail":Color("#f5ffff"),
	"sucker_punch":ShadowToxin.ICE, "cross_poison":ShadowToxin.PETAL,
	"waterfall":WaterfallHeadbutt.FOAM, "headbutt":WaterfallHeadbutt.IVORY, "flail":Flail.FLASH,
	"play_rough":RoughSlam.CREAM, "body_slam":RoughSlam.IVORY,
	"ice_fang":FangHammer.FROST, "zen_headbutt":FangHammer.PEARL, "head_smash":FangHammer.FLARE}
const WAKE_LIFE := {"aqua_jet":16, "drill_run":13, "flame_wheel":14, "dragon_rush":18,
	"poison_jab":9, "aqua_tail":15, "sucker_punch":9, "cross_poison":14,
	"waterfall":16, "headbutt":9, "flail":11, "play_rough":11, "body_slam":13,
	"ice_fang":13, "zen_headbutt":16, "head_smash":14}
const ART_ROOT := "res://assets/pokemon/vfx/dash4_%s_impact.png"
static var _textures: Dictionary = {}


static func shape(pts: Array, col: Color) -> Dictionary:
	# Screen-space projection and shrinkage can make a strip reverse winding.
	var hull := Geometry2D.convex_hull(PackedVector2Array(pts))
	if hull.size() > 1 and hull[0].is_equal_approx(hull[-1]):
		hull.remove_at(hull.size()-1)
	return {"kind":"poly","points":hull,"color":col}


static func line(p: Vector2, q: Vector2, col: Color, w := 1.0) -> Dictionary:
	return {"kind":"line","a":p,"b":q,"color":col,"width":w}


static func fleck(p: Vector2, d: Vector2, size: float, color: Color) -> Dictionary:
	var n := d.orthogonal()
	return shape([p-d*size,p+n*size*0.44,p+d*size*0.65,p-n*size*0.41],color)


static func oval(p: Vector2, rx: float, ry: float, a: float) -> Vector2:
	return p+Vector2(cos(a)*rx,sin(a)*ry)


static func wake(key: String, p: Vector2, q: Vector2, k: float, t: float, phase: float,
		span := 11.0, power := 20.0) -> Array:
	if key == "flail":
		return Flail.wake(key,p,q,k,t,phase,span,power)
	if ARTISTS.has(key):
		return ARTISTS[key].wake(key,p,q,k,t,phase,span)
	var out: Array = []
	var axis := p.direction_to(q)
	if axis.is_zero_approx():
		return out
	var n := axis.orthogonal()
	var keep := pow(clampf(1.0-t,0,1), 1.45)
	var tint: Color = TINT[key]
	var ink: Color = INK[key]
	var pale: Color = LIGHT[key]
	match key:
		"poison_jab":
			# A short, tapered ink seam. Leave the actual stab for the strike frame.
			var l := p - axis*k*2.0
			var r := q + axis*k
			var edge := n*k*(2.5+5.0*keep)
			out.append(shape([l-edge*.65,l+edge*.65,r+edge,r-edge],Color(ink,keep*.94)))
			out.append(line(l,r,Color(tint,keep),maxf(1.0,k*7*keep)))
			out.append(line(l,r,Color(pale,keep*.94),maxf(1.0,k*2.4*keep)))
			for side: float in [-1.0,1.0]:
				var spike := p+n*side*k*(12+11*t)
				var tip := spike-axis*k*(8+19*keep)
				var root := q+n*side*k*8
				out.append(shape([tip,spike+n*side*k*3.0,root],Color(ink,keep*.82)))
				out.append(line(spike,root,Color(tint,keep*.90),maxf(1.0,k*2.5*keep)))
				if int(phase/30.0)%2 == int(side > 0.0):
					out.append(fleck(spike+n*side*k*(4+10*t),axis,k*4,Color(pale,keep)))
		"aqua_tail":
			# Asymmetric, undulating ribbon. Its wave phase depends on cumulative
			# travel, not the current aim, so a turn cannot reset the ripples.
			var a := phase*.029
			var b := (phase+span)*.029
			var l := p+n*k*sin(a)*12.0-axis*k
			var r := q+n*k*sin(b)*12.0+axis*k
			var width := k*(3.0+10.0*keep)
			out.append(line(l,r,Color(ink,keep*.88),width*2.12))
			out.append(line(l+n*width*.20,r+n*width*.20,Color(Color("#05c6cf"),keep*.93),width*1.55))
			out.append(line(l+n*width*.47,r+n*width*.47,Color(tint,keep),width*.89))
			out.append(line(l+n*width*.82,r+n*width*.82,Color(pale,keep*.96),maxf(1.0,k*3.25*keep)))
			var side := 1.0 if cos(a) > 0.0 else -1.0
			var foam := l+n*side*k*(13+25*t)-axis*k*9*t
			out.append(fleck(foam,axis-n*side*.44,k*(3+3*keep),Color(pale,keep*.91)))
			out.append(fleck(foam+n*side*k*7-axis*k*5,axis,k*2.8,Color(tint,keep)))
		"aqua_jet":
			# Older tail sections open outward but never follow the target.
			for side: float in [-1.0,1.0]:
				var spread := n*side*k*(10.0+26.0*t)
				var l := p+spread
				var r := q+spread*0.80
				out.append(shape([l-axis*k*5.0,l+n*side*k*10.0,r+n*side*k*7.0,r-n*side*k*4.0],Color(ink,keep*0.82)))
				out.append(shape([l+n*side*k*6.0,r+n*side*k*4.0,r-n*side*k*2.0,l+n*side*k*2.0],Color(tint,keep*0.80)))
				out.append(line(l+n*side*k*5.0,r+n*side*k*3.0,Color(pale,keep*0.90),maxf(1.0,k*3*keep)))
				if int(phase / 6.0)%2==0:
					var tip := l+n*side*k*(8+16*t)-axis*k*13*t
					out.append(fleck(tip,axis+n*side*.3,k*4.5,Color(pale,keep*.88)))
		"drill_run":
			# Two projected helical edges; the dark center is a narrow visual-only rut.
			out.append(line(p,q,Color(ink,keep*0.74),maxf(1.0,k*(8-4*t))))
			out.append(line(p+Vector2.DOWN*k*2,q+Vector2.DOWN*k*2,Color(tint,keep*.50),maxf(1.0,k*2)))
			for side: float in [-1.0,1.0]:
				var spin := sin(phase*0.137)*side
				var next_spin := sin((phase+span)*0.137)*side
				var l := p+n*(spin*(12+10*t)*k)
				var r := q+n*(next_spin*(12+10*t)*k)
				out.append(line(l,r,Color(tint if spin>0 else ink,keep*.90),maxf(1.0,k*(4.4 if spin>0 else 2.7))))
				if spin>0.16:
					out.append(line(l,r,Color(pale,keep*.80),maxf(1.0,k*1.9)))
				var grain := l+n*side*(8+25*t)*k+Vector2.DOWN*k*6*t*t
				out.append(fleck(grain,axis+n*side*.35,k*3.5,Color(tint,keep*.67)))
		"flame_wheel":
			# Broken comma-shaped embers stay on the contact track, not a wall of fire.
			out.append(line(p,q,Color(ink,keep*0.65),maxf(1.0,k*7.0)))
			for i in 2:
				var s := -1.0 if i == 0 else 1.0
				var u := p.lerp(q,0.27+0.31*i) + n*s*k*(5+19*t)-axis*k*8*t
				out.append(shape([u-axis*k*9.0,u+n*s*k*7.0,u+axis*k*5.0,u+n*s*k*2.0,u-axis*k*5.0],Color(tint,keep*(0.94-i*0.19))))
				out.append(fleck(u+n*s*k*3.0,axis,k*3.0,Color(pale,keep*.85)))
		"dragon_rush":
			# Wake events paint after the caster. Leave the front clear for its wings.
			var alpha := smoothstep(0.0,.21,t)*keep
			if alpha < .01:
				return out
			for side: float in [-1.0,1.0]:
				var wing := n*side*k
				var edge := (1.0-t)*39.0
				var l := p+wing*(edge+sin(phase*.026)*4.0)-axis*k*4.0
				var r := q+wing*(edge+sin((phase+span)*.026)*4.0+2.0)
				out.append(line(l,r,Color(Dragon.PLUM,alpha*.73),maxf(1.0,18.0*k*keep)))
				out.append(line(l,r,Color(tint,alpha),maxf(1.0,8.0*k*keep)))
				out.append(line(l,r,Color(pale,alpha),maxf(1.0,2.6*k*keep)))
				if int(phase/6.0)%2==0:
					out.append(fleck(l+wing*(6.0+16.0*t),axis-n*side*.32,k*7.5,Color(tint,alpha)))

	return out


static func launch(key: String, p: Vector2, d: Vector2, k: float, t: float) -> Array:
	var out: Array = []
	var n := d.orthogonal()
	for i in (7 if key == "aqua_jet" else 5):
		var side := (i-2.5)*.35
		var pos := p-d*k*(13+36*t)+n*side*k*(10+29*t)+Vector2.UP*k*sin(t*PI)*(5+i)
		out.append(fleck(pos,(-d+n*side).normalized(),k*(3+i*.7)*(1.0-t),
			Color(LIGHT[key] if i%2==0 else TINT[key], (1.0-t)*.83)))
	return out


static func pose(key: String, p: Vector2, d: Vector2, k: float, w: float, run: float,
		close := 0.0, power := 20.0, ground := Vector2.INF) -> Array:
	if ARTISTS.has(key) and run >= 0.0:
		return ARTISTS[key].geometry({"style":key, "phase":"rush", "origin":p, "target":p,
			"ground":ground if ground.is_finite() else p + Vector2.DOWN * (24.0*k),
			"forward":d, "scale":k, "progress":fposmod(run / 120.0, 1.0),
			"run":run, "close":close, "power":power})
	var out: Array = []
	var n := d.orthogonal()
	var tint: Color = TINT[key]
	var pale: Color = LIGHT[key]
	if key == "dragon_rush":
		var lift := Fighter.DRAGON_RUSH_PEAK * (w if run < 0.0 else 1.0)
		return Dragon.pose(p,d,k,roundi(w*20.0+maxf(run,0.0)/31.0),lift,0.0,
			smoothstep(.42,.8,lift/Fighter.DRAGON_RUSH_PEAK),run < 0.0)
	if run < 0.0:
		for i in 4:
			var signum := -1.0 if i%2==0 else 1.0
			var at := p-d*k*(6+(1-w)*(16+i*4))+n*signum*k*(7+(1-w)*(9+i*3))
			out.append(fleck(at,d,k*(2.5+w*3.0),Color(tint,w*.82)))
		return out
	match key:
		"poison_jab":
			for side: float in [-1.0,1.0]:
				var point := p+n*side*k*12.0+Vector2.UP*k*11.0
				var tail := point-d*k*(23.0+sin(run*.052)*4.0)+n*side*k*5.0
				out.append(shape([tail,point+n*side*k*3,point+d*k*6,point-n*side*k*3],Color(INK[key],.88)))
				out.append(line(tail,point,Color(pale,.94),maxf(1.0,k*2.5)))
		"aqua_tail":
			# The crest stays behind the hip until the real tail swing takes over.
			var base := p-d*k*10.0+Vector2.UP*k*5.0
			for i in 6:
				var u := float(i)/6.0
				var v := float(i+1)/6.0
				var l := base-d*k*37*u+n*k*(sin(run*.029-u*1.2)*13.0+u*u*12)
				var r := base-d*k*37*v+n*k*(sin(run*.029-v*1.2)*13.0+v*v*12)
				out.append(line(l,r,Color(INK[key],.90),k*(12.0-5.0*u)))
				out.append(line(l,r,Color(tint,.96),k*(8.0-4.0*u)))
				out.append(line(l+n*k*3,r+n*k*3,Color(pale,.97),maxf(1.0,k*2.25)))
		"flame_wheel":
			# Open segmented ring in the vertical plane of travel, not a solid ball.
			var pivot := p+Vector2.UP*k*18.0
			var side := -1.0 if d.x < 0.0 else 1.0
			var ux := Vector2(side*maxf(0.39,absf(d.x)), d.y*.69)
			for arc in 4:
				var base := run*.064+arc*TAU/4.0
				for j in 6:
					var a := base+j*.142
					var next := a+.148
					var l := pivot+ux*cos(a)*k*25+Vector2.UP*sin(a)*k*31
					var r := pivot+ux*cos(next)*k*25+Vector2.UP*sin(next)*k*31
					out.append(line(l,r,Color(INK[key],.90),maxf(1.0,k*10)))
					out.append(line(l,r,Color(tint,.96),maxf(1.0,k*6)))
					if j <= 3:
						out.append(line(l,r,Color(pale,.86),maxf(1.0,k*2.6)))
		"aqua_jet":
			for side: float in [-1.0,1.0]:
				var l := p+n*side*k*9
				var q := p-d*k*28+n*side*k*23
				out.append(shape([l+d*k*10,l+n*side*k*9,q+n*side*k*3,q-d*k*9],Color(tint,.79)))
				out.append(line(l,q,Color(pale,.94),maxf(1.0,k*3.4)))
		"drill_run":
			for i in 12:
				var ph := run*.135+i*.57
				var l := p+d*(i-7)*k*4+n*sin(ph)*k*14+Vector2.UP*(8+cos(ph)*7)*k
				out.append(fleck(l,d+n*cos(ph)*.56,k*(6+cos(ph)*2.5),Color(pale if cos(ph)>.28 else tint,.82)))

	return out


static func impact(key: String, p: Vector2, d: Vector2, k: float, age: int, critical: bool) -> Array:
	var out: Array = []
	if key in CLOSE_FINISH:
		return out
	var t := float(age)/CONTACT_LIFE
	var keep := maxf(0.0,1.0-t)
	var mirror := d.x < 0.0
	var angle := atan2(d.y, absf(d.x))*.35*(-1.0 if mirror else 1.0)
	var scale := k*(1.60 if key=="dragon_rush" else 2.0)
	out.append({"kind":"sprite","p":p,"frame":mini(age/2,7),"path":ART_ROOT%key,"scale":scale,
		"angle":angle,"mirror":mirror,"alpha":1.0 if age<12 else keep*3.0})
	if key in ["drill_run","dragon_rush"] and age<10:
		var hub := p+Vector2.DOWN*k*18
		for j in 13:
			if j in [3,8,9]: continue
			var a := float(j)*TAU/13.0
			var radius := (16.0+t*t*240.0)*k
			out.append(line(oval(hub,radius,radius*.37,a),oval(hub,radius,radius*.37,a+.30),
				Color(TINT[key],keep*.79),maxf(1.0,k*3*keep)))
	if key=="drill_run" and critical and age<5:
		out.append(line(p-d*k*18,p+d*k*27,Color(LIGHT[key],keep),maxf(1.0,k*3.5)))
	return out


static func project_axis(v: Arena, at: Vector2, h: float, d: Vector2) -> Vector2:
	var axis := v.screen_point(at,h).direction_to(v.screen_point(at+d*30.0,h))
	return axis if not axis.is_zero_approx() else Vector2.RIGHT


static func event_geometry(v: Arena, b: Dictionary) -> Array:
	var k := v.screen_scale(b.position)
	var t := 1.0-float(b.left)/float(b.max)
	var style: String = b.style
	var p := v.screen_point(b.position,b.height)
	var d := project_axis(v,b.position,b.height,b.direction)
	match b.kind:
		"directional_rush_launch": return launch(style,p,d,k,t)
		"directional_rush_wake":
			var q := v.screen_point(b.position+b.direction*float(b.span),float(b.end_height))
			if style == "dragon_rush" or style in CLOSE_FINISH:
				var lift := 14.0 if style == "aqua_tail" else 24.0
				if style in ["body_slam", "head_smash"]: lift = 4.0
				if style == "ice_fang": lift = 10.0
				if style == "zen_headbutt": lift = 32.0
				p = v.screen_point(b.position,b.height + lift)
				q = v.screen_point(b.position+b.direction*float(b.span),float(b.end_height)+lift)
			# Sample faster dashes densely enough to keep both helix strands connected.
			var count := maxi(1, ceili(float(b.span) / 12.0)) if style == "drill_run" else 1
			var segment := float(b.span) / count
			var ops: Array = []
			for i in count:
				var start := p.lerp(q, float(i) / count)
				var end := p.lerp(q, float(i + 1) / count)
				ops.append_array(wake(style,start,end,k,t,float(b.phase)+i*segment,segment,b.get("power",20.0)))
			return ops
		"directional_rush_hit": return impact(style,p,d,k,int(b.max)-int(b.left),bool(b.critical))
	return []


# Broken, inward-closing brackets sit under the selected opponent, not on the old aim point.
static func lock_cue(key: String, center: Vector2, k: float, age: int, close: float) -> Array:
	var ops: Array = []
	var pull := smoothstep(0.0, 7.0, float(age + 1))
	var radius := k * (lerpf(63.0, 42.0, pull) - 11.0 * close)
	var alpha := lerpf(0.53, 0.94, pull)
	for sector in 4:
		var angle := sector * PI / 2.0 + 0.32 * (1.0 - pull)
		for j in 6:
			var a := angle - 0.49 + j * 0.16
			var left := oval(center, radius, radius * 0.39, a)
			var right := oval(center, radius, radius * 0.39, a + 0.17)
			ops.append(line(left, right, Color(INK[key], alpha * 0.84), maxf(1.5, 5.0 * k)))
			ops.append(line(left, right, Color(TINT[key], alpha), maxf(1.0, 2.5 * k)))
		var tip := oval(center, radius * 0.85, radius * 0.33, angle)
		var base := oval(center, radius * 1.16, radius * 0.45, angle)
		var side := Vector2.from_angle(angle).orthogonal() * (5.0 + 3.0 * close) * k
		ops.append(shape([tip, base + side, base - side], Color(LIGHT[key], alpha)))
	return ops


static func pose_geometry(v: Arena, f: Fighter, frame: int, target: Fighter = null) -> Array:
	if f.action_slot < 0 or not f.visible:
		return []
	var move := f.move_at(f.action_slot)
	var key: String = move.get("directional_rush_fx","")
	if key.is_empty(): return []
	var k := v.screen_scale(f.position)
	var age := frame-f.action_started
	var w := clampf(float(age+1)/float(maxi(1,age+f.windup_left)),0,1)
	var run := float(f.pending_cast.get("rush_distance", -1.0))
	var lift := f.height + (24.0 * f.sprite_scale if ARTISTS.has(key) else 9.0)
	var p := v.screen_point(f.position, lift)
	var axis := project_axis(v, f.position, lift, f.facing)
	var close := 0.0
	if key == "dragon_rush":
		close = f.dragon_rush_dive
		lift = f.height + f.dragon_rush_lift + 24.0
		p = v.screen_point(f.position, lift)
		axis = project_axis(v, f.position, lift, f.facing)
		# Bank toward the ground when vertical descent replaces ground travel.
		axis = axis.rotated(axis.angle_to(Vector2.DOWN)*smoothstep(.0,.83,close)*.76)
	elif f.lock_dash_pose == Fighter.LockDashPose.CLOSE:
		close = 1.0 - clampf(float(f.lock_dash_strike_frame - frame) / 12.0, 0.0, 1.0)
		# Keep the rotating wheel and drill alive even when both fighters stand still.
		run += close * 112.0
		# These cels share the fighter's exact lateral and vertical displacement.
		if key not in ["play_rough", "body_slam"]:
			p += axis * k * close * 9.0
			k *= 1.0 + 0.22 * sin(close * PI)
	var ops: Array = []
	if target == null:
		target = f.pending_cast.get("rush_target")
	if target != null and target.visible and target.hp > 0 and target == f.pending_cast.get("rush_target"):
		ops.append_array(lock_cue(key, v.screen_point(target.position), v.screen_scale(target.position), age, close))
	if key == "dragon_rush":
		ops.append_array(Dragon.pose(p,axis,k,age,f.dragon_rush_lift,close,
			f.dragon_rush_morph,f.lock_dash_pose == Fighter.LockDashPose.WINDUP))
	elif run >= 0.0 or not ARTISTS.has(key):
		# Custom windups are already drawn once by CloseTechnique.
		ops.append_array(pose(key, p, axis, k, w, run, close, f.pending_cast.get("power",20.0),
			v.screen_point(f.position)))
	return ops


static func paint(c: CanvasItem, ops: Array) -> void:
	for op in ops:
		match op.kind:
			"line": c.draw_line(op.a,op.b,op.color,op.width,false)
			"poly":
				if op.points.size() >= 3:
					c.draw_colored_polygon(op.points,op.color)
			"sprite":
				if not _textures.has(op.path):
					_textures[op.path] = load(op.path as String) as Texture2D
				var texture: Texture2D = _textures[op.path]
				if texture==null: continue
				var size: float = CELL*op.scale
				c.draw_set_transform(op.p,float(op.angle),Vector2(-1.0 if op.mirror else 1.0,1.0))
				c.draw_texture_rect_region(texture,Rect2(-Vector2.ONE*size*.5,Vector2.ONE*size),
					Rect2(op.frame*CELL,0,CELL,CELL),Color(1,1,1,op.alpha))
				c.draw_set_transform(Vector2.ZERO)


static func frame_pose(c: CanvasItem, v: Arena, f: Fighter, frame: int) -> void:
	paint(c,pose_geometry(v,f,frame))


static func draw_event(c: CanvasItem, v: Arena, b: Dictionary) -> void:
	paint(c,event_geometry(v,b))
