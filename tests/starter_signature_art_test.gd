extends SceneTree
## Headless: atlas integrity and complete phase dispatch. With -- --sheet PATH
## under a real display, also save the composited art-only review sheet.
const Art = preload("res://scenes/playtest/starter_signature_art.gd")
const IDS := [662,663,664,778,780,745]
const SAMPLE := [0.0,0.22,0.58,0.86,1.0]
var failures := 0
var checked := 0
var sheet := ""
var panel

class ArtSheet extends Node2D:
	var checks := 0
	var step := 0.45
	func _draw() -> void:
		var ids: Array = [662,663,664,778,780,745]
		var colors := [Color("#433748"),Color("#4b3840"),Color("#34464e"),Color("#414640"),Color("#4b3c39"),Color("#374751")]
		for row in ids.size():
			var id: int = ids[row]
			var y := 54.0+row*105
			draw_rect(Rect2(0,y-50,900,100),colors[row])
			var loc := Vector2(86,y)
			var head := Vector2(447,y+8)
			var to := Vector2(759,y+3)
			var via := PackedVector2Array()
			for j in range(13):via.append(Vector2(287+j*13, y+8-23*sin(j*PI/12)))
			var full := PackedVector2Array()
			for k in range(64):full.append(head+Vector2.from_angle(k*TAU/64)*Vector2(205,65)*step)
			Art.draw_fx(self,id,"cast",loc,to,0.41,14,step,Vector2.RIGHT)
			if id==664: Art.draw_fx(self,id,"area",head,full[0],0.41,22,step,Vector2.RIGHT,full)
			else:Art.draw_fx(self,id,"dash" if id==663 else "flight",Vector2(264,y+8),head,0.41,22,step,Vector2.RIGHT,via)
			Art.draw_fx(self,id,"hit",head,to,0.41,12,step,Vector2.RIGHT)
			checks+=3

func _initialize() -> void:
	for i in OS.get_cmdline_user_args().size():
		if OS.get_cmdline_user_args()[i]=="--sheet" and i+1<OS.get_cmdline_user_args().size():sheet=OS.get_cmdline_user_args()[i+1]
	call_deferred("run")
func test_truth(ok:bool, message:String) -> void:
	checked+=1
	if not ok:
		failures+=1
		push_error(message)
func run() -> void:
	var tex := Art.MOTIFS
	var img := tex.get_image()
	test_truth(tex.get_size()==Vector2(384,288),"Atlas has changed layout")
	if img!=null and not img.is_empty():
		for i in range(12):
			var rect := Rect2i((i%4)*96,floori(i/4.0)*96,96,96)
			var cell := img.get_region(rect)
			var used := cell.get_used_rect()
			test_truth(used.size.x>=25 and used.size.y>=12,"Empty stamp %s"%i)
			test_truth(used.position.x>=2 and used.position.y>=2 and used.end.x<=94 and used.end.y<=94,"Bleeding stamp %s"%i)
	elif DisplayServer.get_name()!="headless":
		test_truth(false,"Atlas unreadable")
	root.content_scale_size=Vector2i(900,632)
	root.size=Vector2i(900,632)
	panel=ArtSheet.new()
	panel.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	root.add_child(panel)
	for p in SAMPLE:
		panel.step=p
		panel.queue_redraw()
		await process_frame
		await process_frame
	test_truth(panel.checks>=18,"No draw calls or renderer failed to compile")
	if sheet!="":
		panel.step=0.44
		panel.queue_redraw()
		await RenderingServer.frame_post_draw
		var frame := root.get_texture().get_image()
		test_truth(frame!=null and not frame.is_empty(),"No GPU sheet")
		if frame!=null and not frame.is_empty():
			test_truth(frame.save_png(sheet)==OK,"Cannot write sheet")
	print("STARTER_SIGNATURE_ART checks=",checked," failed=",failures," phase_draws=",panel.checks)
	quit(1 if failures else 0)
