extends SceneTree
const Art=preload("res://scenes/playtest/followup_move_art.gd")
const IDS=[22,202,73,452,83,250]
var failed:=0
var checks:=0
class Sheet extends Node2D:
	var phase:=0.5
	var count:=0
	var only_return:=0
	var test_ooze:=false
	func _draw()->void:
		if only_return!=0:
			Art.draw_fx(self,only_return,"ooze" if test_ooze else "drain",Vector2(128,124),Vector2(630,222),0.45,16,0.54,Vector2.RIGHT)
			return
		for i in range(6):
			var y:=88.0+144*i
			var id:int=IDS[i]
			var q:=Vector2(72,y)
			var mid:=Vector2(329,y)
			var hit:=Vector2(600,y)
			var follow:=Vector2(842,y)
			var v:=Vector2.RIGHT
			var path:=PackedVector2Array()
			for j in range(14):path.append(Vector2(206+j*9.5,y-12*sin(j*PI/13)))
			draw_rect(Rect2(0,16+144*i,940,142),[Color("#343e38"),Color("#383c31"),Color("#3d4033"),Color("#483c34"),Color("#493a36"),Color("#344150")][i])
			Art.draw_fx(self,id,"cast",q,mid,0.36,18,phase,v)
			Art.draw_fx(self,id,"dash" if id in [22,452] else "flight",mid-Vector2(126,0),mid,0.36,20,phase,v,path)
			Art.draw_fx(self,id,"hit",hit-Vector2(68,0),hit,0.36,11,phase,v)
			var state:String={22:"miss",452:"recoil",202:"drain",73:"idle",83:"idle",250:"idle"}[id]
			if state=="drain":Art.draw_fx(self,id,state,follow+Vector2(41,-12),follow-Vector2(72,1),0.36,22,phase,v)
			else:Art.draw_fx(self,id,state,follow,follow,0.36,22,phase,v)
			count+=4
func _initialize()->void:call_deferred("run")
func ck(ok:bool,tag:String)->void:
	checks+=1
	if not ok:
		push_error(tag);failed+=1
func run()->void:
	var img:=Art.ATLAS.get_image()
	ck(img.get_size()==Vector2i(384,192),"atlas dimensions")
	for j in range(8):
		var cell:=img.get_region(Rect2i(96*(j%4),96*floori(j/4.0),96,96))
		var bounds:=cell.get_used_rect()
		ck(bounds.size.x>=37 and bounds.size.y>=40,"empty motif %d"%j)
		ck(bounds.position.x>=2 and bounds.position.y>=2 and bounds.end.x<=94 and bounds.end.y<=94,"atlas bleed %d"%j)
	var sheet:=Sheet.new()
	root.content_scale_size=Vector2i(940,886);root.size=Vector2i(940,886)
	sheet.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	root.add_child(sheet)
	for p in [0.0,0.06,0.28,0.51,0.72,0.95,1.0]:
		sheet.phase=p;sheet.queue_redraw()
		await process_frame
		await process_frame
	ck(sheet.count>=24,"phase dispatch")
	var args:=OS.get_cmdline_user_args()
	if DisplayServer.get_name()!="headless":
		if args.size()>=2 and args[0]=="--sheet":
			sheet.phase=0.39;sheet.queue_redraw()
			await RenderingServer.frame_post_draw
			ck(root.get_texture().get_image().save_png(args[1])==OK,"sheet write")
		# No code merely sharing colours can pass these image equality checks.
		# Equal geometry for 73/202, but visibly different in the retaliation case.
		sheet.only_return=73;sheet.queue_redraw()
		await RenderingServer.frame_post_draw
		var normal:=root.get_texture().get_image().get_data()
		sheet.only_return=202;sheet.queue_redraw()
		await RenderingServer.frame_post_draw
		var second:=root.get_texture().get_image().get_data()
		ck(normal==second,"the Leech Seed and Giga Drain returns must be identical")
		sheet.test_ooze=true;sheet.queue_redraw()
		await RenderingServer.frame_post_draw
		var ooze:=root.get_texture().get_image().get_data()
		ck(normal!=ooze,"Liquid Ooze must be visibly distinct")
	print("FOLLOWUP_ART_TEST checks=",checks," failed=",failed," draws=",sheet.count)
	quit(1 if failed else 0)
