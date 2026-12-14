extends Node3D

const Layout = preload("res://scenes/playtest/arena_art.gd")
const ArenaIcons = preload("res://scripts/ui/ui_kit.gd")
const ArenaScreen = preload("res://scenes/playtest/arena_screen.gd")
const CastleHall = preload("res://scenes/playtest/castle_hall.gd")
const COURT_SHADER = preload("res://assets/arenas/training-court.gdshader")
const DEFAULT_GYM_NAME := "丰缘训练道馆"
const DUSK_GYM_NAME := "暮影古堡殿堂"
const REAR_BASE_Z := -188.0
const REAR_CROWN_Y := 385.0
const REAR_CROWN_Z := -146.0
const SIDE_BASE_X := -119.0
const SCREEN_CENTER_Y := 293.0
const SCREEN_FACE_Z := -113.0
const SCREEN_X := [328.0, Layout.SIZE.x - 328.0]
const SIGN_CENTER := Vector3(Layout.SIZE.x * 0.5, 379.0, -116.0)
const SIGN_SIZE := Vector2(248.0, 172.0)

const FOUNDATION := Color("#1c2b37")
const CONCRETE := Color("#435767")
const DECK := Color("#2b414f")
const STEEL := Color("#6d8999")
const RAIL := Color("#8ba8b8")
const MARKING := Color("#adcac6")
const INLAY := Color("#3c777d")
const LIGHT := Color("#7bcbd7")
const AISLE_LIGHT := Color("#d7ae74")
const SEATS := [Color("#234658"), Color("#284f64"), Color("#2e5565"), Color("#234f65")]
const SHIRTS := [Color("#eba474"), Color("#66aa9e"), Color("#668ab8"), Color("#d2bc82"), Color("#a67b9b"), Color("#bfcbd3")]
const SKIN := [Color("#e8b687"), Color("#cc915f"), Color("#9c6648"), Color("#edc5a0")]
const HAIR := [Color("#282b39"), Color("#4b3430"), Color("#846245"), Color("#3d4455")]
const FACES := [[0, 1, 2, 3], [4, 7, 6, 5], [0, 4, 5, 1], [3, 2, 6, 7], [0, 3, 7, 4], [1, 5, 6, 2]]
const NORMALS := [Vector3.DOWN, Vector3.UP, Vector3.FORWARD, Vector3.BACK, Vector3.LEFT, Vector3.RIGHT]

static var _themes: Dictionary = {}

@export var gym_name := DEFAULT_GYM_NAME
@export var dusk := false

var _architecture: Array[ArrayMesh] = []
var _court: PlaneMesh
var _environment: Environment
var _hall: Dictionary = {}
var _hall_lights: Array[OmniLight3D] = []
var _hall_time := 0.0

var screens: Array[ArenaScreen] = []
var _structure: SurfaceTool
var _trim: SurfaceTool
var _court_surface: ShaderMaterial


func _ready() -> void:
	if _themes.has(dusk):
		var resources: Dictionary = _themes[dusk]
		_architecture = resources.architecture
		_court = resources.court
		_environment = resources.environment
		_hall = resources.get("hall", {})
	else:
		_build_resources()
		_themes[dusk] = {"architecture": _architecture, "court": _court, "environment": _environment, "hall": _hall}
	var names := ["Structure", "RearGrandstand", "WestGrandstand", "EastGrandstand"]
	for index in range(_architecture.size()):
		var structure := MeshInstance3D.new()
		structure.name = names[index]
		structure.mesh = _architecture[index]
		structure.layers = 1 << index
		add_child(structure)
	_build_displays()

	var court := MeshInstance3D.new()
	court.name = "Court"
	court.mesh = _court
	_court_surface = _court.material.duplicate() as ShaderMaterial
	court.material_override = _court_surface
	court.position = Vector3(Layout.SIZE.x * 0.5, 0.06, Layout.SIZE.y * 0.5)
	court.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(court)
	if dusk:
		_add_court_emblem()

	var environment := WorldEnvironment.new()
	environment.environment = _environment
	add_child(environment)
	var key := DirectionalLight3D.new()
	key.name = "ArenaLight"
	key.rotation_degrees = Vector3(-54.0, -32.0, 0.0)
	key.light_color = Color("#ded3ff") if dusk else Color("#f2f8fc")
	key.light_energy = 0.80 if dusk else 0.94
	key.shadow_enabled = true
	key.directional_shadow_max_distance = 5100.0
	add_child(key)
	if dusk and not _hall.is_empty():
		for point: Vector3 in _hall.lights:
			var lamp := OmniLight3D.new()
			lamp.name = "HallLamp%d" % _hall_lights.size()
			lamp.position = point
			lamp.light_color = _hall.light_color
			lamp.light_energy = _hall.light_energy
			lamp.omni_range = _hall.light_range
			lamp.omni_attenuation = 1.1
			lamp.shadow_enabled = false
			add_child(lamp)
			_hall_lights.append(lamp)


func _process(delta: float) -> void:
	if _hall_lights.is_empty():
		return
	_hall_time += delta
	var flicker := 0.86 + 0.08 * sin(_hall_time * 11.0) + 0.06 * sin(_hall_time * 23.7 + 1.3)
	for index in range(_hall_lights.size()):
		_hall_lights[index].light_energy = _hall.light_energy * (flicker + 0.04 * sin(_hall_time * 7.0 + index * 2.1))
	var flame: StandardMaterial3D = _hall.flame_material
	flame.albedo_color = Color(flicker, flicker, flicker)
	_court_surface.set_shader_parameter("rune_pulse", 0.5 + 0.5 * sin(_hall_time * 1.6))


func _add_court_emblem() -> void:
	var material := StandardMaterial3D.new()
	material.albedo_texture = ArenaIcons.pokeball_icon()
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	var plane := PlaneMesh.new()
	plane.size = Vector2(142.0, 142.0)
	plane.material = material
	var emblem := MeshInstance3D.new()
	emblem.name = "PokeballEmblem"
	emblem.mesh = plane
	emblem.position = Vector3(Layout.SIZE.x * 0.5, 0.25, Layout.SIZE.y * 0.5)
	emblem.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(emblem)


func set_earthquake(age: int) -> void:
	var strength := 0.0 if age < 0 else 1.0 - smoothstep(0.0, 20.0, float(age))
	_court_surface.set_shader_parameter("quake_strength", strength)
	_court_surface.set_shader_parameter("quake_time", float(age) * 0.88)


func _build_resources() -> void:
	if dusk:
		_hall = CastleHall.new().build()
		_architecture = _hall.architecture
		_court = _hall.court
		_environment = _hall.environment
		return
	var concrete := StandardMaterial3D.new()
	concrete.vertex_color_use_as_albedo = true
	concrete.vertex_color_is_srgb = true
	concrete.roughness = 0.86
	var emissive := StandardMaterial3D.new()
	emissive.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	emissive.vertex_color_use_as_albedo = true
	emissive.vertex_color_is_srgb = true
	_begin_architecture()
	_build_base()
	_build_stands(false)
	_build_side(1.0)
	_build_side(-1.0)
	_build_markings()
	_commit_architecture(concrete, emissive)
	_begin_architecture()
	_build_stands(true)
	_build_rear_wall()
	_build_gate()
	_build_display_frames()
	if dusk:
		_build_dusk_architecture()
	_commit_architecture(concrete, emissive)
	for side: float in [1.0, -1.0]:
		_begin_architecture()
		_build_side_grandstand(side)
		_commit_architecture(concrete, emissive)
	_structure = null
	_trim = null

	var surface := ShaderMaterial.new()
	surface.shader = COURT_SHADER
	_court = PlaneMesh.new()
	_court.size = Layout.STAND_OPENING.size + Vector2(35.0, 30.0)
	surface.set_shader_parameter("court_size", _court.size)
	surface.set_shader_parameter("battle_half_size", Layout.FLOOR.size * 0.5)
	if dusk:
		surface.set_shader_parameter("court_tint", Vector3(0.103, 0.094, 0.145))
	_court.material = surface

	_environment = Environment.new()
	_environment.background_mode = Environment.BG_COLOR
	_environment.background_color = Color("#2b2552") if dusk else Color("#bfe4fb")
	_environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_environment.ambient_light_color = Color("#b2a5d4") if dusk else Color("#b6cddb")
	_environment.ambient_light_energy = 0.58 if dusk else 0.53


func _begin_architecture() -> void:
	_structure = SurfaceTool.new()
	_structure.begin(Mesh.PRIMITIVE_TRIANGLES)
	_trim = SurfaceTool.new()
	_trim.begin(Mesh.PRIMITIVE_TRIANGLES)


func _commit_architecture(concrete: Material, lights: Material) -> void:
	_structure.set_material(concrete)
	_structure.index()
	var mesh := _structure.commit()
	_trim.set_material(lights)
	_trim.index()
	_trim.commit(mesh)
	_architecture.append(mesh)


func framing_points() -> PackedVector3Array:
	if dusk:
		return CastleHall.framing_points()
	var points := PackedVector3Array()
	for x: float in [0.0, Layout.SIZE.x]:
		for z: float in [REAR_BASE_Z, Layout.SIZE.y]:
			points.append(Vector3(x, -37.0, z))
	for x: float in [32.0, Layout.SIZE.x - 32.0]:
		points.append(Vector3(x, REAR_CROWN_Y, REAR_CROWN_Z))
		points.append(Vector3(x, 66.0, Layout.SIZE.y - 39.0))
	for x: float in [SIDE_BASE_X, Layout.SIZE.x - SIDE_BASE_X]:
		points.append(Vector3(x, REAR_CROWN_Y, REAR_CROWN_Z))
		points.append(Vector3(x, 257.0, 168.0))
		points.append(Vector3(x, 126.0, 1058.0))
		for z: float in [REAR_BASE_Z, 1120.0]:
			points.append(Vector3(x, -35.0, z))
	for x: float in SCREEN_X:
		for side: float in [-1.0, 1.0]:
			points.append(Vector3(x + side * (ArenaScreen.PANEL_SIZE.x * 0.5 + 15.0),
				SCREEN_CENTER_Y + ArenaScreen.PANEL_SIZE.y * 0.5 + 12.0, SCREEN_FACE_Z - 30.0))
	for edge: float in [-1.0, 1.0]:
		points.append(SIGN_CENTER + Vector3(edge * (SIGN_SIZE.x * 0.5 + 15.0), SIGN_SIZE.y * 0.5 + 5.0, -22.0))
	return points


func _build_displays() -> void:
	for index in range(SCREEN_X.size()):
		var screen := ArenaScreen.new()
		screen.name = ["PlayerScreen", "OpponentScreen"][index]
		screen.position = Vector3(SCREEN_X[index], SCREEN_CENTER_Y, SCREEN_FACE_Z)
		add_child(screen)
		screens.append(screen)

	var sign := Node3D.new()
	sign.name = "GymSign"
	sign.position = SIGN_CENTER
	add_child(sign)
	var title := Label3D.new()
	title.name = "Title"
	title.text = DUSK_GYM_NAME if dusk else gym_name
	title.font = ArenaScreen.display_font()
	title.font_size = 96
	var max_width := 226.0 if dusk else 209.0
	var max_pixel := 0.40 if dusk else 0.34
	if dusk:
		# 六个字的标题在全景里字高只有十几个像素，加粗才读得清。
		var bold := ArenaScreen.display_font().duplicate() as SystemFont
		bold.font_weight = 700
		title.font = bold
	title.pixel_size = minf(max_pixel, max_width / maxf(1.0, title.font.get_string_size(title.text,
		HORIZONTAL_ALIGNMENT_LEFT, -1, title.font_size).x))
	title.outline_size = 0
	if dusk:
		title.outline_size = 8
		title.outline_modulate = Color("#120f24")
	title.layers = 1 << (Layout.REAR_ARCHITECTURE_LAYER - 1)
	title.modulate = Color("#c8d9fc") if dusk else Color("#ffe1a7")
	title.position = Vector3(0.0, -40.0, 1.0)
	sign.add_child(title)
	if dusk:
		for side: int in [-1, 1]:
			var marker := Label3D.new()
			marker.name = "WestMarker" if side < 0 else "EastMarker"
			marker.text = "西看台" if side < 0 else "东看台"
			marker.font = ArenaScreen.display_font()
			marker.font_size = 80
			marker.pixel_size = 0.28
			marker.outline_size = 0
			marker.modulate = Color("#e2dff9")
			marker.layers = title.layers
			marker.position = Vector3(Layout.SIZE.x * 0.5 + side * 710.0, 89.0, 105.0)
			add_child(marker)


func _build_dusk_architecture() -> void:
	var center := Layout.SIZE.x * 0.5
	# The narrow arches frame the gate and the upper stands from behind.
	for x: float in [center - 793.0, center - 247.0, center + 247.0, center + 793.0]:
		for side: float in [-1.0, 1.0]:
			_box(_structure, Vector3(x + side * 46.0, 255.0, -90.0),
				Vector3(16.0, 128.0, 28.0), STEEL)
			_box(_structure, Vector3(x + side * 23.0, 339.0, -90.0),
				Vector3(14.0, 61.0, 28.0), STEEL, 0.0, side * 0.84)
		_box(_trim, Vector3(x, 324.0, -73.0), Vector3(15.0, 15.0, 3.0), LIGHT, 0.0, PI * 0.25)
		_box(_structure, Vector3(x, 264.0, -79.0), Vector3(43.0, 91.0, 3.0), AISLE_LIGHT.darkened(0.6))
	for side: float in [-1.0, 1.0]:
		var x := center + side * 710.0
		_box(_structure, Vector3(x, 7.0, 91.0), Vector3(127.0, 14.0, 31.0), FOUNDATION)
		_box(_structure, Vector3(x, 38.0, 91.0), Vector3(13.0, 64.0, 15.0), STEEL)
		_box(_structure, Vector3(x, 89.0, 93.0), Vector3(124.0, 42.0, 21.0), DECK)
		_box(_trim, Vector3(x, 108.0, 104.0), Vector3(119.0, 2.2, 1.6), LIGHT)
		_box(_trim, Vector3(x, 70.0, 104.0), Vector3(119.0, 2.2, 1.6), LIGHT)


func _build_display_frames() -> void:
	for index in range(SCREEN_X.size()):
		var x: float = SCREEN_X[index]
		var glow := Color("#70dfc0") if index == 0 else Color("#ff9c7b")
		var extent := ArenaScreen.PANEL_SIZE
		for post: float in [-100.0, 100.0]:
			_box(_structure, Vector3(x + post, SCREEN_CENTER_Y - 97.0, SCREEN_FACE_Z - 19.0),
				Vector3(35.0, 29.0, 33.0), CONCRETE)
		var center := Vector3(x, SCREEN_CENTER_Y, SCREEN_FACE_Z - 15.0)
		_box(_structure, center, Vector3(extent.x + 28.0, extent.y + 24.0, 24.0), FOUNDATION)
		_box(_structure, center + Vector3(0, 0, 5), Vector3(extent.x + 14.0, extent.y + 13.0, 17.0), STEEL.darkened(0.25))
		_box(_structure, center + Vector3(0, 0, 11), Vector3(extent.x + 7.0, extent.y + 6.0, 6.0), Color("#0b1922"))
		for side: float in [-1.0, 1.0]:
			_box(_structure, center + Vector3(side * (extent.x * 0.5 + 10.0), 0.0, -1.0),
				Vector3(10.0, extent.y + 18.0, 31.0), CONCRETE)
			_box(_trim, center + Vector3(side * 122.0, -extent.y * 0.5 - 7.0, 12.5), Vector3(41.0, 2.8, 1.0), glow)

	var x := SIGN_CENTER.x
	for post: float in [-97.0, 97.0]:
		_box(_structure, Vector3(x + post, 335.0, SIGN_CENTER.z - 24.0),
			Vector3(29.0, 217.0, 32.0), STEEL.darkened(0.16))
	var sign_body := SIGN_CENTER - Vector3(0.0, 0.0, 20.0)
	_box(_structure, sign_body, Vector3(SIGN_SIZE.x + 12.0, SIGN_SIZE.y, 34.0), FOUNDATION)
	_box(_structure, sign_body + Vector3(0.0, 0.0, 11.0), Vector3(SIGN_SIZE.x - 18.0, SIGN_SIZE.y - 13.0, 17.0), DECK)
	_box(_structure, sign_body + Vector3(0.0, 83.0, 0.0), Vector3(SIGN_SIZE.x + 30.0, 13.0, 43.0), STEEL)
	_box(_structure, sign_body + Vector3(0.0, -82.0, 1.0), Vector3(SIGN_SIZE.x + 20.0, 9.0, 42.0), STEEL)
	for side: float in [-1.0, 1.0]:
		_box(_structure, sign_body + Vector3(side * 120.0, 0.0, 1.0), Vector3(15.0, 157.0, 41.0), CONCRETE)
		_box(_trim, sign_body + Vector3(side * 107.0, 1.0, 20.0), Vector3(2.4, 129.0, 1.3), AISLE_LIGHT)
	_box(_trim, sign_body + Vector3(0, -15, 20.2), Vector3(183.0, 2.4, 1.4), AISLE_LIGHT)
	_box(_trim, sign_body + Vector3(0, 34, 20.2), Vector3(52.0, 52.0, 2.0), AISLE_LIGHT, 0.0, PI * 0.25)
	_box(_trim, sign_body + Vector3(0, 34, 21.8), Vector3(43.0, 43.0, 1.5), FOUNDATION, 0.0, PI * 0.25)
	_box(_trim, sign_body + Vector3(0, 34, 23.2), Vector3(23.0, 23.0, 1.5), LIGHT, 0.0, PI * 0.25)


func _build_base() -> void:
	var center := Layout.SIZE * 0.5
	var depth := Layout.SIZE.y - REAR_BASE_Z
	_box(_structure, Vector3(center.x, -19.0, Layout.SIZE.y - depth * 0.5), Vector3(Layout.SIZE.x, 34.0, depth), FOUNDATION)
	_box(_structure, Vector3(center.x, -0.5, REAR_BASE_Z * 0.5), Vector3(Layout.SIZE.x - 14.0, 3.0, -REAR_BASE_Z), DECK)
	_box(_structure, Vector3(center.x, -2.0, center.y), Vector3(Layout.SIZE.x - 22.0, 4.0, Layout.SIZE.y - 18.0), DECK)
	for z in [9.0, Layout.SIZE.y - 9.0]:
		_box(_structure, Vector3(center.x, -1.0, z), Vector3(Layout.SIZE.x - 24.0, 11.0, 14.0), CONCRETE)
		_box(_structure, Vector3(center.x, 5.0, z), Vector3(Layout.SIZE.x - 35.0, 2.0, 4.0), STEEL)
		_box(_structure, Vector3(center.x, -12.0, z), Vector3(Layout.SIZE.x - 34.0, 4.0, 18.0), DECK)
		for x in [195.0, 605.0, 1195.0, 1605.0]:
			_box(_structure, Vector3(x, -20.0, z), Vector3(44.0, 12.0, 17.0), FOUNDATION.lightened(0.14))
	for x in [10.0, Layout.SIZE.x - 10.0]:
		_box(_structure, Vector3(x, -1.0, center.y), Vector3(14.0, 11.0, Layout.SIZE.y - 28.0), CONCRETE)
		_box(_structure, Vector3(x, 5.0, center.y), Vector3(4.0, 2.0, Layout.SIZE.y - 40.0), STEEL)


func _build_stands(rear: bool) -> void:
	var side := 1.0 if rear else -1.0
	var edge := Layout.STAND_OPENING.position.y if rear else Layout.STAND_OPENING.end.y
	var rows := 7 if rear else 3
	var rise := 23.0 if rear else 9.0
	var tread := 27.0 if rear else 24.0
	var first_y := 31.0 if rear else 10.0
	var first_depth := 11.0
	var aisles := [48.0, 474.0, 900.0, 1326.0, 1752.0]
	for section in range(aisles.size() - 1):
		var x: float = (aisles[section] + aisles[section + 1]) * 0.5
		var by_gate := rear and section in [1, 2]
		var width := 286.0 if by_gate else 369.0
		var seats := 9 if by_gate else 12
		if by_gate:
			x += -47.0 if section == 1 else 47.0
		for row in range(rows):
			var height := first_y + row * rise
			var z := edge - side * (first_depth + (row + 0.5) * tread)
			_box(_structure, Vector3(x, height * 0.5, z), Vector3(width, height, tread),
				CONCRETE if row % 3 != 1 else CONCRETE.darkened(0.21))
			_box(_structure, Vector3(x, height, z + side * (tread * 0.5 - 1.2)),
				Vector3(width + 1.0, 2.4, 2.8), STEEL)
			for seat in range(seats):
				var sx := x + (seat - (seats - 1) * 0.5) * 30.0
				var color: Color = SEATS[(section * 2 + floori(seat / 4.0) + row) % SEATS.size()]
				_box(_structure, Vector3(sx, height + 2.1, z), Vector3(5.0, 4.2, 12.0), FOUNDATION)
				_box(_structure, Vector3(sx, height + 6.1, z), Vector3(23.0, 4.4, 16.0), color)
				_box(_structure, Vector3(sx, height + 12.9, z - side * 7.2),
					Vector3(23.0, 14.2, 4.6), color.lightened(0.14))
				if rear:
					_spectator(Vector3(sx, height + 7.5, z + 2.0), 0.0, section * 1021 + row * 71 + seat)
		var apron_z := edge - side * 8.0
		_box(_structure, Vector3(x, first_y * 0.43, apron_z), Vector3(width, first_y * 0.86, 5.0), FOUNDATION)
		_box(_trim, Vector3(x, first_y * 0.80, apron_z + side * 2.6),
			Vector3(width - 30.0, 1.5, 1.4), LIGHT.darkened(0.17))
		if rear:
			for panel: float in [-115.0, 0.0, 115.0]:
				_box(_structure, Vector3(x + panel, 10.0, apron_z + 2.8), Vector3(94.0, 16.0, 1.4), DECK)

	for aisle: float in aisles:
		if rear and aisle == Layout.SIZE.x * 0.5:
			continue
		for step in range(rows * 2):
			var depth := tread * 0.5
			var z := edge - side * (first_depth + (step + 0.5) * depth)
			var height := first_y + (step - 1) * rise * 0.5
			_box(_structure, Vector3(aisle, height * 0.5, z), Vector3(52.0, height, depth), CONCRETE.lightened(0.13))
			_box(_structure, Vector3(aisle, height + 0.5, z + side * (depth * 0.5 - 1.2)), Vector3(50.0, 1.1, 2.0), STEEL)
			if step % 2 == 0:
				for offset: float in [-21.0, 21.0]:
					_box(_trim, Vector3(aisle + offset, height + 0.8, z + side * 3.0), Vector3(4.6, 0.8, 5.0), AISLE_LIGHT)

func _build_rear_wall() -> void:
	var x := Layout.SIZE.x * 0.5
	var width := Layout.SIZE.x - 2.0 * SIDE_BASE_X
	_box(_structure, Vector3(x, REAR_CROWN_Y * 0.5, REAR_CROWN_Z),
		Vector3(width, REAR_CROWN_Y, 44.0), Color("#263a51"))
	_box(_structure, Vector3(x, REAR_CROWN_Y - 5.0, REAR_CROWN_Z),
		Vector3(width + 6.0, 10.0, 50.0), STEEL.darkened(0.22))
	_box(_structure, Vector3(x, 183.0, -119.0), Vector3(width, 20.0, 30.0), DECK)
	for bay in range(18):
		var sx := x - width * 0.5 + (bay + 0.5) * width / 18.0
		_box(_structure, Vector3(sx, 278.0, -122.0), Vector3(91.0, 167.0, 7.0), DECK)
		_box(_structure, Vector3(sx - 52.0, 277.0, -126.0), Vector3(9.0, 184.0, 17.0), CONCRETE)
		_box(_trim, Vector3(sx, 370.5, -119.0), Vector3(78.0, 2.2, 5.0), AISLE_LIGHT.darkened(0.26))
	for sx: float in [133.0, 542.0, 745.0, 1055.0, 1258.0, 1667.0]:
		_box(_structure, Vector3(sx, 247.0, -110.0), Vector3(24.0, 172.0, 24.0), CONCRETE)
		_box(_structure, Vector3(sx, 333.0, -109.0), Vector3(34.0, 14.0, 31.0), STEEL)
		_box(_trim, Vector3(sx, 337.0, -92.7), Vector3(14.0, 5.0, 2.0), LIGHT)
	for sx: float in [648.0, 1152.0]:
		_box(_structure, Vector3(sx, 258.0, -111.0), Vector3(46.0, 153.0, 8.0), Color("#64484a"))
		_box(_trim, Vector3(sx, 294.0, -106.0), Vector3(14.0, 14.0, 1.0), AISLE_LIGHT, 0.0, PI * 0.25)


func _build_gate() -> void:
	var x := Layout.SIZE.x * 0.5
	for step in range(8):
		var y := float(step + 1) * 9.5
		var z := 115.0 - step * 14.0
		_box(_structure, Vector3(x, y * 0.5, z), Vector3(181.0, y, 14.0), CONCRETE.lightened(0.1))
		_box(_structure, Vector3(x, y + 0.25, z), Vector3(60.0, 0.5, 13.0), Color("#775652"))
		_box(_structure, Vector3(x, y - 0.9, z + 6.8), Vector3(181.0, 1.8, 1.0), STEEL)
	_box(_structure, Vector3(x, 36.0, -61.0), Vector3(206.0, 72.0, 115.0), FOUNDATION)
	_box(_structure, Vector3(x, 74.0, -59.0), Vector3(200.0, 4.0, 117.0), DECK)
	_box(_structure, Vector3(x, 124.0, -80.0), Vector3(143.0, 96.0, 19.0), Color("#13202b"))
	_box(_structure, Vector3(x, 175.0, -71.0), Vector3(192.0, 13.0, 30.0), STEEL)
	_box(_trim, Vector3(x, 170.5, -54.9), Vector3(132.0, 2.8, 1.8), AISLE_LIGHT)
	for side: float in [-1.0, 1.0]:
		_box(_structure, Vector3(x + side * 80.0, 127.0, -70.0), Vector3(19.0, 104.0, 22.0), CONCRETE)
		_box(_structure, Vector3(x + side * 91.0, 45.0, 33.0), Vector3(13.0, 90.0, 12.0), FOUNDATION)
		_box(_trim, Vector3(x + side * 91.0, 91.0, 33.0), Vector3(9.0, 5.0, 8.0), AISLE_LIGHT)


func _build_side_grandstand(side: float) -> void:
	const ROWS := 5
	const TREAD := 30.0
	var inside := Layout.STAND_OPENING.position.x if side > 0.0 else Layout.STAND_OPENING.end.x
	var outer_x := inside - side * 190.0
	_box(_structure, Vector3(inside - side * 94.0, -19.0, 630.0),
		Vector3(191.0, 34.0, 927.0), FOUNDATION)
	for bank in range(3):
		var z := 296.0 + bank * 302.0
		for row in range(ROWS):
			var height := 31.0 + row * 20.0
			var x := inside - side * (20.0 + (row + 0.5) * TREAD)
			_box(_structure, Vector3(x, height * 0.5, z), Vector3(TREAD, height, 249.0), CONCRETE)
			_box(_structure, Vector3(x + side * 13.8, height, z), Vector3(2.6, 2.3, 249.0), STEEL)
			for seat in range(9):
				var sz := z - 108.0 + seat * 27.0
				var color: Color = SEATS[(bank + floori(seat / 3.0) + row) % SEATS.size()]
				_box(_structure, Vector3(x, height + 4.5, sz), Vector3(17.0, 5.0, 22.0), color)
				_box(_structure, Vector3(x - side * 7.0, height + 11.0, sz), Vector3(4.0, 14.0, 22.0), color.lightened(0.16))
				var yaw := side * PI * 0.5
				_spectator(Vector3(x + side * 2.0, height + 5.5, sz), yaw, row * 113 + bank * 2767 + seat + roundi(side) * 19)
		_box(_structure, Vector3(outer_x, 64.0, z), Vector3(12.0, 128.0, 249.0), DECK)
		_box(_structure, Vector3(outer_x, 129.5, z), Vector3(15.0, 4.0, 252.0), STEEL)
		for post: float in [-120.0, 0.0, 120.0]:
			_box(_structure, Vector3(outer_x - side * 2.0, 69.0, z + post), Vector3(13.0, 135.0, 9.0), CONCRETE)
	for aisle: float in [447.0, 749.0]:
		for step in range(ROWS * 2):
			var height := 21.0 + step * 10.0
			var x := inside - side * (20.0 + (step + 0.5) * TREAD * 0.5)
			_box(_structure, Vector3(x, height * 0.5, aisle), Vector3(15.0, height, 42.0), CONCRETE.lightened(0.18))
			if step % 2 == 0:
				_box(_trim, Vector3(x, height + 0.6, aisle + 15.0), Vector3(5.6, 1.2, 3.8), AISLE_LIGHT)
	# Corner walls frame the arena entrance and stop below the central sign.
	for section in range(3):
		var height := 371.0 - section * 58.0
		var z := -95.0 + 101.0 * section
		_box(_structure, Vector3(outer_x, height * 0.5, z), Vector3(14.0, height, 102.0), DECK)
		_box(_structure, Vector3(outer_x, height - 3.0, z), Vector3(18.0, 7.0, 104.0), STEEL.darkened(0.22))
		_box(_structure, Vector3(outer_x + side * 7.0, height * 0.50, z + 45.0), Vector3(9.0, height, 11.0), CONCRETE)


func _spectator(base: Vector3, yaw: float, seed: int) -> void:
	var variation := posmod(seed * 47 + floori(float(seed) / 3.0) * 5, 251)
	if variation % 7 >= 4:
		return
	var facing := Vector3(sin(yaw), 0.0, cos(yaw))
	var height := 1.0 + float(variation % 4) * 0.08
	var shirt: Color = SHIRTS[variation % SHIRTS.size()]
	var skin: Color = SKIN[floori(variation / 3.0) % SKIN.size()]
	var hair: Color = HAIR[floori(variation / 5.0) % HAIR.size()]
	_box(_structure, base + Vector3.UP * 6.5 * height, Vector3(11.0, 13.0 * height, 6.6), shirt, yaw)
	_box(_structure, base + facing * 1.3 + Vector3.UP * 16.8 * height, Vector3(7.8, 8.0 * height, 7.5), skin, yaw)
	_box(_structure, base + Vector3.UP * 20.5 * height, Vector3(8.7, 3.0, 8.7), hair, yaw)


func _build_side(side: float) -> void:
	var x := Layout.STAND_OPENING.position.x if side > 0.0 else Layout.STAND_OPENING.end.x
	var center := Layout.SIZE.y * 0.5
	_box(_structure, Vector3(x - side * 32.0, 4.0, center), Vector3(61.0, 8.0, 997.0), CONCRETE)
	for z: float in [283.0, 917.0]:
		_box(_structure, Vector3(x - side * 45.0, 12.0, z), Vector3(24.0, 24.0, 312.0), DECK)
		_box(_structure, Vector3(x - side * 47.0, 24.5, z), Vector3(26.0, 2.0, 314.0), STEEL)
		_box(_structure, Vector3(x - side * 7.0, 16.0, z), Vector3(5.0, 5.0, 305.0), RAIL)
		for post in range(7):
			var p := z - 150.0 + post * 50.0
			_box(_structure, Vector3(x - side * 7.0, 9.0, p), Vector3(6.5, 18.0, 5.0), STEEL)
			_box(_structure, Vector3(x - side * 21.0, 5.0, p), Vector3(11.0, 3.0, 18.0), FOUNDATION)
			_box(_trim, Vector3(x - side * 21.0, 6.8, p), Vector3(7.0, 0.6, 9.0), LIGHT)
	for z in [504.0, 696.0]:
		_box(_structure, Vector3(x - side * 26.0, 13.5, z), Vector3(37.0, 27.0, 20.0), FOUNDATION)
		_box(_structure, Vector3(x - side * 26.0, 28.0, z), Vector3(39.0, 3.2, 21.5), STEEL)
		_box(_trim, Vector3(x - side * 8.0, 19.0, z), Vector3(2.0, 5.0, 12.0), LIGHT)
	for line in [-44.0, 44.0]:
		_box(_structure, Vector3(x - side * 34.0, 8.4, center + line), Vector3(38.0, 0.9, 3.6), MARKING)


func _build_markings() -> void:
	var floor := Layout.FLOOR
	var center := floor.get_center()
	for z in [floor.position.y, floor.end.y]:
		_box(_structure, Vector3(center.x, 0.34, z), Vector3(floor.size.x, 0.22, 4.2), MARKING)
		_box(_structure, Vector3(center.x, 0.32, z + (9.0 if z < center.y else -9.0)),
			Vector3(floor.size.x - 16.0, 0.18, 1.8), INLAY)
	for x in [floor.position.x, floor.end.x]:
		_box(_structure, Vector3(x, 0.34, center.y), Vector3(4.2, 0.22, floor.size.y), MARKING)
	for angle in range(4):
		var start := PI * angle * 0.5 + 0.14
		_arc(center, 96.0, 4.8, start, start + 1.28, MARKING)
		_arc(center, 112.0, 2.3, start + 0.25, start + 1.00, INLAY)
	if not dusk:
		_box(_structure, Vector3(center.x, 0.21, center.y), Vector3(40.0, 0.12, 40.0), INLAY, PI * 0.25)
		_box(_structure, Vector3(center.x, 0.36, center.y), Vector3(24.0, 0.14, 24.0), MARKING, PI * 0.25)
		_box(_structure, Vector3(center.x, 0.46, center.y), Vector3(11.0, 0.11, 11.0), INLAY.darkened(0.3), PI * 0.25)
	if dusk:
		for segment in range(8):
			var angle := segment * TAU / 8.0
			_arc(center, 131.0, 2.2, angle + 0.1, angle + 0.69, INLAY)
			var tip := center + Vector2.from_angle(angle) * 152.0
			_box(_structure, Vector3(tip.x, 0.31, tip.y), Vector3(8.0, 0.18, 8.0), MARKING, PI * 0.25)
	for side: float in [-1.0, 1.0]:
		var x := center.x + side * Layout.SPAWN_OFFSET.x
		for offset in [-16.0, 16.0]:
			_box(_structure, Vector3(x + offset, 0.21, center.y), Vector3(8.0, 0.16, 8.0), MARKING, PI * 0.25)
		for z in [floor.position.y + 29.0, floor.end.y - 29.0]:
			var end := center.x + side * (floor.size.x * 0.5 - 31.0)
			_box(_structure, Vector3(end - side * 13.0, 0.24, z), Vector3(30.0, 0.18, 3.0), MARKING)
			var inward := 13.0 if z < center.y else -13.0
			_box(_structure, Vector3(end, 0.24, z + inward), Vector3(3.0, 0.18, 29.0), MARKING)
	for stop in [Vector2(floor.position.y + 10.0, center.y - 134.0),
			Vector2(center.y + 134.0, floor.end.y - 10.0)]:
		_box(_structure, Vector3(center.x, 0.27, (stop.x + stop.y) * 0.5),
			Vector3(2.6, 0.15, stop.y - stop.x), INLAY.lightened(0.13))


func _arc(center: Vector2, radius: float, width: float, start: float, end: float, color: Color) -> void:
	const SEGMENTS := 14
	for index in range(SEGMENTS):
		var first := Vector2.from_angle(lerpf(start, end, float(index) / SEGMENTS))
		var last := Vector2.from_angle(lerpf(start, end, float(index + 1) / SEGMENTS))
		var a := center + first * (radius + width * 0.5)
		var b := center + last * (radius + width * 0.5)
		var c := center + last * (radius - width * 0.5)
		var d := center + first * (radius - width * 0.5)
		_quad(_structure, Vector3(a.x, 0.37, a.y), Vector3(d.x, 0.37, d.y),
			Vector3(c.x, 0.37, c.y), Vector3(b.x, 0.37, b.y), Vector3.UP, color)


func _box(surface: SurfaceTool, center: Vector3, size: Vector3, color: Color, yaw := 0.0, roll := 0.0) -> void:
	var half := size * 0.5
	var transform := Transform3D(Basis.from_euler(Vector3(0.0, yaw, roll)), center)
	var vertices := PackedVector3Array([
		transform * Vector3(-half.x, -half.y, -half.z),
		transform * Vector3(half.x, -half.y, -half.z),
		transform * Vector3(half.x, -half.y, half.z),
		transform * Vector3(-half.x, -half.y, half.z),
		transform * Vector3(-half.x, half.y, -half.z),
		transform * Vector3(half.x, half.y, -half.z),
		transform * Vector3(half.x, half.y, half.z),
		transform * Vector3(-half.x, half.y, half.z),
	])
	for index in range(FACES.size()):
		var face: Array = FACES[index]
		_quad(surface, vertices[face[0]], vertices[face[1]], vertices[face[2]], vertices[face[3]],
			transform.basis * NORMALS[index], color)


func _quad(surface: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, normal: Vector3, color: Color) -> void:
	if dusk:
		var value := color.get_luminance()
		if surface == _trim:
			color = Color("#335278").lerp(Color("#aef4e8"), value) if color.b > color.r else (
				Color("#533f78").lerp(Color("#cda9f2"), value))
		else:
			var stone := Color("#3c344c") if color.r < color.b else Color("#4d3b58")
			color = Color("#11101c").lerp(stone.lightened(0.4), value * 0.86)
	# Godot's front faces are wound clockwise.
	for point in [a, c, b, a, d, c]:
		surface.set_normal(normal)
		surface.set_color(color)
		surface.add_vertex(point)
