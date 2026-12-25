extends SceneTree
const Art=preload("res://scenes/playtest/blast_burn_field_art.gd")
const FLOOR:=Rect2(Vector2(122,140),Vector2(1556,920))
const CASTER:=Vector2(505,630)
const BG=Color("#162936")
const GROUND=Color("#315964")
var checks:=0
var failed:=0
class FireTestView extends RefCounted:
	func screen_point(p:Vector2,lift:float=0)->Vector2:return Vector2(95+p.x*.45,165+p.y*.255-lift*.44)
	func screen_scale(_p:Vector2)->float:return .45
class GroundPlane extends Node2D:
	var view:=FireTestView.new()
	var phase:="charge"
	var p:=.80
	var age:=55
	var count:=0
	func _draw()->void:
		draw_rect(Rect2(0,0,1000,620),BG)
		draw_set_transform_matrix(Transform2D(Vector2(.45,0),Vector2(0,.255),Vector2(95,165)))
		draw_rect(FLOOR,GROUND)
		for x in range(180,1670,100):draw_line(Vector2(x,140),Vector2(x,1060),Color("#3d646f"),2)
		for y in range(200,1060,100):draw_line(Vector2(122,y),Vector2(1678,y),Color("#3d646f"),2)
		for i in range(5):
			for j in range(5):
				var q:=CASTER+Vector2(i-2,j-2)*17
				draw_rect(Rect2(q,Vector2(17,17)),Color("#d5d4a3") if (i+j)%2==0 else Color("#405a60"))
		Art.draw_ground(self,FLOOR,CASTER,phase,age,p)
		draw_set_transform(Vector2.ZERO);count+=1
class AirPlane extends Node2D:
	var view:=FireTestView.new()
	var phase:="charge"
	var p:=.8
	var age:=55
	var count:=0
	var enabled:=true
	func _draw()->void:
		if enabled:Art.draw_air(self,view,FLOOR,CASTER,phase,age,p)
		count+=1
func ck(ok:bool,tag:String)->void:
	checks+=1
	if not ok:failed+=1;push_error(tag)
func _initialize()->void:call_deferred("run")
func changed(a:Image,b:Image,r:Rect2i,cut:float=.08)->int:
	var n:=0
	for x in range(r.position.x,r.end.x,2):
		for y in range(r.position.y,r.end.y,2):
			var c:=a.get_pixel(x,y);var d:=b.get_pixel(x,y)
			if absf(c.r-d.r)+absf(c.g-d.g)+absf(c.b-d.b)>cut:n+=1
	return n
func hot(im:Image,r:Rect2i)->int:
	var n:=0
	for x in range(r.position.x,r.end.x,2):
		for y in range(r.position.y,r.end.y,2):
			var p:=im.get_pixel(x,y)
			if p.r>.45 and p.r>p.g*1.20 and p.r>p.b*1.25:n+=1
	return n
func run()->void:
	var sites:=Art.emission_positions(FLOOR)
	var cracks:=Art.fracture_count(FLOOR)
	ck(cracks>=75,"interconnected fracture network")
	ck(sites.size()>=20,"distributed emitters")
	var quads:=[0,0,0,0]
	for q in sites:
		ck(FLOOR.has_point(q),"source within field")
		quads[int(q.x>FLOOR.get_center().x)+2*int(q.y>FLOOR.get_center().y)]+=1
	for i in range(4):ck(quads[i]>=4,"broad field distribution "+str(i))
	ck(Art.warm_light("eruption",.35)>.8 and Art.warm_light("collapse",.95)<.1,"lighting settles")
	var g:=GroundPlane.new();var h:=ColorRect.new();h.z_index=1
	var a:=AirPlane.new();a.z_index=2
	root.size=Vector2i(1000,620)
	root.add_child(g);root.add_child(h);root.add_child(a)
	for phase in ["charge","fracture","eruption","collapse","recovery"]:
		g.phase=phase;a.phase=phase
		for p in [.02,.21,.47,.73,.98]:
			g.p=p;a.p=p;g.age+=9;a.age=g.age
			g.queue_redraw();a.queue_redraw();Art.update_heat(h,g.view,CASTER,0,phase,g.age,p)
			await process_frame;await process_frame
	ck(g.count>=25 and a.count>=25,"continuous phase rendering")
	if DisplayServer.get_name()!="headless":
		var args:=OS.get_cmdline_user_args()
		var folder:="" if args.is_empty() else args[0]
		var frame_set:=[["charge",.91,67],["fracture",.92,109],["eruption",.37,136],["eruption",.62,153],["collapse",.42,205],["collapse",.84,233]]
		var frames:Array[Image]=[]
		for i in range(frame_set.size()):
			g.phase=frame_set[i][0];g.p=frame_set[i][1];g.age=frame_set[i][2]
			a.phase=g.phase;a.p=g.p;a.age=g.age
			Art.update_heat(h,g.view,CASTER,0,g.phase,g.age,g.p)
			g.queue_redraw();a.queue_redraw();await RenderingServer.frame_post_draw
			var im:=root.get_texture().get_image();frames.append(im)
			if folder!="":ck(im.save_png(folder+"/phase-"+str(i)+".png")==OK,"saved phase "+str(i))
		var box:=Rect2i(150,48,680,400)
		for i in range(4):
			var r:=Rect2i(box.position+Vector2i(i%2*340,floori(i/2.0)*200),Vector2i(340,200))
			ck(hot(frames[2],r)>150,"flames visible quadrant "+str(i))
		ck(changed(frames[2],frames[3],box)>1000,"flame silhouette changes over time")
		ck(hot(frames[5],box)<hot(frames[2],box)*.45,"cooling reduces upper flames")
		# Same scene with only native framebuffer shader toggled: no heat sprite.
		g.phase="charge";g.p=.99;g.age=66;a.enabled=false;a.queue_redraw();g.queue_redraw();h.hide()
		await RenderingServer.frame_post_draw
		var clean:=root.get_texture().get_image()
		Art.update_heat(h,g.view,CASTER,0,"charge",66,.99)
		await RenderingServer.frame_post_draw
		var warped:=root.get_texture().get_image()
		var rr:=Rect2i(Vector2i(h.position),Vector2i(h.size))
		ck(changed(clean,warped,rr,.12)>40,"actual framebuffer displaced")
		ck(changed(clean,warped,Rect2i(0,0,100,100),.12)==0,"distortion local")
		if folder!="":
			ck(clean.save_png(folder+"/heat-before.png")==OK,"clean heat view")
			ck(warped.save_png(folder+"/heat-after.png")==OK,"warped heat view")
	print("BLAST_BURN_FIELD_ART checks=",checks," failed=",failed," cracks=",cracks," emitters=",sites.size()," quadrants=",quads," draws=",g.count,"/",a.count)
	quit(1 if failed else 0)
