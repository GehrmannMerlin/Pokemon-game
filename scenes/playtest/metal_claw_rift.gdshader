shader_type canvas_item;
render_mode unshaded;

uniform sampler2D screen_image : hint_screen_texture, repeat_disable, filter_linear;
uniform vec2 screen_normal;
uniform vec2 rift_extent;
uniform float pixels_per_unit;
uniform float age;
uniform int style = 0;

void fragment() {
	vec2 point = (UV - vec2(0.5)) * rift_extent;
	float fade = 1.0 - smoothstep(7.0, 15.0, age);
	float closing = smoothstep(4.0, 14.5, age);
	float remaining = mix(1.0, 0.06, closing);
	float opening = (0.73 + 0.27 * smoothstep(0.0, 2.4, age)) * (1.0 - 0.91 * closing);
	float inside = 0.0;
	float rim = 0.0;
	float halo = 0.0;
	float displacement = 0.0;
	float refracted = 0.0;
	float width_aa = clamp(0.65 / pixels_per_unit, 0.45, 2.7);
	for (int lane = 0; lane < 3; lane++) {
		if (style == 2 && lane != 1) { continue; }
		float side = float(lane) - 1.0;
		float length = 112.0 - 16.0 * abs(side) - 5.0 * side;
		float u = (point.x - side * 11.0) / length;
		float drawn = mix(-0.22 - 0.06 * side, 1.0, smoothstep(-0.4, 2.4 + 0.25 * side, age));
		float interval = smoothstep(-remaining - 0.035, -remaining, u)
			* (1.0 - smoothstep(min(remaining, drawn) - 0.03, min(remaining, drawn) + 0.035, u));
		float arc = -12.0 * u * u + 4.0 * u + side * 37.0 + 3.0 * sin(u * 12.0 + side * 2.0);
		if (style == 2) { arc = 0.0; }
		float y = point.y - arc;
		float taper = pow(max(0.0, 1.0 - abs(u) / remaining), 0.60);
		float edge_width = (13.2 - abs(side) * 2.5) * opening * taper;
		if (style == 2) { edge_width *= 0.18; }
		float edge_distance = abs(y) - edge_width;
		float fill = interval * (1.0 - smoothstep(-width_aa, width_aa, edge_distance));
		float lip = interval * (1.0 - smoothstep(0.58, width_aa + 2.5, abs(edge_distance)));
		float glow = interval * (1.0 - smoothstep(0.0, 14.0, abs(edge_distance)));
		float split = interval * (1.0 - smoothstep(3.0, 16.0, max(0.0, edge_distance)));
		inside = max(inside, fill);
		rim = max(rim, lip);
		halo = max(halo, glow);
		refracted = max(refracted, split);
		displacement += sign(y) * split * (1.6 + 3.0 * opening) * taper;
	}
	vec2 refract_uv = clamp(SCREEN_UV - screen_normal * displacement * pixels_per_unit * SCREEN_PIXEL_SIZE,
		vec2(0.0), vec2(1.0));
	vec3 background = texture(screen_image, refract_uv).rgb;
	vec3 color = mix(background, vec3(0.018, 0.026, 0.067), inside * 0.97);
	color = mix(color, vec3(0.28, 0.48, 0.76), halo * 0.46 * (1.0 - inside));
	vec3 silver = mix(vec3(0.64, 0.83, 1.0), vec3(0.95, 0.99, 1.0), 1.0 - smoothstep(0.0, 5.0, age));
	if (style == 1) {
		color = mix(color, vec3(0.43, 0.04, 0.84), halo * 0.72 * (1.0 - inside));
		silver = mix(vec3(0.69,0.29,1.0),vec3(1.0,0.78,0.96),1.0-smoothstep(0.0,5.0,age));
	}
	color = mix(color, silver, rim * 0.95);
	float alpha = max(max(inside, rim), max(halo * 0.53, refracted * 0.86));
	COLOR = vec4(color, alpha * fade);
}
