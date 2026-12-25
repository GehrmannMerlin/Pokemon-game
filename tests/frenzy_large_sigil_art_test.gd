extends SceneTree
const Art=preload("res://scenes/playtest/frenzy_large_sigil_art.gd")
const Arena=preload("res://scenes/playtest/arena_art.gd")
const FLOOR:=Arena.FLOOR
const CAST:=Vector2(520,600)
const TARGET:=Vector2(1280,600)
const GROUND:=Color("#315964")
const OUTSIDE:=Color("#152331")
var checks:=0
var failed:=0
class GroundSheet extends Node2D:
	var phase:=.85
	var drawn:=0
	var center_a:=CAST
	var center_b:=TARGET
	func _draw()->void:
		draw_rect(Rect2(0,0,1800,1200),OUTSIDE)
		draw_rect(FLOOR,GROUND)
		Art.draw_large_sigils(self,null,center_a,center_b,FLOOR,19,phase,1)
		drawn+=1
func ck(ok:bool,tag:String)->void:
	checks+=1
	if not ok:failed+=1;push_error(tag)
func _initialize()->void:call_deferred("run")
## Independent grid sampling of each world-space disk∩floor. Deliberately
## doesn't reuse production midpoint chord integration.
func sampled(center:Vector2,radius:float)->float:
	var n:=0
	const NX:=121
	const NY:=81
	for y in range(NY):
		for x in range(NX):
			var q:=FLOOR.position+Vector2((x+.5)/NX,(y+.5)/NY)*FLOOR.size
			if q.distance_squared_to(center)<=radius*radius:n+=1
	return float(n)/(NX*NY)
func changed(im:Image,region:Rect2i,bg:Color)->int:
	var n:=0
	for x in range(region.position.x,region.end.x,2):
		for y in range(region.position.y,region.end.y,2):
			var c:=im.get_pixel(x,y)
			if absf(c.r-bg.r)+absf(c.g-bg.g)+absf(c.b-bg.b)>.10:n+=1
	return n
func run()->void:
	ck(FLOOR.size==Vector2(1556,920),"actual playable floor")
	var min_percent:=1.0
	var max_percent:=0.0
	var min_r:=INF
	var max_r:=0.0
	for y in range(7):
		for x in range(9):
			var p:=FLOOR.position+Vector2(x/8.,y/6.)*FLOOR.size
			var r:=Art.radius_for_floor(p,FLOOR)
			var f:=sampled(p,r)
			min_percent=minf(f,min_percent);max_percent=maxf(f,max_percent)
			min_r=minf(r,min_r);max_r=maxf(r,max_r)
			ck(f>=1./3.,"at least one-third visible floor "+str(p))
			ck(f<=.38,"area not oversaturated "+str(p))
	for p in [CAST,TARGET]:
		var r:=Art.radius_for_floor(p,FLOOR)
		var q:=sampled(p,r)
		ck(q>=1./3.,"requested game capture center "+str(p))
		print("SIGIL_CENTER center=",p," radius=",r," clipped_area=",q)
	var sheet:=GroundSheet.new()
	# Simulated renderer ground layer delivers world-plane coordinates as is.
	# Native capture later uses the authentic plane and camera, not this QA.
	root.content_scale_size=Vector2i(1800,1200);root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS;root.size=Vector2i(1260,840)
	root.add_child(sheet)
	for p in [0.0,.2,.5,.85,1.0]:
		sheet.phase=p;sheet.queue_redraw();await process_frame;await process_frame
	ck(sheet.drawn>=5,"five startup stages")
	if DisplayServer.get_name()!="headless":
		sheet.phase=.9;sheet.queue_redraw();await RenderingServer.frame_post_draw
		var image:=root.get_texture().get_image()
		var factor:float=float(image.get_width())/1800.
		var ground_bg:=image.get_pixel(roundi(900*factor),roundi(360*factor))
		for p in [CAST,TARGET]:
			var center_screen:=Vector2i(p*factor)
			ck(changed(image,Rect2i(center_screen-Vector2i(68,68),Vector2i(136,136)),ground_bg)>35,"seal center rendered "+str(p))
		var args:=OS.get_cmdline_user_args()
		if args.size()>0:ck(image.save_png(args[0])==OK,"internal ground QA sheet")
		# At corners each complete seal still spans one-third usable arena;
		# intentionally clipped geometry never paints the spectator stands.
		sheet.center_a=FLOOR.position+Vector2(12,12)
		sheet.center_b=FLOOR.end-Vector2(12,12)
		sheet.queue_redraw();await RenderingServer.frame_post_draw
		image=root.get_texture().get_image()
		var outside_bg:=image.get_pixel(0,0)
		var width:=image.get_width();var height:=image.get_height()
		var left:=floori(FLOOR.position.x*factor)
		var right:=ceili(FLOOR.end.x*factor)
		var top:=floori(FLOOR.position.y*factor)
		var bottom:=ceili(FLOOR.end.y*factor)
		ck(changed(image,Rect2i(0,0,width,maxi(1,top-5)),outside_bg)==0,"no paint beyond top edge")
		ck(changed(image,Rect2i(0,0,maxi(1,left-5),height),outside_bg)==0,"no paint beyond left edge")
		ck(changed(image,Rect2i(right+5,0,maxi(1,width-right-5),height),outside_bg)==0,"no paint beyond right edge")
		ck(changed(image,Rect2i(0,bottom+5,width,maxi(1,height-bottom-5)),outside_bg)==0,"no paint beyond bottom edge")
		if args.size()>1:ck(image.save_png(args[1])==OK,"corner QA sheet")
	print("FRENZY_LARGE_SIGIL checks=",checks," failed=",failed," visible_share_min=",min_percent," max=",max_percent," radius_range=",min_r,"..",max_r," draws=",sheet.drawn)
	quit(1 if failed else 0)
