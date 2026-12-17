extends RefCounted
## Reusable 2.5D stone-bank builder for Emerald-derived outdoor maps.
##
## Every ledge cell contributes the authored rock silhouette of its 16x16
## tile. The silhouettes are snapped to half-cell arms, merged into one
## footprint per connected bank and extruded to a closed solid of real
## height and depth. Convex corners and the re-entrant inner elbow of a turn
## are rounded into arcs, and the upper rim gets a rounded shoulder, so a
## straight run, a rounded end and an L-shaped turn read as one continuous
## stone bank. Top and wall faces sample clean rock swatches of the authored
## tile art (lit rim rows for the top, facade rows for the walls); the grey
## outline pixels and any grass remnants are never part of the mesh.

const CELL := 16
const HEIGHT := .42
const ALPHA := .5
const BEVEL := .06
const CORNER_RADIUS := .20
const INNER_RADIUS := .13
const ARC_STEPS := 5
const BEVEL_STEPS := 3
const TOP_BAND := 2.0
const TOP_TINT := Color(1.0, 0.985, 0.97)
const RIM_TINT := Color(1.0, 0.975, 0.96)
const FALLBACK_INK := Color(98.0 / 255.0, 65.0 / 255.0, 82.0 / 255.0)


## Returns a copy of `art` with the grey-lavender outline pixels of every
## ledge cell replaced by the nearest rock tone. The original image stays
## untouched for all other map layers; builders that draw a dedicated ledge
## material should hand this copy to `build()`.
static func cleaned_art(art: Image, cells: Array[Vector2i]) -> Image:
	var size := art.get_size()
	var out: Image = null
	for cell: Vector2i in cells:
		var ox := cell.x * CELL
		var oz := cell.y * CELL
		if ox < 0 or oz < 0 or ox + CELL > size.x or oz + CELL > size.y:
			continue
		var rim: Array[Vector2i] = []
		for pz in CELL:
			for px in CELL:
				if _is_rim(art.get_pixel(ox + px, oz + pz)):
					rim.append(Vector2i(px, pz))
		if rim.is_empty():
			continue
		if out == null:
			out = art.duplicate() as Image
		for point in rim:
			var replacement := FALLBACK_INK
			var best := 999
			for dz in range(-3, 4):
				for dx in range(-3, 4):
					var nx := point.x + dx
					var nz := point.y + dz
					if nx < 0 or nz < 0 or nx >= CELL or nz >= CELL:
						continue
					var ink := art.get_pixel(ox + nx, oz + nz)
					if _is_rock(ink):
						var distance := dx * dx + dz * dz
						if distance < best:
							best = distance
							replacement = ink
			out.set_pixel(ox + point.x, oz + point.y, replacement)
	return out if out != null else art


## `surface` must already have begun its primitive. Multiple ledge groups can
## share one SurfaceTool or one map can build each group into its own mesh.
static func build(surface: SurfaceTool, art: Image, cells: Array[Vector2i], base := 0.0) -> void:
	var infos := {}
	var seen := {}
	var sub := {}
	for cell: Vector2i in cells:
		if seen.has(cell):
			continue
		seen[cell] = true
		var info := _parse_cell(art, cell)
		if info.is_empty():
			continue
		infos[cell] = info
		var has_h: bool = info["has_h"]
		var has_v: bool = info["has_v"]
		for rel: Vector2i in info["sub"]:
			var key := Vector2i(cell.x * 2 + rel.x, cell.y * 2 + rel.y)
			var arm := "V" if has_v and not (has_h and rel.y == 1) else "H"
			sub[key] = {"cell": cell, "arm": arm}
	if sub.is_empty():
		return
	var atlas := Vector2(art.get_size())
	for loop: Array in _boundary_loops(sub):
		var segs := _merge_loop(loop)
		if segs.size() >= 3:
			_emit_bank(surface, atlas, infos, sub, segs, base)


static func _emit_bank(surface: SurfaceTool, atlas: Vector2, infos: Dictionary,
		sub: Dictionary, segs: Array, base: float) -> void:
	var count := segs.size()
	var pieces: Array = []
	for i in count:
		var prev: Dictionary = segs[(i + count - 1) % count]
		var cur: Dictionary = segs[i]
		var vertex: Vector2 = cur["a"]
		var d1: Vector2 = prev["dir"]
		var d2: Vector2 = cur["dir"]
		var cross := d1.x * d2.y - d1.y * d2.x
		var inward1 := Vector2(-d1.y, d1.x)
		if absf(cross) < .001:
			pieces.append([{"p": vertex, "inward": inward1, "arc": false,
				"center": Vector2.ZERO, "radius": 0.0, "convex": false, "radial": Vector2.ZERO}])
			continue
		var convex := cross > 0.0
		var target := CORNER_RADIUS if convex else INNER_RADIUS
		var radius: float = minf(target, .42 * minf(prev["length"], cur["length"]))
		var p1 := vertex - d1 * radius
		var p2 := vertex + d2 * radius
		var center := vertex - d1 * radius + d2 * radius if convex else p1 - inward1 * radius
		var phi0 := atan2(p1.y - center.y, p1.x - center.x)
		var delta := PI * .5 if convex else -PI * .5
		var nodes: Array = []
		for k in range(ARC_STEPS + 1):
			var phi := phi0 + delta * float(k) / float(ARC_STEPS)
			var radial := Vector2(cos(phi), sin(phi))
			nodes.append({
				"p": center + radial * radius,
				"inward": -radial if convex else radial,
				"arc": true, "center": center, "radius": radius,
				"convex": convex, "radial": radial,
			})
		pieces.append(nodes)
	var nodes: Array = []
	var node_seg: Array[int] = []
	for i in count:
		for node: Dictionary in pieces[i]:
			nodes.append(node)
			node_seg.append(i)
	var total := nodes.size()
	# Rounded shoulder rings (level 0 = top face outline, BEVEL_STEPS = wall top).
	var rings: Array = []
	for level in range(BEVEL_STEPS + 1):
		var theta := PI * .5 * float(level) / float(BEVEL_STEPS)
		var offset := BEVEL * (1.0 - sin(theta))
		var ring := PackedVector2Array()
		for node: Dictionary in nodes:
			ring.append(_ring_pos(node, offset))
		rings.append(ring)
	var ring_y: Array[float] = []
	for level in range(BEVEL_STEPS + 1):
		var theta := PI * .5 * float(level) / float(BEVEL_STEPS)
		ring_y.append(HEIGHT - BEVEL * (1.0 - cos(theta)))
	_emit_top(surface, atlas, infos, sub, rings[0])
	# Rounded rim shoulder.
	for level in BEVEL_STEPS:
		var lower: PackedVector2Array = rings[level]
		var upper: PackedVector2Array = rings[level + 1]
		for k in total:
			var n := (k + 1) % total
			var seg_index := node_seg[k]
			var seg: Dictionary = segs[seg_index]
			var info: Dictionary = infos[seg["cell"]]
			var out_a := _outward(nodes[k])
			var out_b := _outward(nodes[n])
			var side := Vector3(out_a.x + out_b.x, 0.0, out_a.y + out_b.y)
			if side.length_squared() < .0001:
				side = Vector3(out_a.x, 0.0, out_a.y)
			var bias := 1.0 - float(level) / float(BEVEL_STEPS)
			var shade_a := _shade(out_a).lerp(RIM_TINT, .55 * bias)
			var shade_b := _shade(out_b).lerp(RIM_TINT, .55 * bias)
			_quad(surface,
				[Vector3(lower[k].x, ring_y[level], lower[k].y),
				 Vector3(lower[n].x, ring_y[level], lower[n].y),
				 Vector3(upper[n].x, ring_y[level + 1], upper[n].y),
				 Vector3(upper[k].x, ring_y[level + 1], upper[k].y)],
				[_seg_uv(seg, info, lower[k], 1.0, atlas),
				 _seg_uv(seg, info, lower[n], 1.0, atlas),
				 _seg_uv(seg, info, upper[n], 1.0, atlas),
				 _seg_uv(seg, info, upper[k], 1.0, atlas)],
				[shade_a, shade_b, shade_b, shade_a],
				Vector3(side.x, 1.0, side.z))
	# Vertical walls down to the ground.
	var wall_top: PackedVector2Array = rings[BEVEL_STEPS]
	for k in total:
		var n := (k + 1) % total
		var seg_index := node_seg[k]
		var seg: Dictionary = segs[seg_index]
		var info: Dictionary = infos[seg["cell"]]
		var out_a := _outward(nodes[k])
		var out_b := _outward(nodes[n])
		var shade_a := _shade(out_a)
		var shade_b := _shade(out_b)
		var side := Vector3(out_a.x + out_b.x, 0.0, out_a.y + out_b.y)
		if side.length_squared() < .0001:
			side = Vector3(out_a.x, 0.0, out_a.y)
		_quad(surface,
			[Vector3(wall_top[k].x, ring_y[BEVEL_STEPS], wall_top[k].y),
			 Vector3(wall_top[n].x, ring_y[BEVEL_STEPS], wall_top[n].y),
			 Vector3(wall_top[n].x, base, wall_top[n].y),
			 Vector3(wall_top[k].x, base, wall_top[k].y)],
			[_seg_uv(seg, info, wall_top[k], 1.0, atlas),
			 _seg_uv(seg, info, wall_top[n], 1.0, atlas),
			 _seg_uv(seg, info, wall_top[n], .0, atlas),
			 _seg_uv(seg, info, wall_top[k], .0, atlas)],
			[shade_a, shade_b, Color(shade_b.r * .9, shade_b.g * .9, shade_b.b * .92),
			 Color(shade_a.r * .9, shade_a.g * .9, shade_a.b * .92)],
			side)


static func _emit_top(surface: SurfaceTool, atlas: Vector2, infos: Dictionary,
		sub: Dictionary, top: PackedVector2Array) -> void:
	for key: Vector2i in sub:
		var meta: Dictionary = sub[key]
		var info: Dictionary = infos[meta["cell"]]
		var arm: String = meta["arm"]
		var x0 := key.x * .5
		var z0 := key.y * .5
		var poly := _clean_poly(_clip_rect(top, x0, z0, x0 + .5, z0 + .5))
		if poly.size() < 3:
			continue
		var indices := Geometry2D.triangulate_polygon(poly)
		if indices.is_empty():
			continue
		for t in range(0, indices.size(), 3):
			var a := poly[indices[t]]
			var b := poly[indices[t + 1]]
			var c := poly[indices[t + 2]]
			var area2 := (b.x - a.x) * (c.y - a.y) - (b.y - a.y) * (c.x - a.x)
			if absf(area2) < 1e-8:
				continue
			if area2 < 0.0:
				var swap := b
				b = c
				c = swap
			for point: Vector2 in [a, b, c]:
				_vert(surface, Vector3(point.x, HEIGHT, point.y),
					_top_uv(info, arm, point, atlas), TOP_TINT)


static func _parse_cell(art: Image, cell: Vector2i) -> Dictionary:
	var ox := cell.x * CELL
	var oz := cell.y * CELL
	if ox < 0 or oz < 0 or ox + CELL > art.get_width() or oz + CELL > art.get_height():
		return {}
	var rock: Array = []
	var rows: Array[int] = []
	var top := -1
	var x_low := CELL
	var x_high := -1
	for pz in CELL:
		var row: Array[bool] = []
		var row_count := 0
		for px in CELL:
			var solid := _is_rock(art.get_pixel(ox + px, oz + pz))
			row.append(solid)
			if solid:
				row_count += 1
				x_low = mini(x_low, px)
				x_high = maxi(x_high, px)
		rock.append(row)
		rows.append(row_count)
		if row_count > 0 and top < 0:
			top = pz
	if top < 0:
		return {}
	var info := {"cell": cell, "ox": ox, "oz": oz, "rock": rock,
		"h_rect": Rect2i(), "v_rect": Rect2i(), "has_h": false, "has_v": false,
		"h_u0": 0.0, "h_uw": 1.0, "v_u0": 0.0, "v_uw": .5, "v_top_last": false}
	if top >= 8:
		info["has_h"] = true
		if x_high - x_low + 1 >= 11:
			info["sub"] = [Vector2i(0, 1), Vector2i(1, 1)]
			info["h_u0"] = 0.0
			info["h_uw"] = 1.0
		else:
			var half := 0 if x_low + x_high < 15 else 1
			info["sub"] = [Vector2i(half, 1)]
			info["h_u0"] = half * .5
			info["h_uw"] = .5
	else:
		var sum_x := 0.0
		var count := 0
		for pz in 8:
			for px in CELL:
				if rock[pz][px]:
					sum_x += px
					count += 1
		var side := 1 if count > 0 and sum_x / count >= 7.5 else 0
		var lower_low := CELL
		var lower_high := -1
		for pz in range(8, CELL):
			for px in CELL:
				if rock[pz][px]:
					lower_low = mini(lower_low, px)
					lower_high = maxi(lower_high, px)
		var has_h := lower_low < 8 and lower_high >= 8
		var sub: Array[Vector2i] = [Vector2i(side, 0), Vector2i(side, 1)]
		if has_h:
			sub.append(Vector2i(1 - side, 1))
		info["sub"] = sub
		info["has_v"] = true
		info["has_h"] = has_h
		info["v_u0"] = side * .5
		info["v_uw"] = .5
		info["h_u0"] = 0.0
		info["h_uw"] = 1.0
	if info["has_h"]:
		info["h_rect"] = _find_rect(rock, 8, CELL, 0, CELL, true)
	if info["has_v"]:
		var col0 := 8 if info["v_u0"] > 0.0 else 0
		info["v_rect"] = _find_rect(rock, 0, CELL, col0, col0 + 8, false)
		if info["v_rect"].size == Vector2i.ZERO:
			info["v_rect"] = info["h_rect"]
		if info["v_rect"].size.x > 0:
			var rect: Rect2i = info["v_rect"]
			var first := 0.0
			var last := 0.0
			for py in range(rect.position.y, rect.end.y):
				first += _luminance(art.get_pixel(ox + rect.position.x, oz + py))
				last += _luminance(art.get_pixel(ox + rect.end.x - 1, oz + py))
			info["v_top_last"] = last > first
	if info["h_rect"].size == Vector2i.ZERO:
		info["h_rect"] = info["v_rect"]
	return info


## Largest all-rock rectangle inside rows [row0,row1) and columns [col0,col1).
static func _find_rect(rock: Array, row0: int, row1: int, col0: int, col1: int,
		wide: bool) -> Rect2i:
	var best := Rect2i()
	var best_score := -1.0
	for y0 in range(row0, row1):
		for y1 in range(y0 + 1, row1 + 1):
			var height := y1 - y0
			var run_start := -1
			for x in range(col0, col1 + 1):
				var ok := x < col1
				if ok:
					for y in range(y0, y1):
						if not rock[y][x]:
							ok = false
							break
				if ok:
					if run_start < 0:
						run_start = x
				elif run_start >= 0:
					var width := x - run_start
					var score := float(width * height) * 100.0
					score += float(width * 8) if wide else float(height * 8)
					if score > best_score:
						best_score = score
						best = Rect2i(run_start, y0, width, height)
					run_start = -1
	return best


static func _boundary_loops(sub: Dictionary) -> Array:
	var edges: Array = []
	for key: Vector2i in sub:
		var meta: Dictionary = sub[key]
		var gx := key.x
		var gz := key.y
		var sides := [
			[Vector2i(gx, gz - 1), Vector2i(gx, gz), Vector2i(gx + 1, gz)],
			[Vector2i(gx + 1, gz), Vector2i(gx + 1, gz), Vector2i(gx + 1, gz + 1)],
			[Vector2i(gx, gz + 1), Vector2i(gx + 1, gz + 1), Vector2i(gx, gz + 1)],
			[Vector2i(gx - 1, gz), Vector2i(gx, gz + 1), Vector2i(gx, gz)],
		]
		for side: Array in sides:
			if sub.has(side[0]):
				continue
			edges.append({"a": side[1], "b": side[2], "cell": meta["cell"], "arm": meta["arm"]})
	var by_start := {}
	for i in edges.size():
		var start: Vector2i = edges[i]["a"]
		if not by_start.has(start):
			by_start[start] = []
		by_start[start].append(i)
	var used: Array[bool] = []
	used.resize(edges.size())
	used.fill(false)
	var loops: Array = []
	for i in edges.size():
		if used[i]:
			continue
		var loop: Array = []
		var start_vertex: Vector2i = edges[i]["a"]
		var cursor := i
		var guard := 0
		while cursor >= 0 and not used[cursor]:
			used[cursor] = true
			loop.append(edges[cursor])
			var at: Vector2i = edges[cursor]["b"]
			if at == start_vertex:
				break
			var candidates: Array = by_start.get(at, [])
			var next := -1
			if candidates.size() == 1:
				next = candidates[0] if not used[candidates[0]] else -1
			else:
				var d_in: Vector2i = edges[cursor]["b"] - edges[cursor]["a"]
				var best_turn := -99
				for candidate: int in candidates:
					if used[candidate]:
						continue
					var d2: Vector2i = edges[candidate]["b"] - edges[candidate]["a"]
					var cross := d_in.x * d2.y - d_in.y * d2.x
					var dot := d_in.x * d2.x + d_in.y * d2.y
					var turn := cross * 2 + (1 if dot > 0 else 0)
					if turn > best_turn:
						best_turn = turn
						next = candidate
			cursor = next
			guard += 1
			if guard > edges.size() + 4:
				break
		if not loop.is_empty():
			loops.append(loop)
	return loops


static func _merge_loop(loop: Array) -> Array:
	var total := loop.size()
	var start := 0
	for k in total:
		var prev_edge: Dictionary = loop[(k + total - 1) % total]
		var cur_edge: Dictionary = loop[k]
		if _joinable(prev_edge, cur_edge):
			continue
		start = k
		break
	var merged: Array = []
	for step in total:
		var edge: Dictionary = loop[(start + step) % total]
		if not merged.is_empty():
			var last: Dictionary = merged[-1]
			var last_edge: Dictionary = last["edge"]
			var same_dir: Vector2i = last_edge["b"] - last_edge["a"]
			var this_dir: Vector2i = edge["b"] - edge["a"]
			if same_dir == this_dir and last_edge["cell"] == edge["cell"] and last_edge["arm"] == edge["arm"]:
				last["edge"] = {"a": last_edge["a"], "b": edge["b"],
					"cell": edge["cell"], "arm": edge["arm"]}
				continue
		merged.append({"edge": edge})
	var segs: Array = []
	for entry: Dictionary in merged:
		var edge: Dictionary = entry["edge"]
		var a := Vector2(edge["a"]) * .5
		var b := Vector2(edge["b"]) * .5
		var delta := Vector2(edge["b"] - edge["a"])
		segs.append({
			"a": a, "b": b, "dir": delta.normalized(),
			"length": delta.length() * .5,
			"cell": edge["cell"], "arm": edge["arm"],
		})
	return segs


static func _joinable(first: Dictionary, second: Dictionary) -> bool:
	var d1: Vector2i = first["b"] - first["a"]
	var d2: Vector2i = second["b"] - second["a"]
	return d1 == d2 and first["cell"] == second["cell"] and first["arm"] == second["arm"]


static func _ring_pos(node: Dictionary, offset: float) -> Vector2:
	if node["arc"]:
		var radius: float = node["radius"]
		var scaled: float = radius - offset if node["convex"] else radius + offset
		return node["center"] + node["radial"] * scaled
	return node["p"] + node["inward"] * offset


static func _outward(node: Dictionary) -> Vector2:
	var inward: Vector2 = node["inward"]
	return -inward


static func _shade(outward: Vector2) -> Color:
	var north := clampf(-outward.y, 0.0, 1.0)
	var east := clampf(outward.x, 0.0, 1.0)
	var west := clampf(-outward.x, 0.0, 1.0)
	var level := 1.0 - .28 * north - .10 * east - .13 * west
	return Color(level, level, level + .055 * north + .04 * west)


## Maps a normalized position along one axis of an all-rock source rect onto
## the centre of a texel, keeping every sample strictly inside the rock swatch
## so alpha scissor never cuts a hole into a face.
static func _span(origin: float, size: float, t: float) -> float:
	return origin + .5 + clampf(t, 0.0, 1.0) * maxf(size - 1.0, 0.0)


static func _seg_uv(seg: Dictionary, info: Dictionary, point: Vector2, v: float,
		atlas: Vector2) -> Vector2:
	var cell: Vector2i = seg["cell"]
	var dir: Vector2 = seg["dir"]
	var uv := Vector2.ZERO
	if seg["arm"] == "H":
		var rect: Rect2i = info["h_rect"]
		var t: float = 0.0
		if absf(dir.x) > .5:
			t = (point.x - cell.x - float(info["h_u0"])) / float(info["h_uw"])
		else:
			t = (point.y - cell.y - .5) / .5
		uv = Vector2(_span(info["ox"] + rect.position.x, rect.size.x, t),
			_span(info["oz"] + rect.position.y, rect.size.y, 1.0 - v))
	else:
		var rect: Rect2i = info["v_rect"]
		var t: float = 0.0
		if absf(dir.y) > .5:
			t = point.y - cell.y
		else:
			t = (point.x - cell.x - float(info["v_u0"])) / float(info["v_uw"])
		var across: float = v if info["v_top_last"] else 1.0 - v
		uv = Vector2(_span(info["ox"] + rect.position.x, rect.size.x, across),
			_span(info["oz"] + rect.position.y, rect.size.y, t))
	return uv / atlas


static func _top_uv(info: Dictionary, arm: String, point: Vector2, atlas: Vector2) -> Vector2:
	var cell: Vector2i = info["cell"]
	var u := point.x - cell.x
	var v := point.y - cell.y
	if arm == "H":
		var rect: Rect2i = info["h_rect"]
		var fu: float = (u - float(info["h_u0"])) / float(info["h_uw"])
		var fv: float = (v - .5) / .5
		var band: float = minf(TOP_BAND, float(rect.size.y))
		return Vector2(_span(info["ox"] + rect.position.x, rect.size.x, fu),
			_span(info["oz"] + rect.position.y, band, 1.0 - fv)) / atlas
	var rect: Rect2i = info["v_rect"]
	var fu: float = (u - float(info["v_u0"])) / float(info["v_uw"])
	return Vector2(_span(info["ox"] + rect.position.x, rect.size.x, fu),
		_span(info["oz"] + rect.position.y, rect.size.y, v)) / atlas


static func _clip_rect(poly: PackedVector2Array, x0: float, z0: float, x1: float,
		z1: float) -> PackedVector2Array:
	var out := poly
	out = _clip_edge(out, Vector2(1, 0), x0)
	out = _clip_edge(out, Vector2(-1, 0), -x1)
	out = _clip_edge(out, Vector2(0, 1), z0)
	out = _clip_edge(out, Vector2(0, -1), -z1)
	return out


static func _clip_edge(poly: PackedVector2Array, normal: Vector2, limit: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	var count := poly.size()
	if count == 0:
		return out
	for i in count:
		var a := poly[i]
		var b := poly[(i + 1) % count]
		var da := a.dot(normal) - limit
		var db := b.dot(normal) - limit
		if da >= -1e-7:
			out.append(a)
			if db < -1e-7:
				out.append(a.lerp(b, da / (da - db)))
		elif db >= -1e-7:
			out.append(a.lerp(b, da / (da - db)))
	return out


static func _clean_poly(poly: PackedVector2Array) -> PackedVector2Array:
	var dedup := PackedVector2Array()
	for point in poly:
		if dedup.is_empty() or dedup[dedup.size() - 1].distance_to(point) > 1e-5:
			dedup.append(point)
	if dedup.size() > 1 and dedup[0].distance_to(dedup[dedup.size() - 1]) <= 1e-5:
		dedup.remove_at(dedup.size() - 1)
	if dedup.size() < 3:
		return PackedVector2Array()
	var out := PackedVector2Array()
	var count := dedup.size()
	for i in count:
		var prev := dedup[(i + count - 1) % count]
		var cur := dedup[i]
		var nxt := dedup[(i + 1) % count]
		var cross := (cur.x - prev.x) * (nxt.y - cur.y) - (cur.y - prev.y) * (nxt.x - cur.x)
		if absf(cross) > 1e-7:
			out.append(cur)
	return out if out.size() >= 3 else PackedVector2Array()


static func _quad(surface: SurfaceTool, points: Array, uvs: Array, colors: Array,
		outward: Vector3) -> void:
	var p0: Vector3 = points[0]
	var p1: Vector3 = points[1]
	var p2: Vector3 = points[2]
	var std: Vector3 = (p1 - p0).cross(p2 - p0)
	if (-std).dot(outward) < 0.0:
		points = [points[0], points[3], points[2], points[1]]
		uvs = [uvs[0], uvs[3], uvs[2], uvs[1]]
		colors = [colors[0], colors[3], colors[2], colors[1]]
	_vert(surface, points[0], uvs[0], colors[0])
	_vert(surface, points[1], uvs[1], colors[1])
	_vert(surface, points[2], uvs[2], colors[2])
	_vert(surface, points[0], uvs[0], colors[0])
	_vert(surface, points[2], uvs[2], colors[2])
	_vert(surface, points[3], uvs[3], colors[3])


static func _vert(surface: SurfaceTool, point: Vector3, uv: Vector2, color: Color) -> void:
	surface.set_smooth_group(0)
	surface.set_color(color)
	surface.set_uv(uv)
	surface.add_vertex(point)


static func _luminance(color: Color) -> float:
	return color.r * .3 + color.g * .59 + color.b * .11


static func _is_rock(color: Color) -> bool:
	return color.a >= ALPHA and color.r > color.b and color.r >= color.g


static func _is_rim(color: Color) -> bool:
	return color.a >= ALPHA and color.b > color.r and color.b - color.r <= .08 \
		and absf(color.r - color.g) <= .02 and color.r >= .3
