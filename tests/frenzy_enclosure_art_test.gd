extends SceneTree
const Art=preload("res://scenes/playtest/frenzy_enclosure_art.gd")
const BG=Color("#315964")
const CASES:=[["sigil",0.84],["rise",0.44],["closed",0.64],["whip",0.42],["whip",0.63],["whip",0.85],["block",0.22],["clash",0.39],["hit",0.62],["dissolve",0.35],["dissolve",0.75],["miss",0.62]]
var checks:=0
var failed:=0
class Sheet extends Node2D:
	var stage_age:=33
	var drawn:=0
	var isolated:=""
	var isolated_p:=0.5
	func _draw()->void:
		draw_rect(Rect2(0,0,1320,960),BG)
		if isolated!="":
			var o:=Vector2(660,530)
			var rim:=PackedVector2Array()
			for j in range(24):
				var a:=TAU*j/24
				rim.append(o+Vector2(cos(a)*126,sin(a)*51)+Vector2(sin(a)*12,0))
			Art.draw_fx(self,338,isolated,o,o,0.51,stage_age,isolated_p,Vector2.RIGHT,rim)
			return
		for j in range(CASES.size()):
			var ph:String=CASES[j][0]
			var p:float=CASES[j][1]
			var o:=Vector2(165+j%4*330,197+floori(j/4.0)*320)
			var rim:=PackedVector2Array()
			for k in range(24):
				var a:=TAU*k/24
				rim.append(o+Vector2(cos(a)*71,sin(a)*36))
			var from:=o-Vector2(95,0) if ph=="sigil" else o
			var to:=o
			if ph=="block":to=o+Vector2(59,0)
			if ph=="clash":from=o-Vector2(76,0)
			Art.draw_fx(self,338,ph,from,to,.41,stage_age,p,Vector2.RIGHT,rim)
			draw_string(ThemeDB.fallback_font,Vector2(j%4*330+9,floori(j/4.0)*320+306),ph+" "+str(p),HORIZONTAL_ALIGNMENT_LEFT,-1,15,Color.WHITE)
			drawn+=1
func ck(ok:bool,tag:String)->void:
	checks+=1
	if not ok:failed+=1;push_error(tag)
func _initialize()->void:call_deferred("run")
func count_changed(im:Image,r:Rect2i,bg:Color,step_:int=2)->int:
	var n:=0
	for x in range(r.position.x,r.end.x,step_):
		for y in range(r.position.y,r.end.y,step_):
			var c:=im.get_pixel(x,y)
			if absf(c.r-bg.r)+absf(c.g-bg.g)+absf(c.b-bg.b)>.11:n+=1
	return n
func run()->void:
	ck(Art.BARK.get_image().get_size()==Vector2i(128,256),"detailed bark texture")
	var atlas:=Art.ATLAS.get_image()
	ck(atlas.get_size()==Vector2i(288,192),"six debris motifs")
	for j in range(6):
		var r:=atlas.get_region(Rect2i(j%3*96,floori(j/3.0)*96,96,96)).get_used_rect()
		ck(r.size.x>=20 and r.size.y>=20,"motif "+str(j))
	var sheet:=Sheet.new()
	root.content_scale_size=Vector2i(1320,960);root.size=Vector2i(1320,960)
	root.add_child(sheet);sheet.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	for tick in [0,11,27,38,54,72,93]:
		sheet.stage_age=tick;sheet.queue_redraw();await process_frame;await process_frame
	ck(sheet.drawn>=84,"84 phase calls")
	if DisplayServer.get_name()!="headless":
		sheet.queue_redraw();await RenderingServer.frame_post_draw
		var img:=root.get_texture().get_image()
		var bg:=img.get_pixel(0,0)
		for j in range(CASES.size()):
			var r:=Rect2i(j%4*330+8,floori(j/4.0)*320+8,314,284)
			ck(count_changed(img,r,bg)>=5,"phase visible "+str(j))
		var args:=OS.get_cmdline_user_args()
		if args.size()>0:ck(img.save_png(args[0])==OK,"pose sheet")
		sheet.isolated="closed";sheet.queue_redraw();await RenderingServer.frame_post_draw
		img=root.get_texture().get_image()
		var o:=Vector2(660,530)
		for j in range(24):
			var a:=TAU*j/24
			var q:=Vector2i(o+Vector2(cos(a)*126,sin(a)*51)+Vector2(sin(a)*12,0))
			ck(count_changed(img,Rect2i(q-Vector2i(5,5),Vector2i(10,10)),bg,1)>8,"tree root follows actual rim "+str(j))
		var closed:=img.get_data()
		sheet.isolated="whip";sheet.isolated_p=.42;sheet.queue_redraw();await RenderingServer.frame_post_draw
		img=root.get_texture().get_image()
		ck(closed!=img.get_data(),"backswing real geometry changes")
		var back:=img.get_data()
		sheet.isolated_p=.85;sheet.queue_redraw();await RenderingServer.frame_post_draw
		ck(back!=root.get_texture().get_image().get_data(),"distinct inward strike deformation")
		sheet.isolated="dissolve";sheet.isolated_p=.92;sheet.queue_redraw();await RenderingServer.frame_post_draw
		img=root.get_texture().get_image()
		ck(closed!=img.get_data(),"progressive shatter altered geometry")
	print("FRENZY_ENCLOSURE_ART checks=",checks," failed=",failed," draw_calls=",sheet.drawn)
	quit(1 if failed else 0)
