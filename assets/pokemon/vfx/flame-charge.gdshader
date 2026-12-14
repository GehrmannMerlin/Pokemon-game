shader_type canvas_item;
render_mode unshaded;

const int MAX_POINTS = 16;
uniform vec2 extent;
uniform vec2 surface_origin;
uniform vec2 head;
uniform vec2 axis;
uniform vec2 radii;
uniform float body_strength;
uniform bool heavy_charge = false;
uniform float brace = 0.0;
uniform float phase;
uniform float seed;
uniform int wake_count;
uniform vec4 wake_points[MAX_POINTS]; // xy: screen position, z: radius, w: remaining life
uniform vec2 impact_center;
uniform float impact_scale;
uniform float impact_age = -1.0;


float hash_cell(vec2 cell) {
	return fract(sin(dot(cell, vec2(127.1, 311.7)) + seed) * 43758.5453);
}


float noise_value(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash_cell(cell), hash_cell(cell + vec2(1.0, 0.0)), f.x),
		mix(hash_cell(cell + vec2(0.0, 1.0)), hash_cell(cell + vec2(1.0)), f.x), f.y);
}


float turbulence(vec2 p) {
	return noise_value(p) * 0.54 + noise_value(p * 2.04 + vec2(1.7, 4.6)) * 0.29
		+ noise_value(p * 4.17 - vec2(8.1, 2.3)) * 0.17;
}


vec3 fire_color(float heat) {
	vec3 red = mix(vec3(0.53, 0.035, 0.007), vec3(1.0, 0.21, 0.022), smoothstep(0.02, 0.51, heat));
	vec3 gold = mix(red, vec3(1.0, 0.66, 0.12), smoothstep(0.39, 0.81, heat));
	return mix(gold, vec3(1.0, 0.95, 0.70), smoothstep(0.73, 1.0, heat));
}


vec4 over(vec4 below, vec4 above) {
	float alpha = above.a + below.a * (1.0 - above.a);
	vec3 sum = above.rgb * above.a + below.rgb * below.a * (1.0 - above.a);
	return vec4(sum / max(alpha, 0.0001), alpha);
}


vec4 draw_wake(vec2 p) {
	float power = 0.0;
	float distance_ratio = 4.0;
	for (int i = 1; i < MAX_POINTS; i++) {
		if (i >= wake_count) {
			break;
		}
		vec4 from = wake_points[i - 1];
		vec4 to = wake_points[i];
		vec2 segment = to.xy - from.xy;
		float t = clamp(dot(p - from.xy, segment) / max(dot(segment, segment), 0.01), 0.0, 1.0);
		vec4 point = mix(from, to, t);
		float ratio = length(p - point.xy) / max(point.z, 0.1);
		if (ratio < distance_ratio) {
			distance_ratio = ratio;
			power = point.w;
		}
	}
	if (distance_ratio > 1.75) {
		return vec4(0.0);
	}
	vec2 side = vec2(-axis.y, axis.x);
	vec2 screen = p + surface_origin;
	vec2 flow = vec2(dot(screen, axis), dot(screen, side)) / 28.0;
	vec2 advected = flow * vec2(1.42, 3.8) + vec2(phase * 8.4, -phase * 2.5);
	float curl = turbulence(advected + vec2(2.2, 0.1));
	float flicker = turbulence(advected * vec2(1.45, 0.91) + vec2(13.0, 5.0));
	float edge = distance_ratio + (curl - 0.51) * 1.54;
	float tongues = (1.0 - smoothstep(0.24, 1.25, edge)) * smoothstep(0.14, 0.72, flicker + 0.18);
	float glow = (1.0 - smoothstep(0.62, 1.62, edge)) * 0.13;
	float heat = clamp((1.0 - distance_ratio) * 0.56 + flicker * 0.49 + power * 0.17, 0.0, 0.98);
	return vec4(fire_color(heat), (tongues * 0.91 + glow) * smoothstep(0.0, 0.95, power));
}


vec4 draw_body(vec2 p) {
	vec2 d = p - head;
	vec2 q = vec2(dot(d, axis), dot(d, vec2(-axis.y, axis.x))) / max(radii, vec2(1.0));
	float radial = length(q);
	if (radial > 1.58) {
		return vec4(0.0);
	}
	vec2 flow = q * vec2(3.3, 4.9) + vec2(phase * 6.6, -phase * 2.2);
	float eddy = turbulence(flow);
	float lick = turbulence(flow * vec2(1.05, 1.4) + vec2(eddy * 2.6, 11.4));
	float nose = smoothstep(-0.3, 1.0, q.x);
	float r = radial + (eddy - 0.49) * mix(0.47, 0.19, nose);
	float outer = (1.0 - smoothstep(0.97, 1.31, r)) * smoothstep(0.29, 0.71, lick + 0.08);
	float shell = smoothstep(0.47, 0.83, r) * outer;
	float rim = (1.0 - smoothstep(0.03, 0.27, abs(r - 0.86))) * outer;
	float glow = (1.0 - smoothstep(0.84, 1.52, radial)) * 0.16;
	float heat = clamp(0.24 + rim * 0.47 + lick * 0.30 + nose * 0.15, 0.0, 1.0);
	// The hot rim encloses the silhouette. The thin inner glow keeps the fighter visible.
	float interior = (1.0 - smoothstep(0.43, 0.80, radial)) * (0.10 + lick * 0.12);
	return vec4(fire_color(heat), clamp(glow + shell * 0.88 + rim * 0.24 + interior, 0.0, 0.96)
		* body_strength);
}


vec4 draw_blitz_body(vec2 p) {
	vec2 d = p - head;
	vec2 side = vec2(-axis.y, axis.x);
	vec2 q = vec2(dot(d, axis), dot(d, side)) / max(radii, vec2(1.0));
	float nose = smoothstep(-0.20, 0.84, q.x);
	float drift = turbulence(q * vec2(3.0, 4.9) + vec2(phase * 8.2, phase * -2.4));
	float flicker = turbulence(q * vec2(5.8, 8.1) + vec2(phase * 14.1, 7.0));
	// Widen the base behind the fighter and pinch the leading edges into a tapered front.
	vec2 hull = vec2(q.x * mix(0.75, 1.04, nose),
		q.y / mix(1.13, 0.78, nose));
	float radial = pow(pow(abs(hull.x), 2.4) + pow(abs(hull.y), 2.4), 1.0 / 2.4);
	float jagged = radial + (drift - 0.50) * mix(0.61, 0.27, nose);
	float edge = smoothstep(0.53, 0.84, jagged) * (1.0 - smoothstep(0.89, 1.22, jagged));
	float boundary = (1.0 - smoothstep(0.04, 0.19, abs(jagged - 0.88))) * nose;
	float lip = 1.0 - smoothstep(0.15, 0.75, abs(q.y));
	float wake_fire = smoothstep(0.14, 0.82, flicker + 0.19);
	float glow = (1.0 - smoothstep(0.78, 1.43, radial)) * 0.14;
	float exposed = edge * (0.37 + 0.56 * wake_fire);
	float heat = clamp(0.26 + 0.36 * wake_fire + boundary * (0.38 + 0.24 * brace) + nose * lip * 0.15, 0.0, 1.0);
	float alpha = clamp(exposed + boundary * (0.29 + 0.42 * brace) + glow, 0.0, 0.98);
	return vec4(fire_color(heat), alpha * body_strength);
}


vec4 draw_impact(vec2 p) {
	float age = impact_age;
	vec2 q = (p - impact_center) / max(impact_scale, 0.01);
	float radius = length(q);
	if (radius > 160.0) {
		return vec4(0.0);
	}
	float flicker = turbulence(q * 0.046 + vec2(phase * 4.1, -phase * 3.3));
	float front = 12.0 + 125.0 * age + (flicker - 0.5) * 33.0;
	float rim = 1.0 - smoothstep(6.0, 27.0 + age * 7.0, abs(radius - front));
	float flash = (1.0 - smoothstep(0.0, 54.0 + age * 90.0, radius)) * (1.0 - smoothstep(0.0, 0.38, age));
	float ember = smoothstep(0.52, 0.78, flicker) * rim;
	float alpha = (flash * 0.87 + ember * 0.96) * (1.0 - smoothstep(0.25, 1.0, age));
	float heat = clamp(flash * 0.57 + 0.24 + flicker * 0.49, 0.0, 1.0);
	return vec4(fire_color(heat), min(alpha, 0.95));
}


void fragment() {
	vec2 p = UV * extent;
	vec4 fire = wake_count > 1 ? draw_wake(p) : vec4(0.0);
	if (body_strength > 0.0) {
		// Blend the wake into the rear of the oval without covering the fighter's silhouette.
		float along = dot(p - head, axis) / max(radii.x, 1.0);
		float across = dot(p - head, vec2(-axis.y, axis.x)) / max(radii.y, 1.0);
		float inside = smoothstep(-0.74, -0.10, along) * (1.0 - smoothstep(0.44, 0.98, abs(across)));
		fire.a *= 1.0 - inside * body_strength * 0.88;
		fire = over(fire, heavy_charge ? draw_blitz_body(p) : draw_body(p));
	}
	if (impact_age >= 0.0) {
		fire = over(fire, draw_impact(p));
	}
	COLOR = fire;
}
