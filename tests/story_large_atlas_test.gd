extends SceneTree
const Catalog := preload("res://scripts/maps/map_catalog.gd")
const DataMap := preload("res://scenes/story/data_map.gd")
class Probe extends "res://scenes/story/sunlit_town.gd":
	func _build_environment() -> void:
		pass
var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	for id in [&"starter_town", &"petalburg_city", &"route_102", &"route_103",
			&"route_104", &"forest_or_cave", &"rustboro_city"]:
		var data := Catalog.load_map(id)
		var map := DataMap.new()
		map.build(data)
		root.add_child(map)
		var view := Probe.new()
		view.town = map
		view.world = SubViewport.new()
		root.add_child(view.world)
		root.add_child(view)
		var width := int(data.width) * 16
		var height := int(data.height) * 16
		_check(view.art.get_width() >= width + 64 and view.art.get_height() >= height, "Full source pixels + swatches fit in %s" % id)
		if view.art.get_width() >= width + 64 and view.art.get_height() >= height:
			var offset := maxi(320, width)
			_check(view.art.get_pixel(offset + 1, 1).a > .9, "Reserved floor palette survives in %s" % id)
			_check(view.art.get_pixel(offset + 1, 277).a > .9, "Tree-bark palette survives in %s" % id)
			var reference := Rect2(offset + 4, 2, 5, 4)
			view.surface.begin(Mesh.PRIMITIVE_TRIANGLES)
			view._patch(reference, Vector3.ZERO, Vector3.RIGHT, Vector3(1,0,1), Vector3.BACK)
			var patch := view.surface.commit()
			var actual_uv: PackedVector2Array = patch.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV]
			_check(actual_uv[0].is_equal_approx(reference.position / Vector2(view.art.get_size())), "UVs use the real atlas size in %s" % id)
		var viewport := view.world
		view.queue_free()
		map.queue_free()
		viewport.queue_free()
		await process_frame
	print("Large story atlas: %d failures." % failures)
	quit(1 if failures else 0)

func _check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)
