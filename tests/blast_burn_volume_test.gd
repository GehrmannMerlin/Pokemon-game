extends SceneTree
const Volume=preload("res://scenes/playtest/blast_burn_volume.gd")
const FLOOR:=Rect2(Vector2(122,140),Vector2(1556,920))
var checks:=0
var failed:=0
func ck(ok:bool,n:String)->void:
	checks+=1
	if not ok:failed+=1;push_error(n)
func _initialize()->void:call_deferred("run")
func slab(parent:Node3D,pos:Vector3,size:Vector3,col:Color)->void:
	var node:=MeshInstance3D.new();var mesh:=BoxMesh.new();mesh.size=size;node.mesh=mesh
	var mat:=StandardMaterial3D.new();mat.albedo_color=col;mat.roughness=.9;node.material_override=mat
	node.position=pos;parent.add_child(node)
func changed(a:Image,b:Image)->int:
	var n:=0
	for y in range(40,a.get_height()-35,2):
		for x in range(40,a.get_width()-40,2):
			var p:=a.get_pixel(x,y);var q:=b.get_pixel(x,y)
			if absf(p.r-q.r)+absf(p.g-q.g)+absf(p.b-q.b)>.14:n+=1
	return n
func run()->void:
	root.size=Vector2i(1000,640)
	var world:=Node3D.new();root.add_child(world)
	var camera:=Camera3D.new();camera.fov=46;camera.near=4;camera.far=8500
	world.add_child(camera);camera.position=Vector3(900,1710,2330);camera.look_at(Vector3(900,0,600));camera.current=true
	var env:=WorldEnvironment.new();env.environment=Environment.new();env.environment.background_mode=Environment.BG_COLOR;env.environment.background_color=Color("#152332")
	env.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;env.environment.ambient_light_color=Color("#b8bac1");env.environment.ambient_light_energy=.65
	world.add_child(env)
	var lamp:=DirectionalLight3D.new();lamp.rotation_degrees=Vector3(-45,-30,0);lamp.light_color=Color("#ffe0b3");lamp.light_energy=1.1;world.add_child(lamp)
	slab(world,Vector3(900,-8,600),Vector3(1556,15,920),Color("#456978"))
	slab(world,Vector3(525,30,630),Vector3(50,60,48),Color("#e1ddd2"))
	slab(world,Vector3(1260,42,600),Vector3(57,84,55),Color("#497452"))
	var fx:=Volume.new();world.add_child(fx)
	var pts:=fx.column_points(FLOOR)
	ck(pts.size()>=10,"distributed native volumes")
	var quad:=[0,0,0,0]
	for point in pts:
		ck(FLOOR.has_point(point),"native column within field")
		quad[int(point.x>900)+2*int(point.y>600)]+=1
	for i in range(4):ck(quad[i]>=2,"column quadrant "+str(i))
	for phase in ["eruption","collapse"]:
		for p in [.02,.42,.8,.98]:
			fx.preview(FLOOR,Vector2(525,630),phase,133,p,[])
			await process_frame;await process_frame
	if DisplayServer.get_name()!="headless":
		var args:=OS.get_cmdline_user_args()
		var out:="" if args.is_empty() else args[0]
		fx.reset();await RenderingServer.frame_post_draw
		var clean:=root.get_texture().get_image()
		var marks:=[["eruption",.49,150,"",0.0,0],["eruption",.64,160,"fireball",.74,19],["eruption",.86,184,"morph",.55,36],["eruption",.96,210,"tornado",.60,66],["collapse",.61,244,"reveal",.67,107]]
		var images:Array[Image]=[]
		for i in range(marks.size()):
			var hit:Array[Dictionary]=[]
			if marks[i][3]!="":hit.append({"point":Vector2(1260,600),"height":0.,"sprite_scale":1.,"state":marks[i][3],"age":marks[i][5],"p":marks[i][4],"fade":1.})
			fx.preview(FLOOR,Vector2(525,630),marks[i][0],marks[i][2],marks[i][1],hit)
			await RenderingServer.frame_post_draw
			var im:=root.get_texture().get_image();images.append(im)
			if out!="":ck(im.save_png(out+"/volume-"+str(i)+".png")==OK,"native screenshot "+str(i))
			ck(changed(im,clean)>500,"native volume visible "+str(i))
		ck(changed(images[1],images[3])>1500,"sphere and tornado different")
		ck(changed(images[0],images[4])>1500,"collapse reduces environment")
	fx.reset();ck(not fx.get_child(0).visible,"volume cleared")
	print("BLAST_BURN_VOLUME checks=",checks," failed=",failed," columns=",pts.size()," quadrants=",quad)
	quit(1 if failed else 0)
