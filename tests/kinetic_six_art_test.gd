extends SceneTree
const Art=preload("res://scenes/playtest/kinetic_six_move_art.gd")
const IDS:=[834,425,252,315,80,68]
const MODES:=[["cast","dash","hit","recoil","miss"],["cast","flight","hit","retract","miss"],["cast","warp_out","hit","warp_in","miss"],["cast","flight","hit","clash","debuff"],["cast","dash","hit_2","final","confusion"],["cast","dash","hit","mark","miss"]]
const BG=Color("#315964")
var checks:=0
var failed:=0
class ArtSheet extends Node2D:
	var p:=0.34
	var painted:=0
	func _draw()->void:
		draw_rect(Rect2(0,0,1120,960),BG)
		for i in range(6):
			for j in range(5):
				var id:int=IDS[i]
				var ph:String=MODES[i][j]
				var q:=Vector2(112+j*224,80+i*160)
				var v:=Vector2.RIGHT
				var a:=q-Vector2(98,0)
				if ph=="cast" or ph=="warp_out":a=q
				if id==68 and ph=="cast":a=q-Vector2(88,0)
				var hist:=PackedVector2Array()
				for k in range(17):hist.append(q+Vector2((k-16)*6.5,14*sin(PI*k/16)))
				Art.draw_fx(self,id,ph,a,q,0.41,14,p,v,hist)
				painted+=1
		for i in range(6):
			for j in range(5):
				var label:String=str(IDS[i])+" "+str(MODES[i][j])
				draw_string(ThemeDB.fallback_font,Vector2(8+j*224,155+i*160),label,HORIZONTAL_ALIGNMENT_LEFT,-1,12,Color.WHITE)
func check(ok:bool,tag:String)->void:
	checks+=1
	if not ok:
		failed+=1;push_error(tag)
func _initialize()->void:call_deferred("run")
func run()->void:
	var atlas:=Art.ATLAS.get_image()
	check(atlas.get_size()==Vector2i(384,288),"384x288 atlas")
	for j in range(12):
		var rect:=atlas.get_region(Rect2i(j%4*96,floori(j/4.0)*96,96,96)).get_used_rect()
		check(rect.size.x>=25 and rect.size.y>=25,"nonempty motif "+str(j))
		check(rect.position.x>=2 and rect.position.y>=2 and rect.end.x<=95 and rect.end.y<=95,"padded motif "+str(j))
	var sheet:=ArtSheet.new()
	root.content_scale_size=Vector2i(1120,960);root.size=Vector2i(1120,960)
	sheet.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	root.add_child(sheet)
	for p in [0.0,0.05,0.23,0.45,0.71,0.92,1.0]:
		sheet.p=p;sheet.queue_redraw();await process_frame;await process_frame
	check(sheet.painted>=210,"all six moves at seven intervals")
	if DisplayServer.get_name()!="headless":
		sheet.p=0.34;sheet.queue_redraw();await RenderingServer.frame_post_draw
		var img:=root.get_texture().get_image()
		var bg:=img.get_pixel(0,0)
		for i in range(6):
			for j in range(5):
				var d:=0
				var box:=Rect2i(112+j*224-98,80+i*160-70,205,126)
				for x in range(box.position.x,box.end.x,2):
					for y in range(box.position.y,box.end.y,2):
						var p:=img.get_pixel(x,y)
						if absf(p.r-bg.r)+absf(p.g-bg.g)+absf(p.b-bg.b)>0.10:d+=1
				check(d>=5,"draw phase "+str(IDS[i])+" "+MODES[i][j])
		var args:=OS.get_cmdline_user_args()
		if args.size()>0:check(img.save_png(args[0])==OK,"save internal pose sheet")
	print("KINETIC_ART checks=",checks," failed=",failed," draw_phase_calls=",sheet.painted)
	quit(1 if failed else 0)
