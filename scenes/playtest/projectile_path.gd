extends RefCounted

var points := PackedVector2Array()
var heights := PackedFloat32Array()
var distances := PackedFloat32Array()
var length := 0.0
var _initial_direction: Vector2


func _init(origin: Vector2, direction: Vector2, height: float) -> void:
	points.append(origin)
	heights.append(height)
	distances.append(0.0)
	_initial_direction = direction


func add(point: Vector2, height: float) -> void:
	var step := points[-1].distance_to(point)
	if step < 0.001:
		heights[-1] = height
		return
	length += step
	points.append(point)
	heights.append(height)
	distances.append(length)


func sample(distance: float) -> Dictionary:
	if points.size() == 1:
		return {"point": points[0] + _initial_direction * distance, "height": heights[0], "direction": _initial_direction}
	var index := distances.bsearch(distance, false)
	index = clampi(index, 1, points.size() - 1)
	var start := points[index - 1]
	var end := points[index]
	var weight := (distance - distances[index - 1]) / (distances[index] - distances[index - 1])
	return {"point": start.lerp(end, weight), "height": lerpf(heights[index - 1], heights[index], clampf(weight, 0.0, 1.0)),
		"direction": start.direction_to(end)}
