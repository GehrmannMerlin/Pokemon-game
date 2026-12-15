extends Node3D
## Render each original frame on a curved surface. The atlas region changes
## in place, so key the cached mesh by both atlas and frame coordinates.
var body := MeshInstance3D.new()
var contact := MeshInstance3D.new()
var frames := {}
var last_atlas: Texture2D
var last_region := Rect2()
var pose := 0
var last_pose := -1

func _ready() -> void:
	add_child(body)
	add_child(contact)
	body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
	var disk := PlaneMesh.new()
	disk.size = Vector2(1.16,.66)
	contact.mesh = disk
	contact.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var gradient := Gradient.new()
	gradient.colors = PackedColorArray([Color(.11,.08,.14,.58),Color(.12,.11,.18,0)])
	var shadow := GradientTexture2D.new()
	shadow.gradient = gradient
	shadow.fill = GradientTexture2D.FILL_RADIAL
	shadow.fill_from = Vector2(.5,.5)
	shadow.fill_to = Vector2(1,.5)
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = shadow
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	contact.material_override = mat
	contact.position.y = .022

func sync_frame(actor:Node2D,source:Sprite2D,camera:Camera3D) -> void:
	var frame := source.texture as AtlasTexture
	visible = source.is_visible_in_tree() and frame != null and frame.atlas != null
	if not visible: return
	position = Vector3(actor.position.x,0,actor.position.y)/16.0
	var lift := -source.position.y/16.0
	var rise: float = .045 if actor.is_moving and int(frame.region.position.x/128.0)%2==1 else 0.0
	body.position = Vector3(0,lift+.018+rise,0)
	body.rotation.x = camera.rotation.x*.76
	contact.scale = Vector3.ONE*(1.0-lift*.45)
	contact.visible = pose==0 and body.mesh!=null
	if pose==1:
		body.position = Vector3(actor.facing.x*.08,.57,.27)
		body.rotation.x = -.35
	elif pose==2:
		body.position = Vector3(0,1.01,5.31-position.z)
		body.rotation.x = -1.28
	if last_atlas == frame.atlas and last_region == frame.region and last_pose == pose: return
	last_pose = pose
	last_atlas = frame.atlas
	last_region = frame.region
	if not frames.has(last_atlas): frames[last_atlas] = {}
	var cache: Dictionary = frames[last_atlas]
	var key := Vector3i(last_region.position.x,last_region.position.y,pose)
	if not cache.has(key):
		cache[key] = _relief(last_atlas,Rect2i(last_region))
	body.mesh = cache[key]
	contact.visible = pose==0 and body.mesh != null

func _relief(atlas:Texture2D,region:Rect2i) -> ArrayMesh:
	var sheet := atlas.get_image()
	if sheet.is_compressed(): sheet.decompress()
	var cut := sheet.get_region(region)
	var bounds := cut.get_used_rect()
	if not bounds.has_area(): return null
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = atlas
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	mat.metallic_specular = 0
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	st.set_material(mat)
	var pivot := Vector2(64,bounds.end.y)
	for y in range(bounds.position.y,bounds.end.y):
		for x in range(bounds.position.x,bounds.end.x):
			if cut.get_pixel(x,y).a<.5: continue
			var pixel := Vector2(x,y)
			var texel := pixel
			if pose==2:
				# Down-facing trainer frames share the eye and chin rows.
				if y>=73: continue
				if y==70 and x in [62,65]: texel.x=63
				if y==71 and x in [61,66]: texel.x=62
			st.set_uv((Vector2(region.position)+texel+Vector2(.5,.5))/atlas.get_size())
			for offset in [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.ZERO,Vector2.ONE,Vector2.DOWN]:
				var p: Vector2 = (pixel+offset-pivot)/16.0
				var h := -p.y
				if pose==1:
					# Bend the lower legs toward the table while the hips rest on the seat.
					var facing := [0,-1,0,1][region.position.y>>7] as int
					p.x += facing*.16*(1.0-smoothstep(.09,.31,h))
					h -= .04*smoothstep(.08,.31,h)
				# Round the upper silhouette more than the torso and shoes.
				var radius := .32+.15*smoothstep(.48,.85,h)
				var u := clampf(p.x/radius,-1,1)
				var depth := (.11+.09*smoothstep(.5,.85,h))*(1-u*u)*smoothstep(0,.36,h)
				if pose==1: depth += .19*(1.0-smoothstep(.09,.34,h))
				st.set_normal(Vector3(u*.88,(h-.82)*.48,1).normalized())
				st.add_vertex(Vector3(p.x,h,depth))
	return st.commit()
