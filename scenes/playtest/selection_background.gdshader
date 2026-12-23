shader_type canvas_item;
render_mode unshaded;

uniform vec4 type_color : source_color;
uniform sampler2D type_icon : filter_linear, repeat_disable;

void fragment() {
	// Keep a soft pool of light behind the portrait and its caption.
	vec2 stage = (UV - vec2(0.407, 0.43)) * vec2(2.45, 1.6);
	float radius = length(stage);
	float light = 0.18 + 0.32 * (1.0 - smoothstep(0.0, 1.0, radius));
	light += 0.33 * smoothstep(0.49, 0.78, UV.y);
	vec3 base = mix(type_color.rgb, vec3(1.0), light);

	// Stagger alternate rows and incline the entire pattern together.
	vec2 p = mat2(vec2(0.985, 0.174), vec2(-0.174, 0.985)) * (UV * vec2(896.0, 640.0));
	p.x += 70.0 * mod(floor(p.y / 102.0), 2.0);
	vec2 cell = mod(p, vec2(140.0, 102.0)) - vec2(70.0, 51.0);
	float d = length(cell);
	float ring = 1.0 - smoothstep(0.75, 1.75, abs(d - 32.0));
	float disc = 1.0 - smoothstep(31.0, 33.0, d);
	// Badge textures contain a colored disc. Isolate the white glyph.
	vec4 badge = texture(type_icon, cell / 42.0 + 0.5);
	float ink = min(type_color.r, min(type_color.g, type_color.b));
	float icon = badge.a * smoothstep(ink + 0.04, 1.0, min(badge.r, min(badge.g, badge.b)));
	icon *= 1.0 - step(21.0, max(abs(cell.x), abs(cell.y)));
	float fade = smoothstep(0.17, 0.59, radius) * (1.0 - smoothstep(0.50, 0.81, UV.y));
	float mark = 0.13 * ring + disc * (0.035 + 0.21 * icon);
	COLOR = vec4(mix(base, vec3(1.0), mark * fade), 1.0);
}
