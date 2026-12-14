extends CharacterBody2D

@export var move_speed: float = 144.0
@export_range(1.0, 256.0, 1.0) var walk_cycle_distance: float = 64.0

@onready var sprite: AnimatedSprite2D = $Sprite2D
@onready var walk_frame_count: int = sprite.sprite_frames.get_frame_count(&"walk")

var step_distance: float = 0.0


func _physics_process(_delta: float) -> void:
	var direction := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	var previous_position := position
	velocity = direction * move_speed
	move_and_slide()

	if not is_zero_approx(direction.x):
		sprite.flip_h = direction.x > 0.0

	var distance_moved := position.distance_to(previous_position)
	if is_zero_approx(distance_moved):
		step_distance = 0.0
		sprite.animation = &"idle"
		return

	step_distance = fposmod(step_distance + distance_moved, walk_cycle_distance)
	sprite.animation = &"walk"
	sprite.frame = mini(int(step_distance * walk_frame_count / walk_cycle_distance), walk_frame_count - 1)


func _draw() -> void:
	var shade := Color("#192e2888")
	draw_rect(Rect2(-39, -2, 78, 8), shade)
	draw_rect(Rect2(-34, -6, 68, 4), shade)
	draw_rect(Rect2(-34, 6, 68, 4), shade)
