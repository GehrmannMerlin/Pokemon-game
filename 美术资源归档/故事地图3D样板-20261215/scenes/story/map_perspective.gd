extends Node3D
## 2.5D presentation for the story map.
##
## The gameplay grids, actors and camera stay as ordinary 2D nodes. This layer
## renders the visible part of the connected map art into a SubViewport, maps
## that texture onto a tilted ground plane, replaces object footprints with
## upright cut-outs from the original tile art, and draws actors plus tall
## grass as upright sprites on top of it. Moving through a grid cell therefore
## keeps the existing collision, y-sorting data and event logic unchanged.

const DataMap = preload("res://scenes/story/data_map.gd")
const GridActor = preload("res://scenes/story/grid_actor.gd")
const MapDebugOverlay = preload("res://scenes/story/map_debug_overlay.gd")
const ACTOR_SHADER := preload("res://scenes/story/map_actor.gdshader")

const CELL_SIZE := 16
const WINDOW_SIZE := Vector2i(1024, 1024)
const WINDOW_SNAP := 16
## The window is at least twice the visible footprint, so the current map's
## border can fill everything around the player without showing a hard edge.
const BORDER_MARGIN_CELLS := 36
const CAMERA_FOV_DEGREES := 38.0
const CAMERA_PITCH_DEGREES := 40.0
## Screen pixels per 2D map pixel at the camera focus. The lower value than the
## old 2D camera's zoom 3.0 gives the upright objects room to show their height.
const SCREEN_PIXELS_PER_MAP_PIXEL := 2.1
## Show a little more of the map ahead of the player (north) so buildings and
## the next grid rows do not get squeezed against the top of the screen.
const CAMERA_TARGET_AHEAD := 24.0
const PREVIEW_KEEP_MARGIN := 128.0
const ACTOR_CELL := 128
const ACTOR_ANCHOR := Vector2(64, 83)
const SHADOW_SIZE := Vector2(17.0, 11.0)
const SHADOW_ALPHA := 0.34
const BACKGROUND_COLOR := Color("#11251e")
const OBJECT_ROOT := "res://assets/maps/emerald/objects3d/"
const OBJECT_HEIGHT_SCALE := {"plant": 1.28, "structure": 1.18}
const OBJECT_CULL_MARGIN := 256.0
const GRASS_HEIGHT_SCALE := 0.92

var _manager
var _camera: Camera3D
var _ground_plane: MeshInstance3D
var _ground_viewport: SubViewport
var _ground_root: Node2D
var _actors_root: Node3D
var _object_root: Node3D
var _grass_root: Node3D
var _shadow_root: Node3D
var _shadow_material: StandardMaterial3D
var _object_shadow_root: Node3D
var _object_shadow_material: StandardMaterial3D
var _object_shadow_mesh: PlaneMesh
var _preview_debug: MapDebugOverlay
var _debug_map_id: StringName = &""
var _previews: Dictionary = {}
var _proxies: Dictionary = {}
var _shadows: Dictionary = {}
var _object_meta: Dictionary = {}
var _object_textures: Dictionary = {}
var _object_nodes: Dictionary = {}
var _object_shadows: Dictionary = {}
var _grass_nodes: Dictionary = {}
var _window_origin := Vector2i.ZERO
var _window_initialized := false
var _debug_layer := "All"
var _scene_visible := false


func configure(manager) -> void:
	_manager = manager
	_build()


func _build() -> void:
	if _camera != null:
		return
	_camera = Camera3D.new()
	_camera.name = "StoryCamera3D"
	_camera.fov = CAMERA_FOV_DEGREES
	_camera.near = 2.0
	_camera.far = 4096.0
	_camera.rotation_degrees = Vector3(-CAMERA_PITCH_DEGREES, 0.0, 0.0)
	_camera.current = false
	add_child(_camera)

	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = BACKGROUND_COLOR
	var world_environment := WorldEnvironment.new()
	world_environment.name = "StoryEnvironment"
	world_environment.environment = environment
	add_child(world_environment)

	_actors_root = Node3D.new()
	_actors_root.name = "StoryActors3D"
	add_child(_actors_root)

	_object_root = Node3D.new()
	_object_root.name = "StoryObjects3D"
	add_child(_object_root)

	_grass_root = Node3D.new()
	_grass_root.name = "StoryGrass3D"
	add_child(_grass_root)

	_shadow_root = Node3D.new()
	_shadow_root.name = "StoryActorShadows"
	add_child(_shadow_root)
	_shadow_material = StandardMaterial3D.new()
	_shadow_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_shadow_material.albedo_texture = _make_shadow_texture()
	_shadow_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_shadow_material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	_shadow_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	_shadow_material.render_priority = 1

	_object_shadow_root = Node3D.new()
	_object_shadow_root.name = "StoryObjectShadows"
	add_child(_object_shadow_root)
	_object_shadow_material = StandardMaterial3D.new()
	_object_shadow_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_object_shadow_material.albedo_texture = _make_footprint_shadow_texture()
	_object_shadow_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_object_shadow_material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	_object_shadow_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	_object_shadow_material.render_priority = 1
	_object_shadow_mesh = PlaneMesh.new()
	_object_shadow_mesh.size = Vector2.ONE
	_object_shadow_mesh.material = _object_shadow_material

	_ground_viewport = SubViewport.new()
	_ground_viewport.name = "StoryGroundViewport"
	_ground_viewport.size = WINDOW_SIZE
	_ground_viewport.disable_3d = true
	_ground_viewport.transparent_bg = true
	_ground_viewport.gui_disable_input = true
	_ground_viewport.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	_ground_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_ground_viewport)

	_ground_root = Node2D.new()
	_ground_root.name = "GroundRoot"
	_ground_root.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_ground_viewport.add_child(_ground_root)
	_preview_debug = MapDebugOverlay.new()
	_preview_debug.name = "PreviewDebugOverlay"
	_preview_debug.status_panel_enabled = false
	_ground_root.add_child(_preview_debug)

	var plane := PlaneMesh.new()
	plane.size = Vector2(WINDOW_SIZE)
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_texture = _ground_viewport.get_texture()
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	material.texture_repeat = false
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	material.alpha_scissor_threshold = 0.5
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	plane.material = material
	_ground_plane = MeshInstance3D.new()
	_ground_plane.name = "StoryGround"
	_ground_plane.mesh = plane
	_ground_plane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ground_plane.visible = false
	add_child(_ground_plane)


func _process(_delta: float) -> void:
	_step()


func refresh_now() -> void:
	_step()


func _step() -> void:
	if _manager == null:
		return
	var player = _manager.player
	if player == null or not is_instance_valid(player):
		_set_scene_visible(false)
		return
	var views: Array = _manager.perspective_views()
	if not _scene_visible:
		_set_scene_visible(true)
	var player_position: Vector2 = player.global_position
	_update_window(player_position)
	_update_camera(player_position)
	_sync_previews(views)
	_sync_objects(views)
	_sync_grass(views)
	_sync_actors(views)
	_sync_debug_overlay()


func _set_scene_visible(shown: bool) -> void:
	_scene_visible = shown
	if _ground_plane != null:
		_ground_plane.visible = shown
	if _camera != null:
		_camera.current = shown
	if not shown:
		for proxy: Variant in _proxies.values():
			if is_instance_valid(proxy):
				(proxy as Sprite3D).visible = false
		for shadow: Variant in _shadows.values():
			if is_instance_valid(shadow):
				(shadow as MeshInstance3D).visible = false
		for object_node: Variant in _object_nodes.values():
			if is_instance_valid(object_node):
				(object_node as Sprite3D).visible = false
		for object_shadow: Variant in _object_shadows.values():
			if is_instance_valid(object_shadow):
				(object_shadow as MeshInstance3D).visible = false
		for grass_node: Variant in _grass_nodes.values():
			if is_instance_valid(grass_node):
				(grass_node as Sprite3D).visible = false


func _update_window(player_position: Vector2) -> void:
	var half := Vector2(WINDOW_SIZE) * 0.5
	var desired := (player_position - half) / float(WINDOW_SNAP)
	var origin := Vector2i(floori(desired.x) * WINDOW_SNAP, floori(desired.y) * WINDOW_SNAP)
	if _window_initialized and origin == _window_origin:
		return
	_window_origin = origin
	_window_initialized = true
	_ground_root.position = -Vector2(_window_origin)
	_ground_plane.position = Vector3(_window_origin.x + half.x, 0.0, _window_origin.y + half.y)


func _update_camera(player_position: Vector2) -> void:
	var view_size := get_viewport().get_visible_rect().size
	var half_fov := deg_to_rad(CAMERA_FOV_DEGREES) * 0.5
	var distance := view_size.y / (2.0 * tan(half_fov) * SCREEN_PIXELS_PER_MAP_PIXEL)
	_camera.rotation = Vector3(-deg_to_rad(CAMERA_PITCH_DEGREES), 0.0, 0.0)
	var target := Vector3(player_position.x, 0.0, player_position.y - CAMERA_TARGET_AHEAD)
	_camera.position = target + _camera.basis.z * distance


func _sync_previews(views: Array) -> void:
	var window_rect := Rect2(Vector2(_window_origin), Vector2(WINDOW_SIZE))
	var needed := {}
	var keep := {}
	for view: Variant in views:
		if view == null or not is_instance_valid(view):
			continue
		var map_rect := Rect2((view as DataMap).position, Vector2((view as DataMap).map_size_pixels))
		if map_rect.intersects(window_rect):
			needed[(view as DataMap).map_id] = view
		if map_rect.intersects(window_rect.grow(PREVIEW_KEEP_MARGIN)):
			keep[(view as DataMap).map_id] = view
	for map_id: Variant in _previews.keys():
		if keep.has(map_id):
			continue
		var preview: Variant = _previews[map_id]
		_previews.erase(map_id)
		if is_instance_valid(preview):
			(preview as Node).queue_free()
	for map_id: Variant in _previews.keys():
		if needed.has(map_id):
			continue
		var hidden: DataMap = _previews[map_id]
		if hidden.visible or hidden.is_processing():
			hidden.visible = false
			hidden.set_process(false)
	for map_id: Variant in needed.keys():
		var preview: DataMap = _previews.get(map_id)
		if preview == null or not is_instance_valid(preview):
			preview = _build_preview(needed[map_id])
			if preview == null:
				continue
			_previews[map_id] = preview
		if not preview.visible:
			preview.visible = true
			preview.set_process(true)
		_apply_preview_layers(preview)


func _build_preview(view: DataMap) -> DataMap:
	var preview := DataMap.new()
	preview.name = "Preview_%s" % view.map_id
	preview.build(view.map_data)
	if not preview.is_built():
		preview.free()
		return null
	preview.position = view.position
	if preview.entities != null:
		preview.entities.visible = false
	preview.extend_border(Vector2i(BORDER_MARGIN_CELLS, BORDER_MARGIN_CELLS))
	_fill_object_cells(preview, view.map_id)
	preview.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_ground_root.add_child(preview)
	return preview


func _apply_preview_layers(preview: DataMap) -> void:
	for child: Node in preview.get_children():
		if not child is CanvasItem:
			continue
		var layer_name := String(child.name)
		if layer_name == "Entities" or layer_name == "MapDebugOverlay":
			(child as CanvasItem).visible = false
		elif layer_name.begins_with("Border"):
			(child as CanvasItem).visible = _debug_layer == "All"
		else:
			(child as CanvasItem).visible = _debug_layer == "All" or layer_name == _debug_layer


func _sync_actors(views: Array) -> void:
	var seen := {}
	var actor_range := Rect2(Vector2(_window_origin), Vector2(WINDOW_SIZE)).grow(128.0)
	for view: Variant in views:
		if view == null or not is_instance_valid(view):
			continue
		var map_view := view as DataMap
		if map_view.entities == null:
			continue
		for child: Node in map_view.entities.get_children():
			if not child is GridActor:
				continue
			var actor := child as GridActor
			actor.set_map_visual_visible(false)
			var position_2d: Vector2 = actor.global_position
			if not actor_range.has_point(position_2d):
				continue
			var proxy: Sprite3D = _proxies.get(actor)
			if proxy == null or not is_instance_valid(proxy):
				proxy = _create_proxy(actor)
				_proxies[actor] = proxy
			var texture := actor.map_frame_texture()
			if proxy.texture != texture:
				proxy.texture = texture
			var actor_material := proxy.material_override as ShaderMaterial
			if actor_material != null:
				if actor_material.get_shader_parameter("atlas_tex") != texture:
					actor_material.set_shader_parameter("atlas_tex", texture)
				var grass: Dictionary = actor.map_grass_cover_parameters()
				actor_material.set_shader_parameter("cover_from", float(grass.get("height_from", 0.0)))
				actor_material.set_shader_parameter("cover_to", float(grass.get("height_to", 0.0)))
				actor_material.set_shader_parameter("cover_progress", float(grass.get("progress", 0.0)))
				actor_material.set_shader_parameter("cover_step_x", float(grass.get("step_x", 0.0)))
				actor_material.set_shader_parameter("cover_foot_x", float(grass.get("foot_x", 0.0)))
			var origin := Vector3(position_2d.x, actor.map_visual_lift(), position_2d.y)
			proxy.transform = Transform3D(_camera.basis, origin)
			proxy.visible = actor.visible and actor.is_visible_in_tree() and _actor_layer_visible()
			var shadow: MeshInstance3D = _shadows.get(actor)
			if shadow == null or not is_instance_valid(shadow):
				shadow = _create_shadow()
				_shadows[actor] = shadow
			var shadow_scale := clampf(1.0 - actor.map_visual_lift() / 64.0, 0.55, 1.0)
			shadow.position = Vector3(position_2d.x, 0.04, position_2d.y)
			shadow.scale = Vector3(shadow_scale, 1.0, shadow_scale)
			shadow.visible = proxy.visible
			seen[actor] = true
	for actor: Variant in _proxies.keys():
		if seen.has(actor):
			continue
		var proxy: Variant = _proxies[actor]
		_proxies.erase(actor)
		if is_instance_valid(proxy):
			(proxy as Node).queue_free()
		var shadow: Variant = _shadows.get(actor)
		_shadows.erase(actor)
		if is_instance_valid(shadow):
			(shadow as Node).queue_free()


func _object_data(map_id: StringName) -> Dictionary:
	if _object_meta.has(map_id):
		return _object_meta[map_id]
	var metadata: Dictionary = {}
	var path := OBJECT_ROOT + String(map_id) + ".json"
	if FileAccess.file_exists(path):
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
		if parsed is Dictionary:
			metadata = parsed
	_object_meta[map_id] = metadata
	return metadata


func _object_sheet(map_id: StringName) -> Texture2D:
	if _object_textures.has(map_id):
		return _object_textures[map_id]
	var texture: Texture2D = null
	var path := OBJECT_ROOT + String(map_id) + ".png"
	if ResourceLoader.exists(path):
		texture = ResourceLoader.load(path, "Texture2D") as Texture2D
	if texture == null:
		var image := Image.new()
		if image.load(ProjectSettings.globalize_path(path)) == OK:
			texture = ImageTexture.create_from_image(image)
	_object_textures[map_id] = texture
	return texture


func _fill_object_cells(preview: DataMap, map_id: StringName) -> void:
	var metadata := _object_data(map_id)
	if metadata.is_empty():
		return
	var fill_id := int(metadata.get("fill_metatile", -1))
	if fill_id < 0:
		return
	var fill_atlas := Vector2i(fill_id % 16, fill_id / 16)
	var cleared := {}
	for raw_cell: Variant in metadata.get("clear", []):
		if not raw_cell is Array or raw_cell.size() < 2:
			continue
		var cell := Vector2i(int(raw_cell[0]), int(raw_cell[1]))
		cleared[cell] = true
		preview.ground.set_cell(cell, 0, fill_atlas)
		preview.ground_detail.erase_cell(cell)
		preview.props.erase_cell(cell)
		preview.foreground.erase_cell(cell)
	if preview.foreground != null:
		for child: Node in preview.foreground.get_children():
			if child is Sprite2D:
				var cell := Vector2i(floori(child.position.x / CELL_SIZE),
					floori((child.position.y - 15.0) / CELL_SIZE))
				if cleared.has(cell):
					(child as Sprite2D).visible = false
	if preview.animated != null:
		for child: Node in preview.animated.get_children():
			if child is Sprite2D:
				var cell := Vector2i(floori(child.position.x / CELL_SIZE),
					floori(child.position.y / CELL_SIZE))
				if cleared.has(cell):
					(child as Sprite2D).visible = false


func _sync_objects(views: Array) -> void:
	var range_rect := Rect2(Vector2(_window_origin), Vector2(WINDOW_SIZE)).grow(OBJECT_CULL_MARGIN)
	var seen := {}
	for view: Variant in views:
		if view == null or not is_instance_valid(view):
			continue
		var map_view := view as DataMap
		if not Rect2(map_view.position, Vector2(map_view.map_size_pixels)).intersects(range_rect):
			continue
		var metadata := _object_data(map_view.map_id)
		var objects: Array = metadata.get("objects", [])
		if objects.is_empty():
			continue
		var sheet := _object_sheet(map_view.map_id)
		if sheet == null:
			continue
		for index in objects.size():
			var object: Dictionary = objects[index]
			var base := map_view.position + Vector2(float(object.get("x", 0.0)), float(object.get("z", 0.0)))
			if not range_rect.has_point(base):
				continue
			var key := "%s:%d" % [map_view.map_id, index]
			seen[key] = true
			var node: Sprite3D = _object_nodes.get(key)
			if node == null or not is_instance_valid(node):
				node = _create_object_sprite(sheet, object)
				_object_nodes[key] = node
			var height_scale := float(OBJECT_HEIGHT_SCALE.get(String(object.get("kind", "structure")), 0.7))
			# Objects stand vertically in the world (not tilted toward the
			# camera) so their height and occlusion behave like 3D scenery.
			var basis := Basis.from_scale(Vector3(1.0, height_scale, 1.0))
			node.transform = Transform3D(basis, Vector3(base.x, 0.0, base.y))
			node.visible = _debug_layer == "All"
			var shadow: MeshInstance3D = _object_shadows.get(key)
			if shadow == null or not is_instance_valid(shadow):
				shadow = _create_object_shadow()
				_object_shadows[key] = shadow
			var footprint: Array = object.get("footprint", [0, 0, 1, 1])
			var footprint_w := float(footprint[2]) * CELL_SIZE
			var footprint_h := float(footprint[3]) * CELL_SIZE
			var footprint_center := map_view.position + Vector2(
				(float(footprint[0]) + float(footprint[2]) * 0.5) * CELL_SIZE,
				(float(footprint[1]) + float(footprint[3]) * 0.5) * CELL_SIZE)
			shadow.transform = Transform3D(Basis.from_scale(Vector3(footprint_w, 1.0, footprint_h)),
				Vector3(footprint_center.x, 0.035, footprint_center.y))
			shadow.visible = _debug_layer == "All"
	for key: Variant in _object_nodes.keys():
		if seen.has(key):
			continue
		var node: Variant = _object_nodes[key]
		_object_nodes.erase(key)
		if is_instance_valid(node):
			(node as Node).queue_free()
		var shadow: Variant = _object_shadows.get(key)
		_object_shadows.erase(key)
		if is_instance_valid(shadow):
			(shadow as Node).queue_free()


func _create_object_sprite(sheet: Texture2D, object: Dictionary) -> Sprite3D:
	var region: Array = object.get("atlas", [0, 0, 0, 0])
	var atlas_texture := AtlasTexture.new()
	atlas_texture.atlas = sheet
	atlas_texture.region = Rect2(float(region[0]), float(region[1]),
		float(region[2]), float(region[3]))
	var sprite := Sprite3D.new()
	sprite.name = "MapObject"
	sprite.texture = atlas_texture
	sprite.centered = false
	sprite.offset = Vector2(-float(object.get("w", region[2])) * 0.5, 0.0)
	sprite.pixel_size = 1.0
	sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	sprite.alpha_scissor_threshold = 0.1
	sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	sprite.shaded = false
	sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_object_root.add_child(sprite)
	return sprite


func _sync_grass(views: Array) -> void:
	var player = _manager.player
	if player == null or not is_instance_valid(player):
		return
	var view_size := get_viewport().get_visible_rect().size
	var half_width := view_size.x / (2.0 * SCREEN_PIXELS_PER_MAP_PIXEL) + 96.0
	var half_depth := view_size.y / (2.0 * SCREEN_PIXELS_PER_MAP_PIXEL
		* sin(deg_to_rad(CAMERA_PITCH_DEGREES))) + 96.0
	var player_position: Vector2 = player.global_position
	var range_rect := Rect2(player_position - Vector2(half_width, half_depth),
		Vector2(half_width * 2.0, half_depth * 2.0))
	var seen := {}
	for view: Variant in views:
		if view == null or not is_instance_valid(view):
			continue
		var map_view := view as DataMap
		if not Rect2(map_view.position, Vector2(map_view.map_size_pixels)).intersects(range_rect):
			continue
		var metadata := _object_data(map_view.map_id)
		var grass: Array = metadata.get("grass", [])
		if grass.is_empty():
			continue
		var types: Array = metadata.get("grass_types", [])
		var sheet := _object_sheet(map_view.map_id)
		if sheet == null:
			continue
		for raw: Variant in grass:
			if not raw is Array or raw.size() < 3:
				continue
			var cell_x := int(raw[0])
			var cell_y := int(raw[1])
			var type_index := int(raw[2])
			if type_index < 0 or type_index >= types.size():
				continue
			var base := map_view.position + Vector2(
				(float(cell_x) + 0.5) * CELL_SIZE, (float(cell_y) + 1.0) * CELL_SIZE)
			if not range_rect.has_point(base):
				continue
			var key := "grass:%s:%d:%d" % [map_view.map_id, cell_x, cell_y]
			seen[key] = true
			var node: Sprite3D = _grass_nodes.get(key)
			if node == null or not is_instance_valid(node):
				node = _create_grass_sprite(sheet, types[type_index])
				_grass_nodes[key] = node
			node.transform = Transform3D(Basis.from_scale(Vector3(1.0, GRASS_HEIGHT_SCALE, 1.0)),
				Vector3(base.x, 0.0, base.y))
			node.visible = _debug_layer == "All"
	for key: Variant in _grass_nodes.keys():
		if seen.has(key):
			continue
		var node: Variant = _grass_nodes[key]
		_grass_nodes.erase(key)
		if is_instance_valid(node):
			(node as Node).queue_free()


func _create_grass_sprite(sheet: Texture2D, grass_type: Dictionary) -> Sprite3D:
	var region: Array = grass_type.get("atlas", [0, 0, 16, 16])
	var atlas_texture := AtlasTexture.new()
	atlas_texture.atlas = sheet
	atlas_texture.region = Rect2(float(region[0]), float(region[1]),
		float(region[2]), float(region[3]))
	var sprite := Sprite3D.new()
	sprite.name = "MapGrass"
	sprite.texture = atlas_texture
	sprite.centered = false
	sprite.offset = Vector2(-float(grass_type.get("w", 16)) * 0.5, 0.0)
	sprite.pixel_size = 1.0
	sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	sprite.alpha_scissor_threshold = 0.1
	sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	sprite.shaded = false
	sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_grass_root.add_child(sprite)
	return sprite


func _create_object_shadow() -> MeshInstance3D:
	var shadow := MeshInstance3D.new()
	shadow.name = "MapObjectShadow"
	shadow.mesh = _object_shadow_mesh
	shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_object_shadow_root.add_child(shadow)
	return shadow


func _create_proxy(actor: GridActor) -> Sprite3D:
	var sprite := Sprite3D.new()
	sprite.name = "MapActor3D"
	sprite.centered = false
	# The 128px cell has its foot anchor at (64, 83). Setting the anchor to the
	# pivot lets the pivot sit exactly on the 16px map grid.
	sprite.offset = Vector2(-ACTOR_ANCHOR.x, ACTOR_ANCHOR.y - ACTOR_CELL)
	sprite.pixel_size = 1.0
	sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	sprite.alpha_scissor_threshold = 0.18
	sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	sprite.shaded = false
	sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sprite.texture = actor.map_frame_texture()
	var material := ShaderMaterial.new()
	material.shader = ACTOR_SHADER
	material.set_shader_parameter("atlas_tex", sprite.texture)
	sprite.material_override = material
	_actors_root.add_child(sprite)
	return sprite


func _create_shadow() -> MeshInstance3D:
	var mesh := PlaneMesh.new()
	mesh.size = SHADOW_SIZE
	mesh.material = _shadow_material
	var shadow := MeshInstance3D.new()
	shadow.name = "MapActorShadow"
	shadow.mesh = mesh
	shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_shadow_root.add_child(shadow)
	return shadow


func _make_shadow_texture() -> ImageTexture:
	var size := 32
	var image := Image.create(size, size, false, Image.FORMAT_RGBA8)
	for y in size:
		for x in size:
			var nx := (float(x) + 0.5) / float(size) * 2.0 - 1.0
			var ny := (float(y) + 0.5) / float(size) * 2.0 - 1.0
			var distance := sqrt(nx * nx + ny * ny)
			var alpha := clampf((1.0 - distance) / 0.55, 0.0, 1.0)
			alpha = alpha * alpha * SHADOW_ALPHA
			image.set_pixel(x, y, Color(0.0, 0.0, 0.0, alpha))
	return ImageTexture.create_from_image(image)


func _make_footprint_shadow_texture() -> ImageTexture:
	var size := 64
	var image := Image.create(size, size, false, Image.FORMAT_RGBA8)
	for y in size:
		for x in size:
			var nx := absf((float(x) + 0.5) / float(size) * 2.0 - 1.0)
			var ny := absf((float(y) + 0.5) / float(size) * 2.0 - 1.0)
			var fade_x := clampf((1.0 - nx) / 0.25, 0.0, 1.0)
			var fade_y := clampf((1.0 - ny) / 0.25, 0.0, 1.0)
			var alpha := fade_x * fade_y * 0.26
			image.set_pixel(x, y, Color(0.0, 0.0, 0.0, alpha))
	return ImageTexture.create_from_image(image)


func _actor_layer_visible() -> bool:
	return _debug_layer == "All" or _debug_layer == "Entities"


func _sync_debug_overlay() -> void:
	if _preview_debug == null or _manager == null:
		return
	var current_view = _manager.current_map_view
	var debug_enabled: bool = _manager.is_debug_enabled()
	if not debug_enabled or current_view == null or not is_instance_valid(current_view):
		if _preview_debug.visible:
			_preview_debug.set_debug_visible(false)
		return
	if _debug_map_id != current_view.map_id:
		_debug_map_id = current_view.map_id
		_preview_debug.configure((current_view as DataMap).map_data, null)
	_preview_debug.position = (current_view as DataMap).position
	_preview_debug.set_layer_view(_debug_layer)
	if not _preview_debug.visible:
		_preview_debug.set_debug_visible(true)


func apply_debug_layer(layer_name: String) -> void:
	_debug_layer = layer_name
	if _preview_debug != null:
		_preview_debug.set_layer_view(layer_name)
	for preview: Variant in _previews.values():
		if is_instance_valid(preview):
			_apply_preview_layers(preview as DataMap)
	for proxy: Variant in _proxies.values():
		if is_instance_valid(proxy):
			(proxy as Sprite3D).visible = _actor_layer_visible()
	for shadow: Variant in _shadows.values():
		if is_instance_valid(shadow):
			(shadow as MeshInstance3D).visible = _actor_layer_visible()
	for object_node: Variant in _object_nodes.values():
		if is_instance_valid(object_node):
			(object_node as Sprite3D).visible = _debug_layer == "All"
	for object_shadow: Variant in _object_shadows.values():
		if is_instance_valid(object_shadow):
			(object_shadow as MeshInstance3D).visible = _debug_layer == "All"
	for grass_node: Variant in _grass_nodes.values():
		if is_instance_valid(grass_node):
			(grass_node as Sprite3D).visible = _debug_layer == "All"


## Called by MapManager when a logical map view is built or when the player
## enters a map, to hide its own 2D environment drawing.
func present_view(view: DataMap) -> void:
	if view == null or not is_instance_valid(view):
		return
	view.set_environment_visible(false)
	if view.entities == null:
		return
	for child: Node in view.entities.get_children():
		if child is GridActor:
			(child as GridActor).set_map_visual_visible(false)
