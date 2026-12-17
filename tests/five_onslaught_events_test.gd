extends SceneTree
const Battle = preload("res://scenes/playtest/battle.tscn")
var checks := 0
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func check(condition: bool, label: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		printerr("FAIL ", label)

func run() -> void:
	var b := Battle.instantiate()
	root.add_child(b)
	b.set_physics_process(false)
	var available: bool = b.has_method("_five_event") and b.has_method("_five_update")
	check(available, "new runtime receives and prunes five-move events")
	if available:
		var samples := {"lift": 2.0, "critical": true}
		b.call("_five_event", "stone_edge", "impact", Vector2(700,460), Vector2(730,460), 20, null, samples)
		samples.critical = false
		var events: Array = b.get("_five_events")
		check(events.size()==1 and events[0].params.critical, "receipt owns a stable parameter copy")
		b.call("_five_event","rock_blast","release",Vector2.ZERO,Vector2.RIGHT,0)
		check(b.get("_five_events").size()==1, "audio-only release never enters render list")
		b.frame_number += 20
		b.call("_five_update")
		check(b.get("_five_events").is_empty(), "expiry at exact life boundary")
		for i in range(160):
			b.call("_five_event","rock_blast","impact",Vector2(i,400),Vector2(i+1,400),9)
		check(b.get("_five_events").size()<=96, "render queue remains bounded")
		b.setup(143,143)
		check(b.get("_five_events").is_empty(), "new battle clears state")
		for i in range(25):
			b.call("_five_event","outrage","trail",Vector2(i,400),Vector2(i+1,400),9,b.player)
		var trails: Dictionary = b.get("_five_trails")
		check(trails.size()==1 and trails.values()[0].positions.size()==16, "actual trail samples are bounded")
		b.frame_number += 14
		b.call("_five_update")
		check(b.get("_five_trails").is_empty(), "wake cannot leak after expiry")
	b.queue_free()
	await create_timer(.65).timeout
	print("FIVE EVENT QUEUE: ",checks," checks, failures=",failures)
	quit(int(failures>0))
