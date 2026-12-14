extends RefCounted
## 暮影古堡殿堂 —— 暮影主题场地的建筑、地面、材质与灯光。
##
## 战斗空间（arena_art.gd）、屏幕与标牌位置、节点名与四层网格分层都沿用
## training_arena_3d.gd 的约定，这里只决定"长什么样"。
##
## 网格分四组提交，顺序与 training_arena_3d.gd 的节点名一一对应：
## Structure / RearGrandstand / WestGrandstand / EastGrandstand。

const Layout = preload("res://scenes/playtest/arena_art.gd")
const ArenaScreen = preload("res://scenes/playtest/arena_screen.gd")
const COURT_SHADER = preload("res://assets/arenas/castle-court.gdshader")
const STONE_ALBEDO := preload("res://assets/arenas/hall/stone_albedo.png")
const STONE_NORMAL := preload("res://assets/arenas/hall/stone_normal.png")
const RELIEF_ALBEDO := preload("res://assets/arenas/hall/relief_albedo.png")
const RELIEF_NORMAL := preload("res://assets/arenas/hall/relief_normal.png")
const FRIEZE_ALBEDO := preload("res://assets/arenas/hall/frieze_albedo.png")
const FRIEZE_NORMAL := preload("res://assets/arenas/hall/frieze_normal.png")
const COURT_RUNES := preload("res://assets/arenas/hall/court_runes.png")
const COURT_MEANDER := preload("res://assets/arenas/hall/court_meander.png")
const COURT_SIGIL := preload("res://assets/arenas/hall/court_sigil.png")
const BANNER_TEXTURE := preload("res://assets/arenas/hall/banner.png")
const GLASS_TEXTURE := preload("res://assets/arenas/hall/glass.png")

const SURFACES := ["stone", "plain", "relief", "frieze", "brass", "glow", "glass", "banner", "flame"]
const FACES := [[0, 1, 2, 3], [4, 7, 6, 5], [0, 4, 5, 1], [3, 2, 6, 7], [0, 3, 7, 4], [1, 5, 6, 2]]
const NORMALS := [Vector3.DOWN, Vector3.UP, Vector3.FORWARD, Vector3.BACK, Vector3.LEFT, Vector3.RIGHT]

const CENTER_X := 900.0
const REAR_BASE_Z := -188.0
const REAR_BODY_Z := -146.0
const REAR_FACE_Z := -124.0
const REAR_HALF := 1019.0
const WALL_TOP := 400.0
const MERLON_TOP := 424.0
const SIDE_BASE_X := -119.0
const SIDE_WALL_TOP := 152.0
const SIDE_CORNER_TOP := 280.0
const SCREEN_X := [328.0, 1472.0]
const SCREEN_CENTER_Y := 293.0
const SCREEN_FACE_Z := -113.0
const SIGN_CENTER := Vector3(900.0, 379.0, -116.0)
const SIGN_SIZE := Vector2(248.0, 172.0)
const GATE_HALF := 120.0
const GATE_WIDTH := 130.0
const GATE_SPRING_Y := 120.0
const GATE_FACTOR := 0.75
const PIER_OFFSET := 132.0
const PIER_TOP := 246.0
const PILASTERS := [-95.0, 150.0, 506.0, 640.0, 1160.0, 1294.0, 1650.0, 1895.0]
const AISLES := [48.0, 474.0, 900.0, 1326.0, 1752.0]
const FIRST_DEPTH := 11.0
const RELIEF_TILE := 160.0

const STONE_DEEP := Color("#221e36")
const STONE := Color("#3d3658")
const STONE_MID := Color("#4c4470")
const STONE_LIGHT := Color("#6e6494")
const STONE_WARM := Color("#57465a")
const IRON := Color("#141320")
const BRASS_DARK := Color("#8f6c3c")
const BRASS := Color("#cfa25a")
const BRASS_LIGHT := Color("#f2d48e")
const BRONZE := Color("#6a5338")
const GLOW_CYAN := Color("#7fd6e8")
const GLOW_VIOLET := Color("#a98cf0")
const FIRE := Color("#ff9d52")
const FIRE_CORE := Color("#fff0c4")
const RUNNER := Color("#5c1b28")
const SEATS := [Color("#2c2a4c"), Color("#37315e"), Color("#403668"), Color("#2b3554")]
const SHIRTS := [Color("#6d5a7a"), Color("#4f6a7a"), Color("#7a6a52"), Color("#5a7a6a"), Color("#7a5a6a"), Color("#85859a")]
const SKIN := [Color("#b08f78"), Color("#8f6a55"), Color("#6d4a3a"), Color("#c2a28a")]
const HAIR := [Color("#1d1c28"), Color("#33262a"), Color("#5a4636"), Color("#2a3040")]

var _materials: Dictionary = {}
var _surfaces: Dictionary = {}
var _used: Dictionary = {}
var _lights: Array[Vector3] = []


# --------------------------------------------------------------------------- 入口

func build() -> Dictionary:
	_materials = _make_materials()
	var meshes: Array[ArrayMesh] = []
	_begin()
	_build_base()
	_build_stands(false)
	_build_rails(1.0)
	_build_rails(-1.0)
	meshes.append(_commit())
	_begin()
	_build_stands(true)
	_build_gate_stairs()
	_build_rear_wall()
	_build_gate_house()
	_build_screen_frames()
	_build_sign()
	meshes.append(_commit())
	for side: float in [1.0, -1.0]:
		_begin()
		_build_side_grandstand(side)
		meshes.append(_commit())
	_surfaces = {}
	return {
		"architecture": meshes,
		"court": _make_court(),
		"environment": _make_environment(),
		"lights": _lights,
		"flame_material": _materials["flame"],
		"light_color": Color("#ffb066"),
		"light_energy": 3.6,
		"light_range": 720.0,
	}


static func framing_points() -> PackedVector3Array:
	## 殿堂的外轮廓包络，供镜头取景使用。
	var points := PackedVector3Array()
	for x: float in [0.0, Layout.SIZE.x]:
		for z: float in [REAR_BASE_Z, Layout.SIZE.y]:
			points.append(Vector3(x, -37.0, z))
	for x: float in [32.0, Layout.SIZE.x - 32.0]:
		points.append(Vector3(x, MERLON_TOP, REAR_FACE_Z))
		points.append(Vector3(x, 66.0, Layout.SIZE.y - 39.0))
	for x: float in [SIDE_BASE_X, Layout.SIZE.x - SIDE_BASE_X]:
		points.append(Vector3(x, MERLON_TOP, REAR_FACE_Z))
		points.append(Vector3(x, SIDE_CORNER_TOP, 168.0))
		points.append(Vector3(x, SIDE_WALL_TOP, 1058.0))
		for z: float in [REAR_BASE_Z, 1120.0]:
			points.append(Vector3(x, -35.0, z))
	for x: float in SCREEN_X:
		for side: float in [-1.0, 1.0]:
			points.append(Vector3(x + side * (ArenaScreen.PANEL_SIZE.x * 0.5 + 15.0),
				SCREEN_CENTER_Y + ArenaScreen.PANEL_SIZE.y * 0.5 + 12.0, SCREEN_FACE_Z - 30.0))
	for edge: float in [-1.0, 1.0]:
		points.append(SIGN_CENTER + Vector3(edge * (SIGN_SIZE.x * 0.5 + 15.0), SIGN_SIZE.y * 0.5 + 5.0, -22.0))
	return points


# --------------------------------------------------------------------------- 材质与场景

func _make_materials() -> Dictionary:
	var stone := StandardMaterial3D.new()
	stone.vertex_color_use_as_albedo = true
	stone.vertex_color_is_srgb = true
	stone.albedo_texture = STONE_ALBEDO
	stone.normal_enabled = true
	stone.normal_texture = STONE_NORMAL
	stone.normal_scale = 1.15
	stone.uv1_triplanar = true
	stone.uv1_world_triplanar = true
	stone.uv1_scale = Vector3.ONE * (1.0 / 172.0)
	stone.roughness = 0.88
	stone.metallic_specular = 0.24

	var plain := StandardMaterial3D.new()
	plain.vertex_color_use_as_albedo = true
	plain.vertex_color_is_srgb = true
	plain.roughness = 0.9
	plain.metallic_specular = 0.2

	var relief := _uv_material(RELIEF_ALBEDO, RELIEF_NORMAL, 1.35)
	var frieze := _uv_material(FRIEZE_ALBEDO, FRIEZE_NORMAL, 1.35)

	var brass := StandardMaterial3D.new()
	brass.vertex_color_use_as_albedo = true
	brass.vertex_color_is_srgb = true
	brass.metallic = 0.72
	brass.roughness = 0.36
	brass.emission_enabled = true
	brass.emission = Color("#3a2a12")

	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.vertex_color_use_as_albedo = true
	glow.vertex_color_is_srgb = true

	var glass := StandardMaterial3D.new()
	glass.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glass.vertex_color_use_as_albedo = true
	glass.vertex_color_is_srgb = true
	glass.albedo_texture = GLASS_TEXTURE

	var banner := StandardMaterial3D.new()
	banner.vertex_color_use_as_albedo = true
	banner.vertex_color_is_srgb = true
	banner.albedo_texture = BANNER_TEXTURE
	banner.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	banner.alpha_scissor_threshold = 0.5
	banner.cull_mode = BaseMaterial3D.CULL_DISABLED
	banner.roughness = 0.82

	var flame := StandardMaterial3D.new()
	flame.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	flame.vertex_color_use_as_albedo = true
	flame.vertex_color_is_srgb = true

	return {"stone": stone, "plain": plain, "relief": relief, "frieze": frieze, "brass": brass,
		"glow": glow, "glass": glass, "banner": banner, "flame": flame}


func _uv_material(albedo: Texture2D, normal: Texture2D, normal_scale: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.vertex_color_is_srgb = true
	material.albedo_texture = albedo
	material.normal_enabled = true
	material.normal_texture = normal
	material.normal_scale = normal_scale
	material.roughness = 0.82
	material.metallic_specular = 0.3
	return material


func _make_court() -> PlaneMesh:
	var surface := ShaderMaterial.new()
	surface.shader = COURT_SHADER
	var court := PlaneMesh.new()
	court.size = Layout.STAND_OPENING.size + Vector2(35.0, 30.0)
	surface.set_shader_parameter("court_size", court.size)
	surface.set_shader_parameter("battle_half_size", Layout.FLOOR.size * 0.5)
	surface.set_shader_parameter("court_tint", Vector3(0.103, 0.094, 0.145))
	surface.set_shader_parameter("runes", COURT_RUNES)
	surface.set_shader_parameter("meander", COURT_MEANDER)
	surface.set_shader_parameter("sigil", COURT_SIGIL)
	court.material = surface
	return court


func _make_environment() -> Environment:
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color("#2b2552")
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("#b2a5d4")
	environment.ambient_light_energy = 0.58
	environment.fog_enabled = true
	environment.fog_light_color = Color("#1a1530")
	environment.fog_density = 0.00007
	environment.glow_enabled = true
	environment.glow_intensity = 0.55
	environment.glow_bloom = 0.08
	environment.glow_hdr_threshold = 0.85
	return environment


# --------------------------------------------------------------------------- 网格提交

func _begin() -> void:
	_surfaces = {}
	_used = {}
	for key: String in SURFACES:
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		_surfaces[key] = tool


func _commit() -> ArrayMesh:
	var mesh := ArrayMesh.new()
	for key: String in SURFACES:
		if not _used.get(key, false):
			continue
		var tool: SurfaceTool = _surfaces[key]
		tool.set_material(_materials[key])
		tool.index()
		tool.commit(mesh)
	return mesh


# --------------------------------------------------------------------------- 基础构件

func _frame(origin: Vector3, yaw: float) -> Transform3D:
	## 墙面局部坐标：局部 XY 是墙面，局部 +Z 朝向场内。
	return Transform3D(Basis(Vector3.UP, yaw), origin)


func _box(key: String, center: Vector3, size: Vector3, color: Color, yaw := 0.0, roll := 0.0) -> void:
	_box_xf(key, Transform3D.IDENTITY, center, size, color, yaw, roll)


func _box_xf(key: String, frame: Transform3D, center: Vector3, size: Vector3, color: Color,
		yaw := 0.0, roll := 0.0) -> void:
	var half := size * 0.5
	var transform := frame * Transform3D(Basis.from_euler(Vector3(0.0, yaw, roll)), center)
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
		_quad(key, vertices[face[0]], vertices[face[1]], vertices[face[2]], vertices[face[3]],
			transform.basis * NORMALS[index], color)


func _quad(key: String, a: Vector3, b: Vector3, c: Vector3, d: Vector3, normal: Vector3, color: Color,
		uvs := PackedVector2Array()) -> void:
	var tool: SurfaceTool = _surfaces[key]
	_used[key] = true
	# Godot 的正面是顺时针缠绕。
	var points := [a, c, b, a, d, c]
	var order := [0, 2, 1, 0, 3, 2]
	for index in range(points.size()):
		tool.set_normal(normal)
		tool.set_color(color)
		# 同一个网格里的所有面都必须带 UV，否则 Godot 会拒绝追加表面。
		tool.set_uv(uvs[order[index]] if uvs.size() == 4 else Vector2.ZERO)
		tool.add_vertex(points[index])


func _tri(key: String, a: Vector3, b: Vector3, c: Vector3, normal: Vector3, color: Color,
		uvs := PackedVector2Array()) -> void:
	var tool: SurfaceTool = _surfaces[key]
	_used[key] = true
	var points := [a, b, c]
	for index in range(3):
		tool.set_normal(normal)
		tool.set_color(color)
		tool.set_uv(uvs[index] if uvs.size() == 3 else Vector2.ZERO)
		tool.add_vertex(points[index])


func _panel(key: String, frame: Transform3D, x0: float, y0: float, x1: float, y1: float, z: float,
		color: Color, uv_scale := Vector2.ONE, uv_offset := Vector2.ZERO) -> void:
	## 墙面上的矩形面片，UV 按世界尺寸平铺。
	var normal := frame.basis * Vector3(0.0, 0.0, 1.0)
	var uvs := PackedVector2Array([
		Vector2(uv_offset.x + x0 * uv_scale.x, uv_offset.y - y0 * uv_scale.y),
		Vector2(uv_offset.x + x1 * uv_scale.x, uv_offset.y - y0 * uv_scale.y),
		Vector2(uv_offset.x + x1 * uv_scale.x, uv_offset.y - y1 * uv_scale.y),
		Vector2(uv_offset.x + x0 * uv_scale.x, uv_offset.y - y1 * uv_scale.y),
	])
	_quad(key, frame * Vector3(x0, y0, z), frame * Vector3(x1, y0, z), frame * Vector3(x1, y1, z),
		frame * Vector3(x0, y1, z), normal, color, uvs)


func _panel_uv(key: String, frame: Transform3D, x0: float, y0: float, x1: float, y1: float, z: float,
		color: Color, uv: Rect2) -> void:
	## 整张贴图铺满一个矩形面片：面片下缘对应贴图下缘。
	var normal := frame.basis * Vector3(0.0, 0.0, 1.0)
	var uvs := PackedVector2Array([
		Vector2(uv.position.x, uv.end.y), uv.end, Vector2(uv.end.x, uv.position.y), uv.position,
	])
	_quad(key, frame * Vector3(x0, y0, z), frame * Vector3(x1, y0, z), frame * Vector3(x1, y1, z),
		frame * Vector3(x0, y1, z), normal, color, uvs)


func _frieze_panel(frame: Transform3D, x0: float, y0: float, x1: float, y1: float, z: float, color: Color) -> void:
	var height := maxf(1.0, y1 - y0)
	_panel("frieze", frame, x0, y0, x1, y1, z, color, Vector2(1.0 / (height * 4.0), 1.0 / height),
		Vector2(0.0, 1.0 + y0 / height))


func _relief_panel(frame: Transform3D, x0: float, y0: float, x1: float, y1: float, z: float, color: Color) -> void:
	_panel("relief", frame, x0, y0, x1, y1, z, color, Vector2.ONE * (1.0 / RELIEF_TILE))


# --------------------------------------------------------------------------- 尖拱

func _arch_points(cx: float, spring_y: float, width: float, factor: float, offset: float,
		segments: int) -> PackedVector2Array:
	## 从左起拱点沿尖拱走到右起拱点，offset 是相对拱洞边缘的外扩量。
	var half := width * 0.5
	var radius := width * factor
	var apex := acos(clampf(half / radius - 1.0, -1.0, 1.0))
	var points := PackedVector2Array()
	for index in range(segments + 1):
		var phi := lerpf(PI, apex, float(index) / segments)
		points.append(Vector2(cx - half + radius, spring_y) + Vector2(cos(phi), sin(phi)) * (radius + offset))
	for index in range(1, segments + 1):
		var phi := lerpf(PI - apex, 0.0, float(index) / segments)
		points.append(Vector2(cx + half - radius, spring_y) + Vector2(cos(phi), sin(phi)) * (radius + offset))
	return points


func _arch_height(x: float, cx: float, spring_y: float, width: float, factor: float) -> float:
	var half := width * 0.5
	var radius := width * factor
	var center := (cx - half + radius) if x < cx else (cx + half - radius)
	return spring_y + sqrt(maxf(0.0, radius * radius - (x - center) * (x - center)))


func _arch_half_width(y: float, cx: float, spring_y: float, width: float, factor: float) -> float:
	if y <= spring_y:
		return width * 0.5
	var radius := width * factor
	var center := cx - width * 0.5 + radius
	return cx - (center - sqrt(maxf(0.0, radius * radius - (y - spring_y) * (y - spring_y))))


func _arch_ring(key: String, frame: Transform3D, cx: float, spring_y: float, width: float, factor: float,
		thickness: float, depth: float, z: float, color: Color, segments := 6) -> void:
	## 用分段拱石拼出尖拱券。
	var points := _arch_points(cx, spring_y, width, factor, thickness * 0.5, segments)
	for index in range(points.size() - 1):
		var a := points[index]
		var b := points[index + 1]
		var direction := b - a
		_box_xf(key, frame, Vector3((a.x + b.x) * 0.5, (a.y + b.y) * 0.5, z),
			Vector3(direction.length() + 1.5, thickness, depth), color, 0.0, atan2(direction.y, direction.x))


func _arch_fill(key: String, frame: Transform3D, cx: float, y0: float, spring_y: float, width: float,
		factor: float, z: float, color: Color, segments := 6, uv := Rect2()) -> void:
	## 拱洞内的填充面。给出 uv 时按矩形把贴图铺满拱洞。
	var normal := frame.basis * Vector3(0.0, 0.0, 1.0)
	var half := width * 0.5
	var top := _arch_height(cx, cx, spring_y, width, factor)
	var mapped := uv.size.x > 0.0
	if mapped:
		var rect_bottom := uv.end.y
		var rect_top := uv.end.y - uv.size.y * (spring_y - y0) / maxf(1.0, top - y0)
		_panel_uv(key, frame, cx - half, y0, cx + half, spring_y, z, color,
			Rect2(uv.position.x, rect_top, uv.size.x, rect_bottom - rect_top))
	else:
		_panel(key, frame, cx - half, y0, cx + half, spring_y, z, color)
	var points := _arch_points(cx, spring_y, width, factor, 0.0, segments)
	var origin := Vector2(cx, spring_y)
	for index in range(points.size() - 1):
		var a := points[index]
		var b := points[index + 1]
		var uvs := PackedVector2Array()
		if mapped:
			uvs = PackedVector2Array([_arch_uv(origin, cx, half, y0, top, uv), _arch_uv(a, cx, half, y0, top, uv),
				_arch_uv(b, cx, half, y0, top, uv)])
		_tri(key, frame * Vector3(origin.x, origin.y, z), frame * Vector3(a.x, a.y, z),
			frame * Vector3(b.x, b.y, z), normal, color, uvs)


func _arch_uv(point: Vector2, cx: float, half: float, y0: float, top: float, uv: Rect2) -> Vector2:
	return Vector2(uv.position.x + uv.size.x * (point.x - cx + half) / (half * 2.0),
		uv.end.y - uv.size.y * (point.y - y0) / maxf(1.0, top - y0))


func _lancet(frame: Transform3D, cx: float, y0: float, spring_y: float, width: float, factor: float) -> void:
	## 尖拱高窗：冷光彩窗 + 石框 + 窗台。
	_arch_fill("glass", frame, cx, y0, spring_y, width, factor, 0.8, Color.WHITE, 6, Rect2(0.0, 0.0, 1.0, 1.0))
	_arch_ring("stone", frame, cx, spring_y, width, factor, 10.0, 8.0, 4.0, STONE_LIGHT, 6)
	_box_xf("stone", frame, Vector3(cx, y0 - 5.0, 5.0), Vector3(width + 28.0, 10.0, 10.0), STONE_LIGHT)
	_box_xf("brass", frame, Vector3(cx, y0 - 11.0, 4.0), Vector3(width + 16.0, 2.4, 8.0), BRASS_DARK)


func _pilaster(frame: Transform3D, x: float, y0: float, y1: float) -> void:
	_box_xf("stone", frame, Vector3(x, y0 + 8.0, 6.0), Vector3(36.0, 16.0, 12.0), STONE_LIGHT)
	var shaft_bottom := y0 + 16.0
	var shaft_top := y1 - 26.0
	_box_xf("stone", frame, Vector3(x, (shaft_bottom + shaft_top) * 0.5, 5.0),
		Vector3(26.0, shaft_top - shaft_bottom, 10.0), STONE_MID)
	_box_xf("brass", frame, Vector3(x, (shaft_bottom + shaft_top) * 0.5, 10.2),
		Vector3(3.0, shaft_top - shaft_bottom - 24.0, 1.2), BRASS_DARK)
	_box_xf("stone", frame, Vector3(x, y1 - 17.0, 6.0), Vector3(34.0, 18.0, 12.0), STONE_LIGHT)
	_box_xf("brass", frame, Vector3(x, y1 - 4.0, 7.0), Vector3(40.0, 8.0, 14.0), BRASS)


func _banner(frame: Transform3D, cx: float, y_top: float, width: float, height: float) -> void:
	var half := width * 0.5
	_panel_uv("banner", frame, cx - half, y_top - height, cx + half, y_top, 3.0, Color.WHITE, Rect2(0.0, 0.0, 1.0, 1.0))
	_box_xf("brass", frame, Vector3(cx, y_top + 2.5, 4.0), Vector3(width + 18.0, 5.0, 6.0), BRASS)
	for side: float in [-1.0, 1.0]:
		_box_xf("brass", frame, Vector3(cx + side * (half + 5.0), y_top + 2.5, 4.0), Vector3(7.0, 9.0, 8.0), BRASS_LIGHT)


func _flame(base: Vector3) -> void:
	_box("flame", base + Vector3(0.0, 9.0, 0.0), Vector3(16.0, 18.0, 16.0), FIRE)
	_box("flame", base + Vector3(0.0, 23.0, 0.0), Vector3(11.0, 16.0, 11.0), FIRE_CORE, PI * 0.25)
	_box("flame", base + Vector3(0.0, 35.0, 0.0), Vector3(6.5, 12.0, 6.5), FIRE_CORE, PI * 0.25)


# --------------------------------------------------------------------------- 基座与看台

func _build_base() -> void:
	var center := Layout.SIZE * 0.5
	var depth := Layout.SIZE.y - REAR_BASE_Z
	_box("stone", Vector3(center.x, -19.0, Layout.SIZE.y - depth * 0.5),
		Vector3(Layout.SIZE.x, 34.0, depth), STONE_DEEP)
	_box("stone", Vector3(center.x, -0.5, REAR_BASE_Z * 0.5),
		Vector3(Layout.SIZE.x - 14.0, 3.0, -REAR_BASE_Z), STONE_DEEP)
	_box("stone", Vector3(center.x, -2.0, center.y),
		Vector3(Layout.SIZE.x - 22.0, 4.0, Layout.SIZE.y - 18.0), STONE_DEEP)
	for z: float in [9.0, Layout.SIZE.y - 9.0]:
		_box("stone", Vector3(center.x, -1.0, z), Vector3(Layout.SIZE.x - 24.0, 11.0, 14.0), STONE)
		_box("brass", Vector3(center.x, 5.0, z), Vector3(Layout.SIZE.x - 35.0, 2.0, 4.0), BRASS_DARK)
		_box("stone", Vector3(center.x, -12.0, z), Vector3(Layout.SIZE.x - 34.0, 4.0, 18.0), STONE_DEEP)
		for x: float in [195.0, 605.0, 1195.0, 1605.0]:
			_box("stone", Vector3(x, -20.0, z), Vector3(44.0, 12.0, 17.0), STONE)
	for x: float in [10.0, Layout.SIZE.x - 10.0]:
		_box("stone", Vector3(x, -1.0, center.y), Vector3(14.0, 11.0, Layout.SIZE.y - 28.0), STONE)
		_box("brass", Vector3(x, 5.0, center.y), Vector3(4.0, 2.0, Layout.SIZE.y - 40.0), BRASS_DARK)


func _build_stands(rear: bool) -> void:
	var side := 1.0 if rear else -1.0
	var edge := Layout.STAND_OPENING.position.y if rear else Layout.STAND_OPENING.end.y
	var rows := 7 if rear else 3
	var rise := 23.0 if rear else 9.0
	var tread := 27.0 if rear else 24.0
	var first_y := 31.0 if rear else 10.0
	for section in range(AISLES.size() - 1):
		var x: float = (AISLES[section] + AISLES[section + 1]) * 0.5
		var by_gate := rear and section in [1, 2]
		var width := 286.0 if by_gate else 369.0
		var seats := 9 if by_gate else 12
		if by_gate:
			x += -47.0 if section == 1 else 47.0
		for row in range(rows):
			var height := first_y + row * rise
			var z := edge - side * (FIRST_DEPTH + (row + 0.5) * tread)
			_box("stone", Vector3(x, height * 0.5, z), Vector3(width, height, tread),
				STONE if row % 2 == 0 else STONE_MID)
			_box("brass", Vector3(x, height, z + side * (tread * 0.5 - 1.2)), Vector3(width + 1.0, 2.4, 2.8), BRONZE)
			# 踢面浮雕带：只有高于前一排的那一段露在外面。
			var riser := _frame(Vector3(x, 0.0, edge - side * (FIRST_DEPTH + row * tread) + side * 0.4), 0.0 if rear else PI)
			if row > 0:
				_frieze_panel(riser, -width * 0.5 + 6.0, height - rise + 3.0, width * 0.5 - 6.0, height - 3.0, 0.0, STONE_MID)
			for seat in range(seats):
				var sx := x + (seat - (seats - 1) * 0.5) * 30.0
				var color: Color = SEATS[(section * 2 + floori(seat / 4.0) + row) % SEATS.size()]
				_box("plain", Vector3(sx, height + 2.1, z), Vector3(5.0, 4.2, 12.0), STONE_DEEP)
				_box("plain", Vector3(sx, height + 6.1, z), Vector3(23.0, 4.4, 16.0), color)
				_box("plain", Vector3(sx, height + 12.9, z - side * 7.2), Vector3(23.0, 14.2, 4.6), color.lightened(0.16))
				if rear:
					_spectator(Vector3(sx, height + 7.5, z + 2.0), 0.0, section * 1021 + row * 71 + seat)
		var apron_z := edge - side * 8.0
		_box("stone", Vector3(x, first_y * 0.43, apron_z), Vector3(width, first_y * 0.86, 5.0), STONE)
		_box("glow", Vector3(x, first_y * 0.80, apron_z + side * 2.6), Vector3(width - 30.0, 1.5, 1.4), GLOW_VIOLET)
		if rear:
			var apron := _frame(Vector3(x, 0.0, apron_z + side * 2.8), 0.0)
			for panel: float in [-115.0, 0.0, 115.0]:
				_relief_panel(apron, panel - 44.0, 4.0, panel + 44.0, first_y * 0.72, 0.0, STONE_MID)

	for aisle: float in AISLES:
		if rear and aisle == CENTER_X:
			continue
		for step in range(rows * 2):
			var depth := tread * 0.5
			var z := edge - side * (FIRST_DEPTH + (step + 0.5) * depth)
			var height := first_y + (step - 1) * rise * 0.5
			_box("stone", Vector3(aisle, height * 0.5, z), Vector3(52.0, height, depth), STONE_LIGHT)
			_box("brass", Vector3(aisle, height + 0.5, z + side * (depth * 0.5 - 1.2)), Vector3(50.0, 1.1, 2.0), BRONZE)
			if step % 2 == 0:
				for offset: float in [-21.0, 21.0]:
					_box("glow", Vector3(aisle + offset, height + 0.8, z + side * 3.0), Vector3(4.6, 0.8, 5.0), GLOW_CYAN)


func _build_rails(side: float) -> void:
	## 战斗区域与侧看台之间的石质栏板。
	var x := Layout.STAND_OPENING.position.x if side > 0.0 else Layout.STAND_OPENING.end.x
	var center := Layout.SIZE.y * 0.5
	_box("stone", Vector3(x - side * 32.0, 4.0, center), Vector3(61.0, 8.0, 997.0), STONE)
	for z: float in [283.0, 917.0]:
		_box("stone", Vector3(x - side * 45.0, 12.0, z), Vector3(24.0, 24.0, 312.0), STONE_MID)
		_box("stone", Vector3(x - side * 47.0, 25.0, z), Vector3(27.0, 2.4, 315.0), STONE_LIGHT)
		_box("brass", Vector3(x - side * 7.0, 17.0, z), Vector3(5.0, 5.0, 305.0), BRASS)
		for post in range(7):
			var p := z - 150.0 + post * 50.0
			_box("stone", Vector3(x - side * 7.0, 9.0, p), Vector3(7.0, 18.0, 6.0), STONE_LIGHT)
			_box("stone", Vector3(x - side * 21.0, 5.0, p), Vector3(11.0, 3.0, 18.0), STONE_DEEP)
			_box("glow", Vector3(x - side * 21.0, 6.8, p), Vector3(7.0, 0.6, 9.0), GLOW_CYAN)
	for z: float in [504.0, 696.0]:
		_box("stone", Vector3(x - side * 26.0, 13.5, z), Vector3(37.0, 27.0, 20.0), STONE_MID)
		_box("stone", Vector3(x - side * 26.0, 28.5, z), Vector3(39.0, 3.2, 21.5), STONE_LIGHT)
		_box("glow", Vector3(x - side * 8.0, 19.0, z), Vector3(2.0, 5.0, 12.0), GLOW_VIOLET)


func _spectator(base: Vector3, yaw: float, seed: int) -> void:
	var variation := posmod(seed * 47 + floori(float(seed) / 3.0) * 5, 251)
	if variation % 7 >= 4:
		return
	var facing := Vector3(sin(yaw), 0.0, cos(yaw))
	var height := 1.0 + float(variation % 4) * 0.08
	var shirt: Color = SHIRTS[variation % SHIRTS.size()]
	var skin: Color = SKIN[floori(variation / 3.0) % SKIN.size()]
	var hair: Color = HAIR[floori(variation / 5.0) % HAIR.size()]
	_box("plain", base + Vector3.UP * 6.5 * height, Vector3(11.0, 13.0 * height, 6.6), shirt, yaw)
	_box("plain", base + facing * 1.3 + Vector3.UP * 16.8 * height, Vector3(7.8, 8.0 * height, 7.5), skin, yaw)
	_box("plain", base + Vector3.UP * 20.5 * height, Vector3(8.7, 3.0, 8.7), hair, yaw)


# --------------------------------------------------------------------------- 后墙

func _build_gate_stairs() -> void:
	for step in range(8):
		var y := float(step + 1) * 9.5
		var z := 115.0 - step * 14.0
		_box("stone", Vector3(CENTER_X, y * 0.5, z), Vector3(181.0, y, 14.0), STONE_LIGHT if step % 2 == 0 else STONE)
		_box("plain", Vector3(CENTER_X, y + 0.25, z), Vector3(60.0, 0.5, 13.0), RUNNER)
		_box("brass", Vector3(CENTER_X, y - 0.9, z + 6.8), Vector3(181.0, 1.8, 1.0), BRASS_DARK)
	_box("stone", Vector3(CENTER_X, 36.0, -61.0), Vector3(206.0, 72.0, 115.0), STONE)
	_box("stone", Vector3(CENTER_X, 74.0, -59.0), Vector3(200.0, 4.0, 117.0), STONE_LIGHT)
	_box("plain", Vector3(CENTER_X, 76.2, -59.0), Vector3(60.0, 0.5, 112.0), RUNNER)
	for side: float in [-1.0, 1.0]:
		_box("stone", Vector3(CENTER_X + side * 91.0, 45.0, 33.0), Vector3(13.0, 90.0, 12.0), STONE_MID)
		_box("brass", Vector3(CENTER_X + side * 91.0, 91.0, 33.0), Vector3(9.0, 5.0, 8.0), BRASS)


func _build_rear_wall() -> void:
	var frame := _frame(Vector3(0.0, 0.0, REAR_FACE_Z), 0.0)
	_box("stone", Vector3(CENTER_X, WALL_TOP * 0.5, REAR_BODY_Z), Vector3(REAR_HALF * 2.0, WALL_TOP, 44.0), STONE)
	# 腰线：看台之上第一道横向构件。
	_box_xf("stone", frame, Vector3(CENTER_X, 201.0, 4.0), Vector3(REAR_HALF * 2.0, 10.0, 8.0), STONE_LIGHT)
	_box_xf("brass", frame, Vector3(CENTER_X, 207.0, 5.0), Vector3(REAR_HALF * 2.0, 2.4, 6.0), BRASS_DARK)
	for x: float in PILASTERS:
		_pilaster(frame, x, 196.0, 390.0)
	# 檐口、齿饰与雉堞。
	_box_xf("stone", frame, Vector3(CENTER_X, 397.0, 7.0), Vector3(REAR_HALF * 2.0, 10.0, 14.0), STONE_LIGHT)
	_box_xf("brass", frame, Vector3(CENTER_X, 403.5, 8.0), Vector3(REAR_HALF * 2.0, 3.0, 16.0), BRASS_DARK)
	var dentils := int(REAR_HALF * 2.0 / 16.0)
	for index in range(dentils):
		_box_xf("stone", frame, Vector3(CENTER_X - REAR_HALF + 8.0 + index * 16.0, 388.0, 3.0),
			Vector3(8.0, 8.0, 6.0), STONE_LIGHT)
	_box("stone", Vector3(CENTER_X, 408.0, REAR_BODY_Z), Vector3(REAR_HALF * 2.0, 8.0, 44.0), STONE)
	var merlons := int(REAR_HALF * 2.0 / 56.0)
	for index in range(merlons):
		_box("stone", Vector3(CENTER_X - REAR_HALF + 28.0 + index * 56.0, 417.0, REAR_BODY_Z + 6.0),
			Vector3(32.0, 14.0, 32.0), STONE_LIGHT)
	# 屏幕与大门之间的开间：尖拱高窗 + 长条旗。
	for side: float in [-1.0, 1.0]:
		_lancet(frame, CENTER_X + side * 310.0, 236.0, 330.0, 52.0, 0.9)
		_banner(frame, CENTER_X + side * 200.0, 382.0, 46.0, 184.0)
		_lancet(frame, CENTER_X + side * 860.0, 236.0, 330.0, 56.0, 0.9)
		_relief_panel(frame, CENTER_X + side * 860.0 - 42.0, 196.0, CENTER_X + side * 860.0 + 42.0, 226.0, 0.6, STONE_MID)


func _build_gate_house() -> void:
	var frame := _frame(Vector3(0.0, 0.0, REAR_FACE_Z), 0.0)
	_box_xf("stone", frame, Vector3(CENTER_X, 152.0, 12.0), Vector3(GATE_HALF * 2.0, 160.0, 24.0), STONE_MID)
	_box_xf("stone", frame, Vector3(CENTER_X, 238.0, 14.0), Vector3(GATE_HALF * 2.0 + 16.0, 12.0, 28.0), STONE_LIGHT)
	_arch_fill("plain", frame, CENTER_X, 72.0, GATE_SPRING_Y, GATE_WIDTH, GATE_FACTOR, 24.6, IRON, 7)
	_arch_ring("stone", frame, CENTER_X, GATE_SPRING_Y, GATE_WIDTH, GATE_FACTOR, 16.0, 10.0, 27.0, STONE_LIGHT, 7)
	var apex := _arch_height(CENTER_X, CENTER_X, GATE_SPRING_Y, GATE_WIDTH, GATE_FACTOR)
	_box_xf("brass", frame, Vector3(CENTER_X, apex + 4.0, 29.0), Vector3(20.0, 26.0, 12.0), BRASS)
	_box_xf("glow", frame, Vector3(CENTER_X, apex + 4.0, 35.5), Vector3(9.0, 9.0, 1.5), GLOW_CYAN, 0.0, PI * 0.25)
	# 铁栅门。
	for bar in range(-3, 4):
		var x := CENTER_X + bar * 18.0
		var top := _arch_height(x, CENTER_X, GATE_SPRING_Y, GATE_WIDTH, GATE_FACTOR) - 4.0
		_box_xf("plain", frame, Vector3(x, (72.0 + top) * 0.5, 26.0), Vector3(4.0, top - 72.0, 4.0), IRON.lightened(0.25))
	for y: float in [96.0, 128.0, 160.0]:
		var half := _arch_half_width(y, CENTER_X, GATE_SPRING_Y, GATE_WIDTH, GATE_FACTOR) - 3.0
		_box_xf("plain", frame, Vector3(CENTER_X, y, 26.0), Vector3(half * 2.0, 4.0, 4.0), IRON.lightened(0.25))
	# 门墩与火盆。
	for side: float in [-1.0, 1.0]:
		var px := CENTER_X + side * PIER_OFFSET
		_box_xf("stone", frame, Vector3(px, (72.0 + PIER_TOP) * 0.5, 16.0), Vector3(36.0, PIER_TOP - 72.0, 32.0), STONE_WARM)
		_box_xf("stone", frame, Vector3(px, PIER_TOP + 4.0, 18.0), Vector3(46.0, 8.0, 36.0), STONE_LIGHT)
		_box_xf("brass", frame, Vector3(px, PIER_TOP + 12.0, 18.0), Vector3(30.0, 8.0, 30.0), BRASS_DARK)
		_flame(Vector3(px, PIER_TOP + 16.0, REAR_FACE_Z + 18.0))
		_lights.append(Vector3(px, PIER_TOP + 34.0, REAR_FACE_Z + 46.0))
	# 门楣之上的浮雕饰带。
	_frieze_panel(frame, CENTER_X - 118.0, 252.0, CENTER_X + 118.0, 288.0, 1.0, STONE_LIGHT)


func _build_screen_frames() -> void:
	for index in range(SCREEN_X.size()):
		var x: float = SCREEN_X[index]
		var extent := ArenaScreen.PANEL_SIZE
		var center := Vector3(x, SCREEN_CENTER_Y, SCREEN_FACE_Z - 15.0)
		_box("stone", center, Vector3(extent.x + 30.0, extent.y + 26.0, 24.0), STONE_MID)
		_box("stone", center + Vector3(0.0, 0.0, 5.0), Vector3(extent.x + 14.0, extent.y + 13.0, 17.0), STONE_DEEP)
		_box("plain", center + Vector3(0.0, 0.0, 11.0), Vector3(extent.x + 7.0, extent.y + 6.0, 6.0), Color("#0b0a14"))
		for side: float in [-1.0, 1.0]:
			_box("brass", Vector3(x + side * (extent.x * 0.5 + 5.0), SCREEN_CENTER_Y, SCREEN_FACE_Z - 1.0),
				Vector3(4.0, extent.y + 10.0, 3.0), BRASS)
			_box("brass", Vector3(x, SCREEN_CENTER_Y + side * (extent.y * 0.5 + 5.0), SCREEN_FACE_Z - 1.0),
				Vector3(extent.x + 14.0, 4.0, 3.0), BRASS)
		for sx: float in [-1.0, 1.0]:
			for sy: float in [-1.0, 1.0]:
				_box("brass", Vector3(x + sx * (extent.x * 0.5 + 10.0), SCREEN_CENTER_Y + sy * (extent.y * 0.5 + 10.0),
					SCREEN_FACE_Z - 1.5), Vector3(13.0, 13.0, 4.0), BRASS_LIGHT, 0.0, PI * 0.25)
		# 屏幕下方的承托石与符文光带。
		_box("stone", Vector3(x, SCREEN_CENTER_Y - extent.y * 0.5 - 20.0, SCREEN_FACE_Z - 12.0),
			Vector3(extent.x + 46.0, 14.0, 30.0), STONE_LIGHT)
		_box("glow", Vector3(x, SCREEN_CENTER_Y - extent.y * 0.5 - 12.0, SCREEN_FACE_Z + 3.4),
			Vector3(extent.x - 20.0, 1.8, 1.2), GLOW_CYAN if index == 0 else GLOW_VIOLET)


func _build_sign() -> void:
	var frame := _frame(Vector3(0.0, 0.0, SIGN_CENTER.z - 20.0), 0.0)
	var cx := SIGN_CENTER.x
	var cy := SIGN_CENTER.y
	for post: float in [-97.0, 97.0]:
		_box_xf("stone", frame, Vector3(cx + post, 335.0, -4.0), Vector3(29.0, 217.0, 32.0), STONE_DEEP)
	_box_xf("stone", frame, Vector3(cx, cy, 0.0), Vector3(SIGN_SIZE.x + 12.0, SIGN_SIZE.y, 34.0), STONE_MID)
	_relief_panel(frame, cx - SIGN_SIZE.x * 0.5 + 10.0, cy - SIGN_SIZE.y * 0.5 + 10.0,
		cx + SIGN_SIZE.x * 0.5 - 10.0, cy + SIGN_SIZE.y * 0.5 - 10.0, 17.4, STONE)
	# 黄铜边框与四角花饰。
	for side: float in [-1.0, 1.0]:
		_box_xf("brass", frame, Vector3(cx + side * (SIGN_SIZE.x * 0.5 + 3.0), cy, 18.0),
			Vector3(6.0, SIGN_SIZE.y + 6.0, 6.0), BRASS)
		_box_xf("brass", frame, Vector3(cx, cy + side * (SIGN_SIZE.y * 0.5 + 3.0), 18.0),
			Vector3(SIGN_SIZE.x + 12.0, 6.0, 6.0), BRASS)
		for sy: float in [-1.0, 1.0]:
			_box_xf("brass", frame, Vector3(cx + side * (SIGN_SIZE.x * 0.5 + 3.0), cy + sy * (SIGN_SIZE.y * 0.5 + 3.0), 19.0),
				Vector3(15.0, 15.0, 8.0), BRASS_LIGHT, 0.0, PI * 0.25)
	# 中央徽记：菱形黄铜 + 符文光芯。
	_box_xf("brass", frame, Vector3(cx, cy + 34.0, 18.5), Vector3(54.0, 54.0, 3.0), BRASS, 0.0, PI * 0.25)
	_box_xf("glow", frame, Vector3(cx, cy + 34.0, 20.5), Vector3(24.0, 24.0, 1.5), GLOW_CYAN, 0.0, PI * 0.25)
	_box_xf("brass", frame, Vector3(cx, cy + 34.0, 21.5), Vector3(9.0, 9.0, 1.5), BRASS_LIGHT, 0.0, PI * 0.25)
	# 标题铭牌：压暗的底板让标题文字读得清。
	_box_xf("plain", frame, Vector3(cx, cy - 40.0, 17.9), Vector3(232.0, 46.0, 1.0), Color("#15122a"))
	for side: float in [-1.0, 1.0]:
		_box_xf("brass", frame, Vector3(cx + side * 116.0, cy - 40.0, 18.2), Vector3(2.4, 46.0, 1.4), BRASS_DARK)
		_box_xf("brass", frame, Vector3(cx, cy - 40.0 + side * 23.0, 18.2), Vector3(234.0, 2.4, 1.4), BRASS_DARK)


# --------------------------------------------------------------------------- 侧看台与侧墙

func _build_side_grandstand(side: float) -> void:
	const ROWS := 5
	const TREAD := 30.0
	var inside := Layout.STAND_OPENING.position.x if side > 0.0 else Layout.STAND_OPENING.end.x
	var outer_x := inside - side * 190.0
	var yaw := side * PI * 0.5
	var inner := _frame(Vector3(outer_x + side * 6.0, 0.0, 0.0), yaw)
	_box("stone", Vector3(inside - side * 94.0, -19.0, 630.0), Vector3(191.0, 34.0, 927.0), STONE_DEEP)
	for bank in range(3):
		var z := 296.0 + bank * 302.0
		for row in range(ROWS):
			var height := 31.0 + row * 20.0
			var x := inside - side * (20.0 + (row + 0.5) * TREAD)
			_box("stone", Vector3(x, height * 0.5, z), Vector3(TREAD, height, 249.0),
				STONE if row % 2 == 0 else STONE_MID)
			_box("brass", Vector3(x + side * 13.8, height, z), Vector3(2.6, 2.3, 249.0), BRONZE)
			var riser := _frame(Vector3(inside - side * (20.0 + row * TREAD) + side * 0.4, 0.0, z), yaw)
			_frieze_panel(riser, -118.0, height - 17.0, 118.0, height - 3.0, 0.0, STONE_MID)
			for seat in range(9):
				var sz := z - 108.0 + seat * 27.0
				var color: Color = SEATS[(bank + floori(seat / 3.0) + row) % SEATS.size()]
				_box("plain", Vector3(x, height + 4.5, sz), Vector3(17.0, 5.0, 22.0), color)
				_box("plain", Vector3(x - side * 7.0, height + 11.0, sz), Vector3(4.0, 14.0, 22.0), color.lightened(0.16))
				_spectator(Vector3(x + side * 2.0, height + 5.5, sz), yaw, row * 113 + bank * 2767 + seat + roundi(side) * 19)
		# 背墙：壁柱、浮雕板、檐口与符文光带。
		var local_z := -z * side
		_box("stone", Vector3(outer_x, SIDE_WALL_TOP * 0.5, z), Vector3(12.0, SIDE_WALL_TOP, 249.0), STONE)
		_box_xf("stone", inner, Vector3(local_z, SIDE_WALL_TOP - 6.0, 5.0), Vector3(252.0, 12.0, 10.0), STONE_LIGHT)
		_box_xf("glow", inner, Vector3(local_z, SIDE_WALL_TOP - 14.0, 6.0), Vector3(240.0, 2.0, 1.5), GLOW_VIOLET)
		for offset: float in [-100.0, -33.0, 33.0, 100.0]:
			_box_xf("stone", inner, Vector3(local_z + offset, 86.0, 4.0), Vector3(14.0, 100.0, 8.0), STONE_LIGHT)
		for offset: float in [-66.5, 0.0, 66.5]:
			_relief_panel(inner, local_z + offset - 25.0, 58.0, local_z + offset + 25.0, 128.0, 0.6, STONE_MID)
	for aisle: float in [447.0, 749.0]:
		for step in range(ROWS * 2):
			var height := 21.0 + step * 10.0
			var x := inside - side * (20.0 + (step + 0.5) * TREAD * 0.5)
			_box("stone", Vector3(x, height * 0.5, aisle), Vector3(15.0, height, 42.0), STONE_LIGHT)
			if step % 2 == 0:
				_box("glow", Vector3(x, height + 0.6, aisle + 15.0), Vector3(5.6, 1.2, 3.8), GLOW_CYAN)
	# 转角墙：阶梯式高墙 + 高窗 + 雉堞。
	for section in range(3):
		var height := 371.0 - section * 58.0
		var z := -95.0 + 101.0 * section
		var local_z := -z * side
		_box("stone", Vector3(outer_x, height * 0.5, z), Vector3(14.0, height, 102.0), STONE)
		_box_xf("stone", inner, Vector3(local_z, height - 5.0, 5.0), Vector3(104.0, 10.0, 16.0), STONE_LIGHT)
		_box_xf("stone", inner, Vector3(local_z + 45.0 * side, height * 0.5, 3.0), Vector3(9.0, height, 11.0), STONE_MID)
		_lancet(inner, local_z - 8.0 * side, 150.0, height - 78.0, 44.0, 0.9)
		_relief_panel(inner, local_z - 8.0 * side - 40.0, 62.0, local_z - 8.0 * side + 40.0, 130.0, 0.6, STONE_MID)
		for offset: float in [-26.0, 26.0]:
			_box("stone", Vector3(outer_x, height + 9.0, z + offset), Vector3(18.0, 18.0, 34.0), STONE_LIGHT)
