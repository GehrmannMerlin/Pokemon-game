extends SceneTree
const Art=preload("res://scenes/playtest/voice_vacuum_speed_art.gd")
var checks:=0
var failed:=0
class Canvas extends Node2D:
	var p:=0.4
	var painted:=0
	func _draw()->void:
		draw_rect(Rect2(0,0,840,480),Color("#343a44"))
		for row in range(3):
			var id:int=[574,410,245][row]
			var a:=Vector2(87,76+158*row)
			var b:=a+Vector2(265,-1)
			var hit:=a+Vector2(500,0)
			var v:=Vector2(0.986,-0.167)
			var hist:=PackedVector2Array()
			if id==574:
				for i in range(25):hist.append(a+v.rotated(-0.5585+1.117*i/24.0)*a.distance_to(b))
			elif id==245:
				for i in range(18):hist.append(b+Vector2((i-17)*9.7,17*sin(PI*i/17)))
			Art.draw_fx(self,id,"cast",a,a,0.43,21,p,v)
			Art.draw_fx(self,id,"warp_in" if id==245 else "flight",a,b,0.43,21,p,v,hist)
			Art.draw_fx(self,id,"hit_5" if id==245 else "hit",b,hit,0.43,21,p,v)
			if id==410:Art.draw_fx(self,id,"clash",b,hit+Vector2(141,0),0.43,21,p,v)
			else:Art.draw_fx(self,id,"miss",b,hit+Vector2(141,0),0.43,21,p,v)
			painted+=4
func ck(x:bool,n:String)->void:
	checks+=1
	if not x:
		push_error(n);failed+=1
func _initialize()->void:call_deferred("run")
func run()->void:
	var atlas:=Art.ATLAS.get_image()
	ck(atlas.get_size()==Vector2i(256,128),"256x128 RGBA atlas")
	for j in range(8):
		var rect:=atlas.get_region(Rect2i(j%4*64,floori(j/4.0)*64,64,64)).get_used_rect()
		ck(rect.size.x>=27 and rect.size.y>=20,"nonempty motif "+str(j))
		ck(rect.position.x>=2 and rect.position.y>=2 and rect.end.x<=62 and rect.end.y<=63,"padded motif "+str(j))
	var sheet:=Canvas.new()
	root.content_scale_size=Vector2i(840,480);root.size=Vector2i(840,480)
	root.add_child(sheet);sheet.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	for sample in [0.0,0.07,0.25,0.47,0.7,0.91,1.0]:
		sheet.p=sample;sheet.queue_redraw();await process_frame;await process_frame
	ck(sheet.painted>=7*12,"all phases drawn")
	if DisplayServer.get_name()!="headless":
		sheet.p=0.34;sheet.queue_redraw();await RenderingServer.frame_post_draw
		var image:=root.get_texture().get_image()
		var bg:=image.get_pixel(0,0)
		for y in [76,234,392]:
			for ar in [Rect2i(38,y-50,110,108),Rect2i(198,y-65,248,133),Rect2i(510,y-68,153,133)]:
				var visible:=0
				for x in range(ar.position.x,ar.end.x,2):
					for z in range(ar.position.y,ar.end.y,2):
						var pix:=image.get_pixel(x,z)
						if absf(pix.r-bg.r)+absf(pix.g-bg.g)+absf(pix.b-bg.b)>0.13:visible+=1
				ck(visible>=9,"unrendered screen cell at "+str(ar))
		var args:=OS.get_cmdline_user_args()
		if args.size()>=1:ck(image.save_png(args[0])==OK,"sheet png")
	print("VOICE_VACUUM_SPEED_ART checks=",checks," failed=",failed," draw_phase_calls=",sheet.painted)
	quit(1 if failed else 0)
