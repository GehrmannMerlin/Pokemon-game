extends SceneTree
const Art=preload("res://scenes/playtest/voice_vacuum_speed_art.gd")
const BG:=Color("#395d65")
var checks:=0
var failed:=0
class ComboPanel extends Node2D:
	var phase:=0.27
	var stage:=0
	var drawn:=0
	var isolated:=""
	const MODES:=["cast","warp_out","warp_in","hit_1","hit_2","hit_3","hit_4","hit_5"]
	func _draw()->void:
		draw_rect(Rect2(0,0,960,500),BG)
		var v:=Vector2(1,0.0)
		if isolated!="":
			var history:=PackedVector2Array()
			for j in range(16):history.append(Vector2(140+j*46,245+20*sin(j*PI/15)))
			Art.draw_fx(self,245,isolated,Vector2(106,245),Vector2(850,245),0.57,18,phase,v,history)
			return
		for j in range(8):
			var o:=Vector2(120+240*(j%4),125+250*floori(j/4.0))
			var a:=o if j<2 else o+Vector2.LEFT*65
			var b:=o if j>1 else o+Vector2.RIGHT*740
			Art.draw_fx(self,245,MODES[j],a,b,0.57,18,phase,v)
			draw_string(ThemeDB.fallback_font,o+Vector2(-54,-86),MODES[j],HORIZONTAL_ALIGNMENT_LEFT,-1,15,Color.WHITE)
			drawn+=1
func ck(ok:bool,name_:String)->void:
	checks+=1
	if not ok:
		push_error(name_);failed+=1
func changed(im:Image,r:Rect2i,bg:Color)->int:
	var n:=0
	for x in range(r.position.x,r.end.x):
		for y in range(r.position.y,r.end.y):
			var c:=im.get_pixel(x,y)
			if absf(c.r-bg.r)+absf(c.g-bg.g)+absf(c.b-bg.b)>0.08:n+=1
	return n
func _initialize()->void:call_deferred("run")
func run()->void:
	var panel:=ComboPanel.new()
	root.content_scale_size=Vector2i(960,500);root.size=Vector2i(960,500)
	root.add_child(panel);panel.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	for p in [0.0,0.08,0.25,0.45,0.7,0.9,1.0]:
		panel.phase=p;panel.queue_redraw()
		await process_frame;await process_frame
	ck(panel.drawn>=56,"all eight phases at 7 progress samples")
	if DisplayServer.get_name()!="headless":
		panel.phase=0.27;panel.queue_redraw();await RenderingServer.frame_post_draw
		var im:=root.get_texture().get_image()
		var bg:=im.get_pixel(0,0)
		var counts:=[]
		for j in range(8):
			var o:=Vector2i(120+240*(j%4),125+250*floori(j/4.0))
			var n:=changed(im,Rect2i(o-Vector2i(96,66),Vector2i(192,154)),bg)
			counts.append(n)
			ck(n>=40,"visible "+ComboPanel.MODES[j])
		ck(counts[7]>maxi(counts[3],maxi(counts[4],maxi(counts[5],counts[6])))*1.5,"larger true finisher")
		# The eight frames are intentionally stationary around their provided
		# event center; no pixels are emitted on a history spanning the arena.
		var args:=OS.get_cmdline_user_args()
		if args.size()>=1:ck(im.save_png(args[0])==OK,"save internal pose sheet")
		for mode in ["dash","warp_out","warp_in"]:
			panel.isolated=mode;panel.queue_redraw();await RenderingServer.frame_post_draw
			im=root.get_texture().get_image()
			ck(changed(im,Rect2i(300,95,350,310),bg)==0,mode+" draws zero path pixels")
			if mode=="dash":ck(changed(im,Rect2i(0,0,960,500),bg)==0,"legacy dash wholly blank")
		# Alternating hits generate four visually different motions around the
		# same impact center and do not spawn more than one contact focus.
		var prev:=PackedByteArray()
		for i in range(1,5):
			panel.isolated="hit_"+str(i);panel.queue_redraw();await RenderingServer.frame_post_draw
			im=root.get_texture().get_image()
			var bytes:=im.get_region(Rect2i(780,180,170,145)).get_data()
			if not prev.is_empty():ck(bytes!=prev,"alternate hit "+str(i))
			prev=bytes
	print("EXTREME_SPEED_COMBO_ART checks=",checks," failed=",failed," draw_phase_calls=",panel.drawn)
	quit(1 if failed else 0)
