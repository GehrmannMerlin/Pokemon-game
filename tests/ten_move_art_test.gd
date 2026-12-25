extends SceneTree

const FILE := "res://scenes/playtest/ten_move_art.gd"
const IDS := [231,442,359,276,224,533,229,369,282,420]
var checks := 0
var failures := 0

class Board extends Node2D:
	var art
	var tick := 0
	var demo := ""
	func _draw() -> void:
		draw_rect(Rect2(0,0,1000,620),Color("#182237"))
		for i in range(10):
			var id:int=IDS[i]
			var center:=Vector2(100+(i%5)*198,152+int(i/5)*305)
			var d:=Vector2(1.0,-0.17).normalized()
			var sc:=0.84
			var path:=PackedVector2Array([center-Vector2(65,8),center-Vector2(33,18),center])
			var outline:=PackedVector2Array()
			for j in range(48):outline.append(center+Vector2.from_angle(j*TAU/48)*Vector2(87,36))
			var ctx:={"outline":outline,"center_ground":center,"sword_phase":"swing","airborne":false,"removed":["leech_seed","bind","spikes"]}
			var phase:String = "area" if id==533 else ("flight" if id==420 else "rush")
			if not demo.is_empty():phase=demo
			art.draw_fx(self,id,phase,center-Vector2(42,0),center,sc,tick,0.52,d,path,ctx)
			draw_string(ThemeDB.fallback_font,center+Vector2(-45,90),str(id)+" / "+phase,HORIZONTAL_ALIGNMENT_LEFT,-1,15,Color.WHITE)

func _initialize() -> void:
	call_deferred("_run")
func check(ok:bool,why:String) -> void:
	checks+=1
	if not ok:failures+=1;push_error(why)
func _run() -> void:
	check(ResourceLoader.exists(FILE),"No ten-move art class.")
	if failures>0:quit(1);return
	var art=load(FILE)
	check(art!=null and art.can_instantiate(),"Art class invalid.")
	if failures>0:quit(1);return
	var b:=Board.new();b.art=art
	var stage:=SubViewport.new();stage.size=Vector2i(1000,620);stage.render_target_update_mode=SubViewport.UPDATE_ALWAYS;root.add_child(stage);stage.add_child(b)
	for phase in ["","cast","hit","miss","return","drop","cleanse","drop_def","stagger","clash"]:
		b.demo=phase;b.tick=15;b.queue_redraw();await process_frame;await process_frame
		if phase=="" or phase=="hit":
			await RenderingServer.frame_post_draw
			var im:=stage.get_texture().get_image()
			check(im!=null and not im.is_empty(),"Drawing returned empty.")
			if im!=null and not im.is_empty():
				var out:=OS.get_environment("TEN_ART_QA")
				if not out.is_empty():im.save_png(out+"/ten_art_"+("travel" if phase=="" else phase)+".png")
				for i in range(10):
					var at:=Vector2i(100+(i%5)*198,152+int(i/5)*305)
					var painted:=0
					for y in range(at.y-89,at.y+73,3):
						for x in range(at.x-93,at.x+94,3):
							var c:=im.get_pixel(x,y)
							if maxf(c.r,maxf(c.g,c.b))>0.42:painted+=1
					check(painted>1,"No visible phase "+phase+" #"+str(IDS[i]))
	print("TEN ART QA: ",checks," checks / ",failures," failures")
	quit(0 if failures==0 else 1)
