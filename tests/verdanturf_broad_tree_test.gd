extends SceneTree
## Shape and cost checks for the mesh repeated along the authored two-tile grove.
const PATH := "res://scenes/story/verdanturf_broad_tree.gd"

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	if not ResourceLoader.exists(PATH):
		push_error("Missing modeled broad tree")
		quit(1)
		return
	var broad := load(PATH) as Script
	if broad==null or not broad.can_instantiate():
		push_error("Could not load modeled broad tree")
		quit(1)
		return
	var crown: ArrayMesh = broad.crown()
	var trunk: ArrayMesh = broad.trunk()
	var b := crown.get_aabb()
	var t := trunk.get_aabb()
	var checks := [
		b.size.x>1.82 and b.size.x<2.13 and b.size.z>1.5 and b.size.z<2.0,
		b.position.y>.44 and b.position.y<.80 and b.end.y>2.24 and b.end.y<2.42,
		is_zero_approx(t.position.y) and t.size.x>.67 and t.size.x<1.32 and t.end.y>1.48 and t.end.y<2.06,
		crown.get_faces().size()/3<2500 and trunk.get_faces().size()/3<850,
		_wood_forks(trunk) and _root_flare(trunk),
		_folded_leaves(crown)
	]
	var failed := 0
	for i in checks.size():
		if not checks[i]:
			push_error("Broad specimen geometry check %d failed" % i)
			failed += 1
	print("Broad tree model %s, roots %s, %d crown / %d trunk triangles, %d failures." %
		[b, t, crown.get_faces().size()/3, trunk.get_faces().size()/3, failed])
	quit(int(failed!=0))

func _wood_forks(mesh: ArrayMesh) -> bool:
	var vertices: PackedVector3Array = mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var directions := {}
	for p in vertices:
		if p.y<.78 or p.y>1.52 or Vector2(p.x,p.z).length()<.30: continue
		var octant := posmod(roundi(Vector2(p.x,p.z).angle()/TAU*8),8)
		directions[octant] = true
	return directions.size()>=5

func _root_flare(mesh: ArrayMesh) -> bool:
	var vertices: PackedVector3Array = mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var roots := {}
	for p in vertices:
		if p.y>.11 or Vector2(p.x,p.z).length()<.29: continue
		roots[posmod(roundi(Vector2(p.x,p.z).angle()/TAU*10),10)] = true
	return roots.size()>=4

func _folded_leaves(mesh: ArrayMesh) -> bool:
	var a := mesh.surface_get_arrays(0)
	var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
	var vertices: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var places := {}
	for i in uv.size():
		var p := vertices[i]
		if uv[i].y*40 < 34 or Vector2(p.x,p.z).length()<.52: continue
		places[Vector3i(roundi(p.x*4),roundi(p.y*4),roundi(p.z*4))] = true
	return places.size()>30

