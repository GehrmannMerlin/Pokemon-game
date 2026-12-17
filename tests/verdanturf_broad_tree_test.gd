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
		_folded_leaves(crown), _balanced_crown(crown), _leaf_relief(crown)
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


# Section the rendered triangles, not the AABB. The old crown could have
# a centered box but a slanted apex or one very wide, low hanging side.
func _balanced_crown(mesh: ArrayMesh) -> bool:
	var points := mesh.get_faces()
	var ok := true
	for y: float in [.89, 1.15, 1.42, 1.66, 1.91, 2.10]:
		var lo := Vector2.INF
		var hi := -Vector2.INF
		for i in range(0,points.size(),3):
			for j in 3:
				var a := points[i+j]
				var b := points[i+(j+1)%3]
				if (a.y < y) == (b.y < y): continue
				var cross := a.lerp(b,(y-a.y)/(b.y-a.y))
				lo = lo.min(Vector2(cross.x,cross.z))
				hi = hi.max(Vector2(cross.x,cross.z))
		var span := hi - lo
		var center := (hi + lo)*.5
		if not center.is_finite() or absf(center.x)>.04 or absf(center.y)>.055:
			print("Unbalanced round crown: y=",y," center=",center)
			ok = false
		if y >= 1.15 and y <= 1.66 and (span.x<1.72 or span.y<1.49):
			print("Narrow shoulders on a broad species: y=",y," span=",span)
			ok = false
	return ok

# Count folded blades by their geometry, not pixel noise. Each has a
# raised vein between two shoulders on each side. Weld UV/color splits
# by position and ignore the continuous shade mesh behind the blades.
func _leaf_relief(mesh: ArrayMesh) -> bool:
	var p := mesh.get_faces()
	var shared := {}
	for i in p.size():
		if not shared.has(p[i]): shared[p[i]] = []
		shared[p[i]].append(i)
	var blades := 0
	var apex := 0
	for hub: Vector3 in shared:
		var uses: Array = shared[hub]
		if uses.size() < 6: continue
		var perimeter := true
		var normal_sum := Vector3.ZERO
		for i: int in uses:
			var first := i - i%3
			var a := p[first + (i+1)%3]
			var b := p[first + (i+2)%3]
			if shared[a].size()>2 or shared[b].size()>2:
				perimeter = false
				break
			normal_sum += Plane(hub,a,b).normal
		if perimeter and normal_sum.length()/uses.size() < .97:
			blades += 1
			if hub.y>2.24 and Vector2(hub.x,hub.z).length()<.115: apex += 1
	print("Folded blades: ",blades,"; central shoot blades: ",apex)
	return blades>=300 and apex>=4
