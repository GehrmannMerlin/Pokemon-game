extends SceneTree
## Regression against the approved Route 116 terraced terrain. Rock faces
## may receive material depth but the vertices, normals, colors and UVs
## for these meshes must still be identical to the approved baseline.
const Manager := preload("res://scripts/maps/map_manager.gd")
const EXPECTED := {
	"Terraces": "e5938c2e7fc39069784c1052624744376f770c421adacdd9a8d71a9b1a91cd92",
	"Stairways": "6bda790103cc0c40abf73898fa6cf3769facde57df8f8cb3df50bd358a41e13e",
	"Mouth47": "b9d9ed93d85dd85b50341411db7e57e6f9660372a28ef4ad29109c4a307f3371",
	"Mouth65": "f046729db95c3e41403032c4720d3951fcf0e1af648f86dbe7a976cd5c0c83c7",
	"RidgeBoulders": "af1ba564e7aae0d0f241582d56b182b3130921f3298f85fe2b1ac3ef9d32d168",
	"SecretBaseHollows": "73c0399edc979bfa7d7db7600f317d9deb4b4e98a3f9d57791e848d924d33487",
	"RestHouse": "fc41070d03148c57030029c4f13930255d1638b44c60dc18fed7521938700406",
}
var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var manager := Manager.new()
	root.add_child(manager)
	if not await manager.open_map(&"route_116",&"validation_spawn"):
		push_error("Route 116 did not load")
		quit(1)
		return
	manager.set_physics_process(false)
	var view: CanvasLayer
	if manager._town_scene == null:
		view = (load("res://scenes/story/route_116_view.gd") as Script).new()
		manager.add_child(view)
	else:
		view = manager._town_scene.linked_route_116 if manager._town_scene.town != manager.current_map_view else manager._town_scene
	for label: String in EXPECTED:
		var model := view.terrain.get_node_or_null(label) as MeshInstance3D
		_check(model != null and _digest(model)==EXPECTED[label],"Baseline vertices, normals, UVs and colors on "+label)
	_check_faces(view.terrain.get_node("Terraces"))
	for entry in [[Vector2i(51,12),0.0],[Vector2i(52,11),.34],[Vector2i(52,10),.68],[Vector2i(53,7),1.36]]:
		var cell: Vector2i = entry[0]
		manager.player.snap_to_cell(cell,Vector2i.UP)
		view._sync_terrain(Vector2(cell)+Vector2(.5,.5))
		_check(absf(view.actors[manager.player].position.y-float(entry[1]))<.051,"Unchanged player foot height at %s" % cell)
	manager.queue_free()
	await process_frame
	print("Route 116 terrain and rock shading: %d failures." % failures)
	quit(1 if failures else 0)

func _digest(model: MeshInstance3D) -> String:
	var a := model.mesh.surface_get_arrays(0)
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	for i in [Mesh.ARRAY_VERTEX,Mesh.ARRAY_NORMAL,Mesh.ARRAY_TEX_UV,Mesh.ARRAY_COLOR]:
		ctx.update(a[i].to_byte_array())
	return ctx.finish().hex_encode()

func _check_faces(model: MeshInstance3D) -> void:
	var a := model.mesh.surface_get_arrays(0)
	var vertices: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var marks: PackedVector2Array = a[Mesh.ARRAY_TEX_UV2] if a[Mesh.ARRAY_TEX_UV2]!=null else PackedVector2Array()
	_check(marks.size()==vertices.size(),"Cliff faces carry secondary material marks")
	if marks.is_empty(): return
	var wall_triangles := 0
	for i in range(0,vertices.size(),3):
		var mark := marks[i]
		_check(marks[i+1].is_equal_approx(mark) and marks[i+2].is_equal_approx(mark),"All corners of a face share its rock bed")
		if mark.x>mark.y:
			wall_triangles += 1
			var last := i+3
			for k in range(i,last):
				_check(vertices[k].y<=mark.x+.001 and vertices[k].y>=mark.y-.001,"Side shading fits inside the original face")
		else:
			_check(mark==Vector2.ZERO and is_equal_approx(vertices[i].y,vertices[i+1].y)
				and is_equal_approx(vertices[i].y,vertices[i+2].y),"Flat caps are never side-shaded")
	_check(wall_triangles>1000 and wall_triangles<vertices.size()/3.0,"Only the rock sides can receive new depth shading")

func _check(ok: bool,reason: String) -> void:
	if not ok:
		failures += 1
		push_error(reason)

