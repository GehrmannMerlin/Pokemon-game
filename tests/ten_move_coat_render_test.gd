extends SceneTree
## X11 visual acceptance using actual battle atlas cells, never a recoloured test silhouette.
const Coat=preload("res://scenes/playtest/ten_actor_finish.gd")
const CASES=[
	[4,231,"res://assets/pokemon/sprites/0004-walk-8dir.png"],
	[389,442,"res://assets/pokemon/sprites/starters/0389/combat-walk.png"],
	[503,224,"res://assets/pokemon/sprites/starters/0503/combat-walk.png"],
	[7,229,"res://assets/pokemon/sprites/0007-walk-8dir.png"]]
class Actor extends Node:
	var visible:=true;var frame:=AtlasTexture.new();var visual:=Sprite2D.new()
	var facing:=Vector2.RIGHT;var species:Dictionary
class Stage extends Node3D:
	var proxies:Dictionary
	func sprite_for(f):return proxies[f]
var faults:Array[String]=[]
func _initialize()->void:call_deferred("_go")
func _check(ok:bool,why:String)->void:
	if not ok:faults.append(why);push_error(why)
func _go():
	var stage:=SubViewport.new();stage.size=Vector2i(860,250);stage.render_target_update_mode=SubViewport.UPDATE_ALWAYS;stage.transparent_bg=true;stage.own_world_3d=true;root.add_child(stage)
	var w:=Stage.new();stage.add_child(w)
	var cam:=Camera3D.new();cam.projection=Camera3D.PROJECTION_ORTHOGONAL;cam.size=125.;cam.near=.1;cam.far=500.;cam.position=Vector3(0,34,100);w.add_child(cam);cam.current=true
	var actors:Array=[]
	for j in CASES.size():
		var entry:Array=CASES[j];var f:=Actor.new();f.species={"id":entry[0]};w.add_child(f);f.add_child(f.visual);f.visual.hide()
		f.frame.atlas=load(entry[2]);_check(f.frame.atlas!=null,"Missing "+entry[2])
		if not f.frame.atlas:continue
		f.frame.region=Rect2(128,6*128,128,128)
		var sp:=Sprite3D.new();sp.pixel_size=1.0;sp.centered=false;sp.offset=Vector2(-64,83-128);sp.texture=f.frame;sp.shaded=false;sp.texture_filter=BaseMaterial3D.TEXTURE_FILTER_NEAREST;sp.position.x=(j-1.5)*102.;w.add_child(sp);w.proxies[f]=sp;actors.append(f)
		Coat.sync_actor(w,f,entry[1],7,1)
		var mat:ShaderMaterial=sp.material_override;_check(mat!=null,"No finish for "+str(entry[0]))
		if mat:mat.set_shader_parameter("strength",0.0)
	await process_frame;await RenderingServer.frame_post_draw
	var before:=stage.get_texture().get_image();var dir:=OS.get_environment("TEN_ART_QA")
	if not dir.is_empty():before.save_png(dir+"/ten_body_before.png")
	for j in actors.size():Coat.sync_actor(w,actors[j],CASES[j][1],7,1)
	await process_frame;await RenderingServer.frame_post_draw
	var after:=stage.get_texture().get_image()
	if not dir.is_empty():after.save_png(dir+"/ten_body_coating.png")
	for j in actors.size():
		var changed:=0;var opaque:=0;var holes:=0;var fire_changed:=0;var real_flame_pixels:=0
		var x0:=int((j+.5)*204+22)
		for y in range(1,stage.size.y-1):
			for x in range(maxi(0,x0-101),mini(stage.size.x,x0+100)):
				var a:=before.get_pixel(x,y);var b:=after.get_pixel(x,y)
				if (a.a>.5)!=(b.a>.5):holes+=1
				if a.a<=.5:continue
				opaque+=1
				if absf(a.r-b.r)+absf(a.g-b.g)+absf(a.b-b.b)>.18:changed+=1
				# Flame focus, not every yellow belly pixel; the source-side tip is at the rear.
				if j==0 and x<x0-16 and a.r>.9 and a.g>.8 and a.b<.2:
					real_flame_pixels+=1
					if absf(a.r-b.r)+absf(a.g-b.g)+absf(a.b-b.b)>.18:fire_changed+=1
		_check(opaque>80 and changed>8,"No visible material/spin for "+str(CASES[j][0]))
		if j<3:_check(holes==0 and float(changed)/maxi(1,opaque)<.42,"Rogue full-sprite paint for "+str(CASES[j][0]))
		if j==0:_check(real_flame_pixels>0 and fire_changed==0,"Charmander flame changed: "+str(fire_changed)+"/"+str(real_flame_pixels))
		print("COAT ",CASES[j][0]," / ",CASES[j][1]," changed=",changed," / ",opaque," silhouette delta=",holes," flame=",fire_changed,"/",real_flame_pixels)
		Coat.sync_actor(w,actors[j],0,8,0);_check(w.sprite_for(actors[j]).material_override==null,"Finish leaked.")
	print("COAT RENDER FAILURES: ",faults.size());quit(0 if faults.is_empty() else 1)
