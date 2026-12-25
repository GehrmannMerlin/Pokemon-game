extends SceneTree
const Preview=preload("res://scenes/playtest/pac_preview_art.gd")
var failures:=0
func _initialize()->void:
	call_deferred("_run")
func _run()->void:
	var art=Preview.new()
	var total:=0
	for id in Preview.GROUPS:
		var spec:Array=Preview.GROUPS[id]
		var seq:Array=art.sequence(id)
		if seq.size()!=int(spec[1]):
			printerr("frame count mismatch ", id);failures+=1
		for i in seq.size():
			if seq[i]==null or seq[i].get_width()<=0 or seq[i].get_height()<=0:
				printerr("missing frame ",id," ",i);failures+=1
			total+=1
	print("PAC preview source frames: ",total," failures ",failures)
	quit(0 if failures==0 and total==394 else 1)
