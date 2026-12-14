extends RefCounted

const SIZE := Vector2(1800, 1200)
const GROUND_PROJECTION := Vector2(1.0, 0.8660254)
const STAND_OPENING := Rect2(Vector2(78, 100), SIZE - Vector2(156, 200))
const REAR_ARCHITECTURE_LAYER := 2
const WEST_ARCHITECTURE_LAYER := 3
const EAST_ARCHITECTURE_LAYER := 4
const FLOOR := Rect2(Vector2(122, 140), SIZE - Vector2(244, 280))
const SPAWN_OFFSET := Vector2(305.0, 0.0)
const SPAWNS := [SIZE * 0.5 - SPAWN_OFFSET, SIZE * 0.5 + SPAWN_OFFSET]


static func visual_lift(pixels: float) -> Vector2:
	return Vector2(0.0, pixels / GROUND_PROJECTION.y)
