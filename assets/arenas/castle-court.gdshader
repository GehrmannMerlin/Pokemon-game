shader_type spatial;
render_mode diffuse_burley;

// 暮影古堡殿堂的地面：石板、黄铜回纹镶边、中央符文阵与四角符文方印。
// 战斗区域与动线沿用 training-court.gdshader 的约定：court_size 是整块地面，
// battle_half_size 是战斗区域的半宽高，地震时石板整体错动。

uniform vec2 court_size;
uniform vec2 battle_half_size;
uniform vec3 court_tint = vec3(0.103, 0.094, 0.145);
uniform float quake_strength = 0.0;
uniform float quake_time = 0.0;
uniform float rune_pulse = 0.0;
uniform sampler2D runes : filter_linear_mipmap, repeat_disable;
uniform sampler2D meander : filter_linear_mipmap, repeat_enable;
uniform sampler2D sigil : filter_linear_mipmap, repeat_disable;

const vec3 BRASS = vec3(0.80, 0.62, 0.33);
const vec3 MARKING = vec3(0.70, 0.68, 0.86);
const vec3 RUNE_COOL = vec3(0.50, 0.84, 0.92);
const vec3 RUNE_WARM = vec3(0.66, 0.55, 0.94);

float grain(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float band(float x, float lo, float hi, float soft) {
	return smoothstep(lo - soft, lo, x) * (1.0 - smoothstep(hi, hi + soft, x));
}

float quake_on_court(vec2 world) {
	vec2 edge = battle_half_size - abs(world - court_size * 0.5);
	return quake_strength * smoothstep(0.0, 28.0, min(edge.x, edge.y));
}

void fragment() {
	vec2 world = UV * court_size;
	vec2 p = world - court_size * 0.5;
	float tremor = quake_on_court(world);
	vec2 slab_size = vec2(175.0, 148.0);

	// --- 石板 -------------------------------------------------------------
	vec2 patch = floor(world / slab_size);
	float phase = grain(patch + 11.0) * 6.283185;
	vec2 slide = vec2(sin(quake_time + phase), cos(quake_time * 1.13 + phase));
	vec2 slab_pos = world + slide * (13.0 * tremor);
	vec2 cell = slab_pos / slab_size;
	vec2 slab_id = floor(cell);
	vec2 inside = fract(cell);
	vec2 seam = abs(inside - 0.5);
	float joint = smoothstep(0.486, 0.498, max(seam.x, seam.y));
	float tone = grain(slab_id + 3.0) * 0.048;
	float fine = grain(floor(slab_pos * 0.7)) * 0.018;
	float wear = sin(slab_pos.x * 0.023 + sin(slab_pos.y * 0.031)) * sin(slab_pos.y * 0.020) * 0.014;
	float bevel = (1.0 - smoothstep(0.0, 0.035, inside.x)) + (1.0 - smoothstep(0.0, 0.035, inside.y));
	vec3 stone = court_tint + vec3(tone + fine + wear) + vec3(0.028) * bevel * (1.0 - joint);
	float face = (1.0 - smoothstep(0.01, 0.08, min(inside.x, inside.y)));
	float step_light = (slide.y * 0.052 - 0.075 * joint + face * 0.080) * tremor;
	stone += vec3(step_light);
	stone -= vec3(0.017, 0.02, 0.02) * joint;

	// --- 战斗区域 ---------------------------------------------------------
	vec2 edge = battle_half_size - abs(p);
	float d = min(edge.x, edge.y);
	float along = (edge.x < edge.y) ? p.y : p.x;
	float q_x = abs(p.x);
	float q_y = abs(p.y);

	float boundary = band(d, 0.0, 4.2, 0.7);
	float inlay = band(d, 8.0, 9.8, 0.5);
	float bracket_h = band(q_y, 429.5, 432.5, 0.5) * band(q_x, 719.0, 749.0, 0.5);
	float bracket_v = band(q_x, 745.5, 748.5, 0.5) * band(q_y, 402.0, 432.0, 0.5);
	float stop_line = band(p.x, -1.4, 1.4, 0.4) * band(q_y, 162.0, 448.0, 0.6);
	float marking = max(max(boundary, inlay * 0.55), max(max(bracket_h, bracket_v), stop_line * 0.6));

	// --- 黄铜镶边与回纹 ---------------------------------------------------
	float brass = band(d, -11.0, -4.5, 0.7);
	float carve = band(d, -12.5, -3.0, 0.8) * 0.6;
	float meander_zone = band(d, -38.0, -14.0, 0.6);
	float corner_zone = step(max(edge.x, edge.y), -14.0);
	vec3 key = texture(meander, vec2(along / 96.0, (d + 38.0) / 24.0)).rgb;
	float key_on = meander_zone * (1.0 - corner_zone);
	brass = max(brass, key.r * key_on);
	carve = max(carve, key.b * key_on * 0.45);
	float corner_frame = corner_zone * step(-38.0, min(edge.x, edge.y));
	float corner_core = corner_frame * step(max(edge.x, edge.y), -20.0) * step(-32.0, min(edge.x, edge.y));
	brass = max(brass, corner_frame * (1.0 - corner_core));
	carve = max(carve, corner_core);

	// --- 中央符文阵 -------------------------------------------------------
	float rune_zone = step(abs(p.x), 200.0) * step(abs(p.y), 200.0);
	vec3 rune = texture(runes, p / 400.0 + 0.5).rgb * rune_zone;
	brass = max(brass, rune.r);
	carve = max(carve, rune.b * 0.85);
	float glow = rune.g;

	// --- 四角符文方印与出生点标记 -----------------------------------------
	vec2 sigil_p = abs(p) - (battle_half_size - vec2(60.0));
	float sigil_zone = step(abs(sigil_p.x), 32.0) * step(abs(sigil_p.y), 32.0);
	vec3 sigil_mask = texture(sigil, sigil_p / 64.0 + 0.5).rgb * sigil_zone;
	brass = max(brass, sigil_mask.r);
	carve = max(carve, sigil_mask.b * 0.85);
	glow = max(glow, sigil_mask.g);
	float spawn = 1.0 - smoothstep(7.2, 8.2, abs(q_x - 305.0) + q_y);
	brass = max(brass, spawn);

	// --- 合成 -------------------------------------------------------------
	vec3 court = stone * (1.0 - 0.42 * carve);
	court *= mix(0.90, 1.0, smoothstep(-46.0, -6.0, d));
	court = mix(court, MARKING, marking * 0.66);
	court = mix(court, BRASS * (0.90 + 0.26 * fine), brass);
	ALBEDO = court;
	ROUGHNESS = mix(0.92, 0.40, brass);
	METALLIC = brass * 0.55;
	SPECULAR = mix(0.22, 0.62, brass);
	float pulse = 0.55 + 0.45 * rune_pulse;
	EMISSION = mix(RUNE_COOL, RUNE_WARM, 0.35 + 0.35 * sin(p.x * 0.01 + p.y * 0.013)) * glow * pulse
		+ BRASS * brass * 0.09;
}
