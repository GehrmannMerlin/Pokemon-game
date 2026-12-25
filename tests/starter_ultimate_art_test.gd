extends SceneTree
const Art=preload("res://scenes/playtest/starter_ultimate_art.gd")
const IDS:=[338,307,308]
const BG:=Color("#315964")
var checks:=0
var failed:=0
class StageGrid extends Node2D:
	var p:=0.34
	var n:=0
	var isolated:=""
	var rev:=false
	func _draw()->void:
		draw_rect(Rect2(0,0,1320,810),BG)
		if isolated!="":
			var a:=Vector2(170,400) if not rev else Vector2(1150,400)
			var b:=Vector2(1150,400) if not rev else Vector2(170,400)
			Art.draw_fx(self,308,isolated,a,b,0.52,18,p,a.direction_to(b))
			return
		for i in range(3):
			for j in range(4):
				var phases:=["cast","flight","hit","recovery"]
				var phase:String=phases[j]
				var id:int=IDS[i]
				var b:=Vector2(220+j*330,201+i*270)
				var a:=b-Vector2(215,0) if phase=="flight" else b-Vector2(75,0)
				if phase=="cast":a=b
				Art.draw_fx(self,id,phase,a,b,0.37,18,p,Vector2.RIGHT)
				n+=1
				draw_string(ThemeDB.fallback_font,Vector2(12+j*330,260+i*270),str(id)+" "+phase,HORIZONTAL_ALIGNMENT_LEFT,-1,14,Color.WHITE)
func ck(ok:bool,desc:String)->void:
	checks+=1
	if not ok:failed+=1;push_error(desc)
func _initialize()->void:call_deferred("run")
func count_changed(im:Image,r:Rect2i,bg:Color,step_:int=2)->int:
	var n:=0
	for x in range(r.position.x,r.end.x,step_):
		for y in range(r.position.y,r.end.y,step_):
			var c:=im.get_pixel(x,y)
			if absf(c.r-bg.r)+absf(c.g-bg.g)+absf(c.b-bg.b)>.11:n+=1
	return n
func run()->void:
	var atlas:=Art.ATLAS.get_image()
	ck(atlas.get_size()==Vector2i(512,384),"512x384 alpha atlas")
	for j in range(12):
		var rect:=atlas.get_region(Rect2i(j%4*128,floori(j/4.0)*128,128,128)).get_used_rect()
		ck(rect.size.x>=36 and rect.size.y>=24,"unique motif "+str(j))
		ck(rect.position.x>=1 and rect.position.y>=1 and rect.end.x<128 and rect.end.y<128,"motif padding "+str(j))
	var panel:=StageGrid.new()
	root.content_scale_size=Vector2i(1320,810);root.size=Vector2i(1320,810)
	panel.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST;root.add_child(panel)
	for p in [0.0,0.08,.23,.41,.69,.9,1.0]:
		panel.p=p;panel.queue_redraw()
		await process_frame;await process_frame
	ck(panel.n>=84,"84 phase calls")
	if DisplayServer.get_name()!="headless":
		panel.p=.34;panel.queue_redraw();await RenderingServer.frame_post_draw
		var im:=root.get_texture().get_image()
		var bg:=im.get_pixel(0,0)
		for i in range(3):
			for j in range(4):
				var r:=Rect2i(j*330+13,270*i+3,300,249)
				ck(count_changed(im,r,bg)>=10,"visible "+str(i)+" "+str(j))
		var args:=OS.get_cmdline_user_args()
		if args.size()>0:ck(im.save_png(args[0])==OK,"pose sheet saved")
		for flip in [false,true]:
			panel.rev=flip;panel.isolated="clash";panel.queue_redraw();await RenderingServer.frame_post_draw
			im=root.get_texture().get_image()
			for x in [210,350,480,660,830,995,1110]:
				ck(count_changed(im,Rect2i(x-8,360,16,80),bg,2)>120,"stream continuity "+str(flip)+" "+str(x))
		panel.isolated="miss";panel.queue_redraw();await RenderingServer.frame_post_draw
		im=root.get_texture().get_image()
		ck(count_changed(im,Rect2i(240,300,840,200),bg)==0,"no stream during miss")
	print("STARTER_ULTIMATE_ART checks=",checks," failed=",failed," draws=",panel.n)
	quit(1 if failed else 0)
