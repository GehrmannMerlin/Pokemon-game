extends Node2D

const CANVAS_SIZE := Vector2(768, 512)
const OUTER_FRAME := Rect2(31, 78, 706, 379)
const FIELD := Rect2(45, 90, 678, 355)
const WALK_ZONE := Rect2(72, 178, 624, 268)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, CANVAS_SIZE), Color("#111e1c"))
	draw_rect(Rect2(30, 67, 708, 1), Color("#344740"))
	draw_rect(OUTER_FRAME, Color("#30443a"))
	draw_rect(OUTER_FRAME.grow(-2), Color("#182d27"))
	draw_rect(FIELD, Color("#1f382d"))
	draw_rect(Rect2(45, 90, 678, 84), Color("#1a3028"))
	draw_rect(WALK_ZONE.grow(-3), Color("#294238"))
	draw_rect(Rect2(72, 180, 624, 1), Color("#385348"))
	draw_rect(Rect2(72, 441, 624, 2), Color("#385348"))

	var details := RandomNumberGenerator.new()
	details.seed = 1103
	for index in range(96):
		var x := details.randi_range(76, 688)
		var y := details.randi_range(182, 433)
		var shade := Color("#385348") if index % 4 == 0 else Color("#304b3e")
		draw_rect(Rect2(x, y, 2, 2), shade)

	for x in range(104, 694, 32):
		for y in range(203, 441, 32):
			draw_rect(Rect2(x, y, 2, 2), Color("#466057"))

	for x in range(91, 683, 51):
		var offset := details.randi_range(0, 14)
		_draw_grass(Vector2(x, 103 + offset), details.randi_range(13, 25))
		_draw_grass(Vector2(x + 8, 138 - offset), details.randi_range(8, 17))

	_draw_foot_marker(Vector2(384, 330))
	draw_rect(Rect2(30, 468, 708, 1), Color("#344740"))


func _draw_grass(at: Vector2, height: int) -> void:
	draw_rect(Rect2(at.x - 14, at.y + 3, 28, 8), Color("#142620"))
	draw_rect(Rect2(at.x - 12, at.y - 1, 24, 7), Color("#2b4735"))
	draw_rect(Rect2(at.x - 11, at.y - height / 2.0, 5, height / 2.0), Color("#35543d"))
	draw_rect(Rect2(at.x - 4, at.y - height, 6, height + 2), Color("#3f6345"))
	draw_rect(Rect2(at.x + 5, at.y - height / 2.0, 5, height / 2.0 + 1), Color("#36593c"))
	draw_rect(Rect2(at.x - 3, at.y - height + 2, 3, 4), Color("#50734d"))


func _draw_foot_marker(at: Vector2) -> void:
	var stone := Color("#597163")
	var faint := Color("#3e584d")
	draw_rect(Rect2(at.x - 40, at.y - 28, 80, 56), faint, false, 1)
	for side_x in [-1, 1]:
		for side_y in [-1, 1]:
			var corner := at + Vector2(side_x * 40, side_y * 28)
			draw_rect(Rect2(corner.x + minf(0, -side_x * 9), corner.y, 9, 2), stone)
			draw_rect(Rect2(corner.x, corner.y + minf(0, -side_y * 9), 2, 9), stone)
