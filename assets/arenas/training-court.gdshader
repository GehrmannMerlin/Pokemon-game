shader_type spatial;
render_mode diffuse_burley;

uniform vec2 court_size;
uniform vec2 battle_half_size;
uniform vec3 court_tint = vec3(0.126, 0.292, 0.315);
uniform float quake_strength = 0.0;
uniform float quake_time = 0.0;

float grain(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float quake_on_court(vec2 world) {
	vec2 edge = battle_half_size - abs(world - court_size * 0.5);
	return quake_strength * smoothstep(0.0, 28.0, min(edge.x, edge.y));
}

void fragment() {
	vec2 world = UV * court_size;
	vec2 patch = floor(world / vec2(175.0, 148.0));
	float tremor = quake_on_court(world);
	float phase = grain(patch + 11.0) * 6.283185;
	vec2 slide = vec2(sin(quake_time + phase), cos(quake_time * 1.13 + phase));
	vec2 shifted = fract((world + slide * (13.0 * tremor)) / vec2(175.0, 148.0));
	vec2 seam = abs(shifted - 0.5);
	float joint = smoothstep(0.486, 0.498, max(seam.x, seam.y));
	float tone = grain(patch + 3.0) * 0.027;
	float fine = grain(floor(world * 0.7)) * 0.016;
	float wear = sin(world.x * 0.023 + sin(world.y * 0.031)) * sin(world.y * 0.020) * 0.012;
	vec3 court = court_tint + vec3(tone + fine + wear);
	float face = (1.0 - smoothstep(0.01, 0.08, min(shifted.x, shifted.y)));
	float step_light = (slide.y * 0.052 - 0.075 * joint + face * 0.080) * tremor;
	court += vec3(step_light);
	ALBEDO = court - vec3(0.017, 0.02, 0.02) * joint;
	ROUGHNESS = 0.91;
	SPECULAR = 0.23;
}
