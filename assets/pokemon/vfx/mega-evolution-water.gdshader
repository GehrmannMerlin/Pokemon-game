shader_type canvas_item;
render_mode unshaded;

uniform float effect_frame = 0.0;
uniform float rise = 0.0;
uniform float lift = 0.0;
uniform float fade = 1.0;

float hash_cell(vec3 p) {
	p = fract(p * vec3(0.1031, 0.11369, 0.13787));
	p += dot(p, p.yzx + 19.19);
	return fract((p.x + p.y) * p.z);
}

float smooth_noise(vec3 p) {
	vec3 cell = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = mix(hash_cell(cell), hash_cell(cell + vec3(1.0, 0.0, 0.0)), f.x);
	float b = mix(hash_cell(cell + vec3(0.0, 1.0, 0.0)), hash_cell(cell + vec3(1.0, 1.0, 0.0)), f.x);
	float c = mix(hash_cell(cell + vec3(0.0, 0.0, 1.0)), hash_cell(cell + vec3(1.0, 0.0, 1.0)), f.x);
	float d = mix(hash_cell(cell + vec3(0.0, 1.0, 1.0)), hash_cell(cell + vec3(1.0, 1.0, 1.0)), f.x);
	return mix(mix(a, b, f.y), mix(c, d, f.y), f.z);
}

vec4 ground_water(vec2 p) {
	float gather = smoothstep(3.0, 19.0, effect_frame) * (1.0 - smoothstep(39.0, 69.0, effect_frame));
	float receding = smoothstep(76.0, 89.0, effect_frame) * (1.0 - smoothstep(96.0, 129.0, effect_frame));
	float strength = max(gather, receding * 0.72);
	float radius = mix(mix(72.0, 45.0, smoothstep(8.0, 66.0, effect_frame)), 126.0,
		smoothstep(83.0, 119.0, effect_frame));
	vec2 uv = p / vec2(radius, radius * 0.22);
	float distance_from_feet = length(uv);
	if (strength <= 0.01 || distance_from_feet >= 1.0) {
		return vec4(0.0);
	}
	float angle = atan(uv.y, uv.x + 0.0001) - effect_frame * 0.12;
	float curl = smooth_noise(vec3(cos(angle) * 2.5, sin(angle) * 2.5,
		distance_from_feet * 5.0 - effect_frame * 0.075));
	float grain = smooth_noise(vec3(uv.x * 11.0 - effect_frame * 0.095,
		uv.y * 8.0 + curl * 2.0, effect_frame * 0.07));
	float edge = 1.0 - smoothstep(0.74 + 0.14 * curl, 1.0, distance_from_feet);
	float froth = smoothstep(0.47, 0.89, curl * 0.48 + grain * 0.52);
	float alpha = strength * edge * (0.08 + 0.34 * curl + 0.21 * froth);
	return vec4(mix(vec3(0.055, 0.33, 0.60), vec3(0.50, 0.83, 0.99), froth), alpha);
}

vec4 water_column(vec2 p) {
	float h = -p.y;
	float tail = rise * 0.72 * lift;
	if (rise < 1.0 || fade <= 0.0 || h > rise + 8.0 || h < tail - 19.0) {
		return vec4(0.0);
	}
	float v = h / rise;
	float level = clamp(v, 0.0, 1.0);
	float time = effect_frame * 0.1;
	float billow_shape = smooth_noise(vec3(level * 3.4 + 17.0, effect_frame * 0.092, 2.8));
	float drift = smooth_noise(vec3(level * 2.5 - 7.0, effect_frame * 0.046, 4.2));
	float bend = (9.0 * sin(level * 3.5 - 0.85) + (drift - 0.45) * 35.0) * level;
	float breadth = mix(0.57, 1.0, smoothstep(19.0, 36.0, effect_frame));
	float cover = smoothstep(53.0, 68.0, effect_frame) * (1.0 - smoothstep(88.0, 96.0, effect_frame));
	float radius = (44.0 + 64.0 * pow(level, 0.72) + 15.0 * smoothstep(15.0, 83.0, h) * (1.0 - level))
		* breadth * (0.89 + 0.21 * billow_shape) * (1.0 + 0.12 * lift * level);
	radius += 20.0 * cover * (1.0 - smoothstep(16.0, 58.0, h));
	float advect = h - effect_frame * 3.6;
	float drift_x = (smooth_noise(vec3(advect * 0.029, effect_frame * 0.09, 2.6)) - 0.5) * 13.0;
	float u = (p.x - bend - drift_x) / radius;
	float edge_distance = abs(u);
	if (edge_distance >= 1.26) {
		return vec4(0.0);
	}

	float yaw = asin(clamp(u, -1.0, 1.0)) - effect_frame * 0.176 - h * 0.027;
	float x = cos(yaw);
	float z = sin(yaw);
	float billow = smooth_noise(vec3(x * 2.2 + 11.4, advect * 0.044 + z * 1.9, z * 2.2));
	float curl = smooth_noise(vec3(x * 3.2 + 8.3, advect * 0.062 - 1.8 * billow, z * 3.5 + 1.2));
	float grain = smooth_noise(vec3(x * 8.0 - 5.4, advect * 0.105 + 2.1 * curl, z * 8.0 - 1.1));
	float pocket = smooth_noise(vec3(x * 15.0 - 3.2, advect * 0.179 + 0.5 * grain, z * 15.0 - 4.4));
	float edge = 0.85 + 0.24 * billow + 0.19 * grain + 0.18 * (curl - 0.45);
	if (edge_distance > edge) {
		return vec4(0.0);
	}

	float top = 0.87 + 0.11 * smooth_noise(vec3(p.x * 0.045, time * 0.63, 3.7))
		+ 0.061 * smooth_noise(vec3(p.x * 0.122, time * 0.94, 3.1));
	float cap = 1.0 - smoothstep(top - 0.085, top + 0.035, v);
	float trailing = (smooth_noise(vec3(p.x * 0.073, time * 1.62, 4.6)) - 0.42) * 29.0 * lift;
	float bottom = smoothstep(tail - 6.0 + trailing, tail + mix(6.0, 31.0, lift) + trailing, h);
	float rim = clamp((edge - edge_distance) * 10.0, 0.0, 1.0);
	float side = smoothstep(0.62, 1.07, edge_distance);
	float light_side = 1.0 - smoothstep(-0.8, 0.95, u);
	float folding = smoothstep(0.24, 0.79, 0.60 * billow + 0.26 * curl + 0.14 * grain);
	float eddy = smoothstep(0.47, 0.84, 0.40 * curl + 0.39 * grain + 0.21 * pocket);
	float reflection = smoothstep(0.49, 0.91, 0.61 * folding + 0.39 * eddy);
	float breaking = smoothstep(0.45, 0.87, 0.28 * curl + 0.47 * grain + 0.25 * pocket);
	float crest_foam = smoothstep(0.73, 0.98, v) * breaking * 0.91;
	float side_foam = side * smoothstep(0.45, 0.83, grain * 0.40 + curl * 0.32 + pocket * 0.28) * 0.80;
	float bubbles = reflection * smoothstep(0.52, 0.9, grain * 0.58 + pocket * 0.42) * 0.72;
	float sheen = max(max(crest_foam, side_foam), max(bubbles, reflection * 0.58));

	float shade = clamp(0.13 + 0.63 * folding + 0.16 * light_side - 0.24 * side, 0.0, 1.0);
	vec3 body = mix(vec3(0.035, 0.255, 0.443), vec3(0.329, 0.745, 0.882), shade);
	vec3 color = mix(body, vec3(0.831, 0.976, 1.0), sheen * (0.54 + 0.46 * grain));

	float packed = cover * (1.0 - smoothstep(100.0, 121.0, h)) * (1.0 - smoothstep(0.83, 1.02, edge_distance));
	float density = smoothstep(23.0, 68.0, effect_frame) * fade;
	float diffuse = rim * cap * bottom * fade * (0.46 + 0.37 * density)
		* (0.49 + 0.43 * folding + 0.29 * sheen);
	return vec4(color, clamp(max(packed * rim * cap, diffuse), 0.0, 1.0));
}

void fragment() {
	vec2 p = floor(UV * vec2(336.0, 368.0)) - vec2(168.0, 330.0);
	vec4 pool = ground_water(p);
	vec4 column = water_column(p);
	float behind = pool.a * (1.0 - column.a);
	float alpha = column.a + behind;
	COLOR = vec4((column.rgb * column.a + pool.rgb * behind) / max(alpha, 0.001), alpha);
}
