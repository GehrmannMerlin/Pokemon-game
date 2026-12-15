extends SceneTree
## Regression against the user's preferred Route 116 geometry. Rock faces
## may receive material depth but the vertices, normals, colors and UVs
## for these meshes must still be identical to the original version.
const Manager := preload("res://scripts/maps/map_manager.gd")
const EXPECTED := {
	"Terraces": "b96297f230137ba24cd26438dc562f5092add4cbc6fe453e29541afb57214007",
	"Stairways": "b198a0dc217396b49b156cb0af447e0cf920450a477d6b1706e7414e8e24c3da",
	"Mouth47": "9289f7753b5d9e24605c31ccf43ee2058c2d5f98a100ec18800407b37093a304",
	"Mouth65": "ec67e3be911856a6735775812c009adfe403f66f5947fb8acbc1c1ee4d1a3f52",
	"RidgeBoulders": "78cd2dd97a8f9ea49f0f09e667708b83784fb71bcf6b26ed1c3058e1edcd4aee",
	"SecretBaseHollows": "bdc268f99ab7f024588c2bfdbfca8ac3c44d1ebd55fc48c54f783c00ad6e4cfc",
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
		_check(model != null and _digest(model)==EXPECTED[label],"Exact original vertices, normals and paints on "+label)
	_check_faces(view.terrain.get_node("Terraces"))
	for entry in [[Vector2i(51,12),0.0],[Vector2i(52,11),.34],[Vector2i(52,10),.68],[Vector2i(53,7),1.36]]:
		var cell: Vector2i = entry[0]
		manager.player.snap_to_cell(cell,Vector2i.UP)
		view._sync_terrain(Vector2(cell)+Vector2(.5,.5))
		_check(absf(view.actors[manager.player].position.y-float(entry[1]))<.051,"Unchanged player foot height at %s" % cell)
	manager.queue_free()
	await process_frame
	print("Route 116 original-profile rock shading: %d failures." % failures)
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

