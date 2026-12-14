extends Control

signal finished

const VIDEO_PATH := "res://assets/cinematics/emerald_intro.ogv"
const VIDEO_SIZE := Vector2(240.0, 160.0)

var _video_player: VideoStreamPlayer
var _finished := false


static func has_video() -> bool:
	return FileAccess.file_exists(VIDEO_PATH)


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var background := ColorRect.new()
	background.color = Color.BLACK
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(background)

	if not FileAccess.file_exists(VIDEO_PATH):
		call_deferred("_finish")
		return

	var stream := load(VIDEO_PATH) as VideoStream
	if stream == null:
		push_error("Could not load Emerald intro video: %s" % VIDEO_PATH)
		call_deferred("_finish")
		return

	_video_player = VideoStreamPlayer.new()
	_video_player.name = "Video"
	_video_player.stream = stream
	_video_player.audio_track = 0
	_video_player.expand = true
	_video_player.loop = false
	_video_player.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_video_player.finished.connect(_finish)
	add_child(_video_player)
	resized.connect(_fit_video)
	_fit_video()
	_video_player.play()


func _fit_video() -> void:
	if not is_instance_valid(_video_player) or size.x <= 0.0 or size.y <= 0.0:
		return
	var scale := minf(size.x / VIDEO_SIZE.x, size.y / VIDEO_SIZE.y)
	var fitted_size := VIDEO_SIZE * scale
	_video_player.position = (size - fitted_size) * 0.5
	_video_player.size = fitted_size


func _input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	get_viewport().set_input_as_handled()
	_finish()


func _finish() -> void:
	if _finished:
		return
	_finished = true
	if is_instance_valid(_video_player) and _video_player.is_playing():
		_video_player.stop()
	finished.emit()
