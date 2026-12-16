extends RefCounted
## Presentation only: queue instances from combat, and project their world anchors
## each draw so camera motion never separates an effect from its source.
const Rush = preload("res://scenes/playtest/directional_rush_art.gd")
const PoisonJab = preload("res://scenes/playtest/poison_jab_art.gd")
const AquaTail = preload("res://scenes/playtest/aqua_tail_art.gd")
const BulldozeArea = preload("res://scenes/playtest/bulldoze_area.gd")
const Bulldoze = preload("res://scenes/playtest/bulldoze_art.gd")
const Fighter = preload("res://scenes/playtest/fighter.gd")

const LIFE := {
	"ice_fang": {"cast": 8, "hit": 20, "status": 18},
	"zen_headbutt": {"cast": 8, "hit": 17, "status": 13},
	"head_smash": {"cast": 9, "hit": 22, "recoil": 15},
	"play_rough": {"cast": 9, "hit": 18, "status": 20},
	"body_slam": {"cast": 9, "hit": 18, "status": 20},
	"sucker_punch": {"cast": 8, "hit": 13, "fail": 10},
	"cross_poison": {"cast": 13, "hit": 17, "status": 23},
	"waterfall": {"cast": 15, "hit": 23, "status": 12},
	"headbutt": {"cast": 8, "hit": 12, "status": 10},
	"flail": {"cast": 13, "hit": 17},
	"poison_jab": {"cast": 8, "hit": 14, "status": 22},
	"aqua_tail": {"cast": 16, "hit": 18},
	"bulldoze": {"cast": 26, "hit": 12, "status": 24},
}
const KIND := "close_technique"


static func windup(fighter: Fighter, move: Dictionary, frame: int) -> Dictionary:
	var style: String = move.get("close_vfx", "")
	if style not in ["poison_jab", "bulldoze"] and not Rush.ARTISTS.has(style):
		return {}
	var age := maxf(0.0, float(frame - fighter.action_started))
	return {
		"power": fighter.pending_cast.get("power", 20.0),
		"style": style, "phase": "windup", "fighter": fighter, "ground_point": fighter.position,
		"direction": fighter.facing, "lift": fighter.height, "sprite_scale": fighter.sprite_scale,
		"reach": BulldozeArea.reach(move, fighter.position), "progress": age / maxf(1.0, age + fighter.windup_left),
	}


static func event(style: String, phase: String, fighter: Fighter, direction: Vector2,
		reach := 0.0) -> Dictionary:
	var lifetime: int = LIFE[style][phase]
	var effect := {
		"kind": KIND, "style": style, "phase": phase, "ground_point": fighter.position,
		"direction": direction, "lift": fighter.height, "sprite_scale": fighter.sprite_scale,
		"reach": reach, "left": lifetime, "max": lifetime,
	}
	# Contact normally stays at the strike point. The closing jaws, in contrast,
	# grip the actual recipient even if knockback begins on the very first tick.
	var grip := style == "ice_fang" and phase == "hit"
	var follow_cast := phase == "cast" and (style == "aqua_tail" or Rush.ARTISTS.has(style))
	if grip or follow_cast or phase in ["status", "fail", "recoil"]:
		effect["fighter"] = fighter
	return effect


static func project(view, event_data: Dictionary) -> Dictionary:
	var style: String = event_data.style
	var phase: String = event_data.phase
	var point: Vector2 = event_data.ground_point
	var lift: float = event_data.lift
	var body_scale: float = event_data.sprite_scale
	var progress: float = event_data.progress if phase == "windup" else (
		1.0 - float(event_data.left) / float(event_data.max))
	var holder: Fighter = event_data.get("fighter")
	# A final recoil can itself cause a KO: keep its fracture while the user is onstage.
	var attached := phase in ["status", "recoil"] or (style == "ice_fang" and phase == "hit")
	if attached and (not is_instance_valid(holder) or not holder.visible):
		return {}
	if phase == "status" and holder.hp <= 0:
		return {}
	if is_instance_valid(holder):
		if style == "aqua_tail" and phase == "cast":
			# The crest follows the tail at first; the remaining foam falls at the release spot.
			var attachment := 1.0 - smoothstep(0.16, 0.72, progress)
			point = point.lerp(holder.position, attachment)
			lift = lerpf(lift, holder.height, attachment)
		else:
			point = holder.position
			lift = holder.height
	var direction: Vector2 = event_data.direction
	if direction.is_zero_approx():
		direction = Vector2.RIGHT
	direction = direction.normalized()
	var floor_point: Vector2 = view.screen_point(point)
	var scale: float = view.screen_scale(point)
	var body_lift := lift + 24.0 * body_scale
	var forward := (Vector2(view.screen_point(point + direction * 32.0, body_lift))
		- Vector2(view.screen_point(point, body_lift))).normalized()
	var origin: Vector2 = view.screen_point(point, body_lift)
	var target: Vector2 = origin
	var radius: float = 0.0
	var rim := PackedVector2Array()
	var court := PackedVector2Array()
	match style:
		"poison_jab":
			if phase in ["cast", "windup"]:
				origin = view.screen_point(point + direction * (15.0 * body_scale), body_lift)
				target = view.screen_point(point + direction * float(event_data.reach), body_lift)
		"aqua_tail":
			if phase == "cast":
				var tail_lift := lift + 16.0 * body_scale
				origin = view.screen_point(point - direction * (20.0 * body_scale), tail_lift)
				target = view.screen_point(point + direction * float(event_data.reach) * 0.91, tail_lift)
		"bulldoze":
			target = view.screen_point(point, lift)
			origin = view.screen_point(point + direction * (10.0 * body_scale))
			radius = float(event_data.reach) * scale
			if phase in ["cast", "windup"]:
				var footprint := BulldozeArea.project(view, point, float(event_data.reach))
				rim = footprint.rim
				court = footprint.court
	return {
		"style": style, "phase": phase, "ground": floor_point, "origin": origin,
		"marker": event_data.get("marker", ""),
		"power": event_data.get("power", 20.0), "critical": event_data.get("critical", false),
		"target": target, "forward": forward, "progress": progress, "scale": scale, "radius": radius,
		"radius_y": radius * 0.7, "rim": rim, "court": court,
	}


static func artist(style: String) -> Script:
	match style:
		"poison_jab": return PoisonJab
		"aqua_tail": return AquaTail
		"bulldoze": return Bulldoze
	return Rush.ARTISTS.get(style)


static func draw_event(canvas: CanvasItem, view, event_data: Dictionary) -> void:
	var fx := project(view, event_data)
	if fx.is_empty(): return
	if Rush.ARTISTS.has(fx.style):
		Rush.paint(canvas, artist(fx.style).geometry(fx))
	else:
		artist(fx.style).draw(canvas, fx)
