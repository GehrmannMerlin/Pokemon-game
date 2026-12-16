extends RefCounted

const Arena = preload("res://scenes/playtest/arena_perspective.gd")
const Wave = preload("res://scenes/playtest/surf_wave.gd")
const Layout = preload("res://scenes/playtest/arena_art.gd")
const FOAM_ATLAS = preload("res://assets/pokemon/vfx/surf-foam.png")
const FOAM_CELL := Vector2(112, 112)
const SAMPLES := 26
const BLUE := Color("#139aaf")
const CYAN := Color("#64e3e8")
const FOAM := Color("#ecffff")
# Both moves use the same crest cross-section, sweep, shore clipping and
# recession. Silt builds from the bed; only the aerated lip is pale.
const BED := Color("#613b28")
const OCHRE := Color("#bb8844")
const OLIVE := Color("#978654")
const CREAM := Color("#ffe6ad")
const SILT := [
	Color("#8c653d", 0.27), Color("#543224", 0.72), Color("#71442d", 0.94),
	Color("#746444", 0.97), Color("#aca071", 0.98), Color("#efd49a", 0.99),
	Color("#b89a63", 0.97), Color("#5a3628", 0.95), Color("#805637", 0.88), Color("#bc9858", 0.52),
]
const PROFILE := [
	Vector2(-191, 2), Vector2(-136, 13), Vector2(-105, 42), Vector2(-70, 89),
	Vector2(-46, 151), Vector2(-25, 192), Vector2(-4, 152), Vector2(-37, 107),
	Vector2(-27, 42), Vector2(0, 2),
]
const COLORS := [
	Color("#098998", 0.18), Color("#076d83", 0.60), Color("#076c8d", 0.88),
	Color("#0a98a8", 0.95), Color("#22b3ba", 0.98), Color("#75dee0", 0.99),
	Color("#49c1d0", 0.97), Color("#0b647e", 0.90), Color("#0b8792", 0.80), Color("#47b6ba", 0.40),
]


static func draw_gather(canvas: CanvasItem, origin: Vector2, direction: Vector2, half_width: float,
		progress: float, muddy := false) -> void:
	var tint := CREAM.lerp(OCHRE, 0.35) if muddy else CYAN.lerp(BLUE, 0.35)
	var side := direction.orthogonal()
	var fill := smoothstep(0.02, 0.90, progress)
	for slice in range(6):
		var phase := fposmod(progress * 1.3 + float(slice) * 0.165, 1.0)
		var alpha := sin(phase * PI) * fill
		var distance := lerpf(218.0, 24.0, phase)
		var center := origin + direction * distance
		var section := Wave.cross_section(center, side, half_width * lerpf(0.85, 0.26, phase))
		if section.x >= section.y:
			continue
		for index in range(12):
			var t := float(index) / 12.0
			var position := center + side * lerpf(section.x, section.y, t)
			position += direction * (sin(t * PI) * (14.0 + 27.0 * phase) + 12.0 * _seed(slice * 27 + index))
			if not Layout.FLOOR.has_point(position):
				continue
			var length := lerpf(23.0, 61.0, _seed(index * 27 + slice))
			_foam_patch(canvas, position, Vector2(length, length * 0.66), direction.angle(),
				slice + index, Color(tint, alpha * 0.58))
			if muddy and index % 3 == 0:
				canvas.draw_line(position, position - direction * length * .36, Color(BED, alpha * .86), 6.0, true)
				canvas.draw_circle(position, length * .17, Color(OCHRE, alpha * .94), true, -1.0, true)


static func draw_waterline(canvas: CanvasItem, wave: Wave, frame: int) -> void:
	var muddy: bool = wave.move.get("five_style", "") == "muddy_water"
	var front := wave.front_at(frame)
	var retreat := smoothstep(0.0, Wave.RECEDE_FRAMES, float(wave.recede_age(frame)))
	var width := wave.half_width * lerpf(1.0, 0.75, retreat)
	for index in range(9):
		var depth := float(index) / 8.0
		var distance := front - depth * 295.0 - retreat * 122.0
		if distance <= 0.0:
			continue
		var center := wave.origin + wave.heading * distance
		var section := Wave.cross_section(center, wave.side, width * (1.0 - depth * 0.16))
		if section.x >= section.y:
			continue
		var start := center + wave.side * section.x
		var finish := center + wave.side * section.y
		var fade := (1.0 - retreat) * (1.0 - depth)
		var tint := OCHRE.lerp(BED, depth) if muddy else BLUE.lerp(CYAN, depth)
		for streak in range(8):
			var ratio := clampf(float(streak) / 8.0 + _seed(index * 51 + streak) * 0.11, 0.0, 1.0)
			var point := start.lerp(finish, ratio)
			var length := lerpf(34.0, 82.0, _seed(streak * 17 + index))
			_foam_patch(canvas, point, Vector2(length, length * 0.40), wave.side.angle() + 0.23,
				streak + index, Color(tint, fade * 0.45))


static func draw_wave(canvas: CanvasItem, view: Arena, wave: Wave, frame: int) -> void:
	var muddy: bool = wave.move.get("five_style", "") == "muddy_water"
	var distance := wave.front_at(frame)
	var settle := smoothstep(0.0, 20.0, float(wave.recede_age(frame)))
	var height_scale := Wave.emergence(distance) * (1.0 - settle)
	if height_scale > 0.01:
		_draw_crest(canvas, view, wave, frame, height_scale, settle, muddy)
	if wave.hit_frame >= 0 and frame - wave.hit_frame < Wave.IMPACT_FRAMES:
		_draw_splash(canvas, view, wave, float(frame - wave.hit_frame), muddy)


static func draw_clash(canvas: CanvasItem, center: Vector2, outward: Vector2, scale: float, age: float, muddy := false) -> void:
	var base := OCHRE if muddy else CYAN
	var foam := CREAM if muddy else FOAM
	var across := outward.orthogonal()
	for index in range(11):
		var seed := _seed(index * 29 + 30)
		var phase := fposmod(age * (0.044 + 0.039 * seed) + seed, 1.0)
		var spread := lerpf(-1.0, 1.0, float(index) / 10.0)
		var place := center + scale * (across * spread * (18.0 + phase * 73.0)
			+ outward * (3.0 + absf(spread) * 15.0 + phase * phase * 43.0))
		var brightness := sin(phase * PI) * (0.95 - absf(spread) * 0.26)
		var size := lerpf(33.0, 18.0, phase) * scale
		_foam_patch(canvas, place, Vector2(size, size * 0.62), across.angle() + spread * 0.32,
			index, Color(base.lerp(foam, brightness), brightness))


static func _draw_crest(canvas: CanvasItem, view: Arena, wave: Wave, frame: int, height_scale: float, settle: float, muddy: bool) -> void:
	var colors := SILT if muddy else COLORS
	var foam := CREAM if muddy else FOAM
	var froth_tint := OCHRE if muddy else CYAN
	# Sample just inside the intersection so the outer lip still breaks against the boundary.
	var front := minf(wave.front_at(frame), maxf(0.0, wave.end_distance - 0.2))
	var section := Wave.cross_section(wave.origin + wave.heading * front, wave.side, wave.half_width)
	if section.y - section.x < 2.0:
		return
	var age := float(frame - wave.release_frame)
	var verts: Array[PackedVector2Array] = []
	for row_index in range(PROFILE.size()):
		var row := PackedVector2Array()
		var profile: Vector2 = PROFILE[row_index]
		for index in range(SAMPLES):
			var t := float(index) / (SAMPLES - 1.0)
			var shoulder := pow(maxf(0.0, sin(t * PI)), 0.67)
			var swell := (0.16 + 0.84 * shoulder) * (
				0.86 + sin(t * 11.2 + age * 0.14) * 0.20 + cos(t * 18.1 - age * 0.08) * 0.10)
			var churn := sin(t * 30.0 - age * 0.31) * 7.0 + sin(t * 59.0 - age * 0.41) * 3.0
			var lag := (1.0 - shoulder) * 33.0 + (0.5 + 0.5 * sin(t * 15.3 + age * 0.16)) * 21.0
			var along := maxf(0.0, front + profile.x * lerpf(0.4, 1.0, height_scale) - lag * height_scale)
			var lateral := lerpf(section.x, section.y, t)
			var ground := wave.origin + wave.heading * along + wave.side * lateral
			ground = ground.clamp(Layout.FLOOR.position, Layout.FLOOR.end)
			var crest_height := maxf(0.0, profile.y * swell + churn * sin(float(row_index) * PI / 9.0))
			row.append(view.screen_point(ground, crest_height * height_scale))
		verts.append(row)

	for index in range(PROFILE.size() - 1):
		var row := index if wave.heading.y >= 0.0 else PROFILE.size() - 2 - index
		var rear := verts[row]
		var next := verts[row + 1]
		for column in range(SAMPLES - 1):
			var flicker := sin(age * 0.22 + float(column) * 1.69 + float(row) * 0.86)
			var rear_color: Color = colors[row].lightened(0.06 * flicker)
			var next_color: Color = colors[row + 1].lightened(0.06 * flicker)
			rear_color.a *= 1.0 - settle
			next_color.a *= 1.0 - settle
			_strip(canvas, rear[column], rear[column + 1], next[column + 1], next[column], rear_color, next_color)
	var scale := view.screen_scale(wave.origin + wave.heading * front)
	var wave_edge := verts[9][3].direction_to(verts[9][SAMPLES - 4]).angle()
	for index in range(1, SAMPLES - 1):
		var bob := fposmod(age * (0.055 + _seed(index * 19) * 0.026) + _seed(index * 13), 1.0)
		var intensity := sin(bob * PI) * height_scale
		var width := lerpf(29.0, 83.0, _seed(index * 11)) * scale
		if _seed(index * 7) > 0.22:
			var crest := verts[5][index].lerp(verts[7][index], bob * 0.73)
			crest += Vector2.UP * (5.0 + 11.0 * bob) * scale
			_foam_patch(canvas, crest, Vector2(width, width * 0.61), wave_edge + sin(float(index)) * 0.34,
				index, Color(foam, intensity * 0.97))
			var spray := crest + Vector2.UP * (4.0 + 20.0 * bob) * scale
			canvas.draw_circle(spray, width * (0.045 + 0.025 * bob),
				Color(foam, intensity * 0.78), true, -1.0, true)
		if muddy:
			# Cut torn streaks across the lip and carry clumps *down* into the
			# trough, rather than tinting Surf's weightless spray brown.
			# Rivulets travel on the existing sampled surface, never beyond
			# the colliding edge. Its back and front face project differently.
			var row := 1 if wave.heading.y < .3 else 8
			var foot := verts[row][index]
			var peak := verts[5][index]
			var rim := peak.lerp(foot, bob)
			var curl := rim.lerp(verts[3 if row == 1 else 7][index + 1], .27)
			var trail := PackedVector2Array([peak.lerp(rim, .17), curl, rim.lerp(foot, .18)])
			canvas.draw_polyline(trail, Color(BED, .61 * intensity), scale * 9.0, true)
			canvas.draw_polyline(trail, Color(OLIVE if index % 3 else CREAM, .74 * intensity), scale * 4.2, true)
			if index % 2:
				_foam_patch(canvas, rim, Vector2(width * .94, width * .44), peak.direction_to(foot).angle(),
					index, Color(CREAM, intensity * .56))
			var spill := verts[5][index].lerp(verts[8][index], bob * bob)
			var radius := scale * (3.5 + _seed(index * 37) * 6.0)
			var tint := BED.lerp(OCHRE, _seed(index * 29))
			var drab := peak.lerp(foot, bob * .58) + Vector2.UP * sin(PI * bob) * scale * (20 + _seed(index * 61) * 45)
			canvas.draw_circle(drab, radius * .92, Color(tint, .97 * intensity), true, -1.0, true)
			canvas.draw_circle(drab + Vector2.UP * radius * .4, radius * .56, Color(CREAM, .88 * intensity), true, -1.0, true)
			canvas.draw_line(spill - Vector2.DOWN * radius * 2.4, spill, Color(tint, intensity * .75), radius, true)
			canvas.draw_circle(spill, radius, Color(tint, intensity * .98), true, -1.0, true)
			var lip := verts[5][index].lerp(verts[6][index], .28 + bob * .55)
			var stop := verts[5][index + 1].lerp(verts[6][index + 1], bob * .33)
			canvas.draw_line(lip, lip.lerp(stop, .84), Color(CREAM, intensity * .94), radius * .92, true)
		if index % 2 == 0:
			var froth := verts[9][index].lerp(verts[8][index], bob * 0.28)
			_foam_patch(canvas, froth, Vector2(width * 0.94, width * 0.47), wave_edge + 0.31,
				index + 1, Color(froth_tint.lerp(foam, _seed(index * 17)), (1.0 - settle) * 0.54 * sin(bob * PI)))


static func _foam_patch(canvas: CanvasItem, center: Vector2, size: Vector2, angle: float,
		pattern: int, tint: Color) -> void:
	canvas.draw_set_transform(center, angle)
	canvas.draw_texture_rect_region(FOAM_ATLAS, Rect2(-size * 0.5, size),
		Rect2(Vector2(float(pattern % 4) * FOAM_CELL.x, 0.0), FOAM_CELL), tint)
	canvas.draw_set_transform(Vector2.ZERO)


static func _draw_splash(canvas: CanvasItem, view: Arena, wave: Wave, age: float, muddy: bool) -> void:
	var base := OCHRE if muddy else CYAN
	var foam := CREAM if muddy else FOAM
	var expand := smoothstep(0.0, 12.0, age)
	var opacity := 1.0 - smoothstep(7.0, Wave.IMPACT_FRAMES, age)
	var scale := view.screen_scale(wave.hit_position)
	for bank: float in [-1.0, 1.0]:
		for index in range(8):
			var seed := index * 23 + (31 if bank > 0.0 else 0)
			var scatter := wave.side * bank * lerpf(39.0, 114.0, _seed(seed)) + wave.heading * (32.0 + index * 7.0)
			var position := wave.hit_position + scatter * expand
			position = position.clamp(Layout.FLOOR.position, Layout.FLOOR.end)
			var lift := sin(expand * PI) * (28.0 + _seed(seed + 9) * 56.0)
			var tip := view.screen_point(position, lift + 7.0)
			var center := view.screen_point(wave.hit_position.lerp(position, 0.53), lift * 0.39 + 5.0)
			var width := lerpf(3.0, 6.0, _seed(seed + 6)) * scale * opacity
			canvas.draw_line(center, tip, Color(base, opacity * 0.85), width * 2.4, true)
			canvas.draw_circle(tip, width, Color(foam, opacity), true, -1.0, true)
			if muddy:
				var clod := view.screen_point(position, lift * .62 + 2.0)
				canvas.draw_circle(clod, width * 1.48, Color(BED, opacity), true, -1.0, true)
				canvas.draw_circle(clod + Vector2.UP * width * .42, width * .87, Color(OLIVE, opacity), true, -1.0, true)


# Only when the battle actually lowered accuracy. A split sight slides down
# through the drips; the standard shared hit splash above does not imply a proc.
static func draw_muddy_hit(canvas: CanvasItem, center: Vector2, direction: Vector2, scale: float,
		progress: float, frame: int) -> void:
	if progress >= 1.0:
		return
	var alpha := 1.0 - smoothstep(.59, 1.0, progress)
	var point := center + Vector2.UP * scale * lerpf(92, 50, progress)
	for i in 7:
		var fall := fposmod(frame * .043 + _seed(i * 19), 1.0)
		var pos := point + Vector2(lerpf(-37, 37, i / 6.0), -11 + fall * fall * 57) * scale
		pos += direction * (fall * 13.0 * scale)
		canvas.draw_line(pos, pos + Vector2.DOWN * scale * 10, Color(BED, alpha * sin(fall * PI)), scale * 5.0, true)
	for color in [BED, CREAM]:
		var w := scale * (8.0 if color == BED else 3.6)
		for i in 4:
			var angle := i * PI * .5
			canvas.draw_arc(point, 18.0 * scale, angle + .19, angle + 1.38, 9, Color(color, alpha), w, true)
		canvas.draw_line(point + Vector2(-21, 19) * scale, point + Vector2(21, -19) * scale, Color(color, alpha), w, true)
		canvas.draw_polyline(PackedVector2Array([point + Vector2(-11, 25) * scale,
			point + Vector2(0, 34) * scale, point + Vector2(11, 25) * scale]), Color(color, alpha), w, true)


static func _strip(canvas: CanvasItem, a: Vector2, b: Vector2, c: Vector2, d: Vector2,
		rear: Color, front: Color) -> void:
	if absf((b - a).cross(c - a)) > 0.06:
		canvas.draw_polygon(PackedVector2Array([a, b, c]), PackedColorArray([rear, rear, front]))
	if absf((c - a).cross(d - a)) > 0.06:
		canvas.draw_polygon(PackedVector2Array([a, c, d]), PackedColorArray([rear, front, front]))


static func _seed(value: int) -> float:
	return fposmod(sin(float(value) * 12.9898 + 13.7) * 43758.5453, 1.0)
