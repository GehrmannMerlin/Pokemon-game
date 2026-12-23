shader_type canvas_item;
render_mode unshaded;

uniform vec2 source;
uniform float radius;
uniform float retreat_radius = -300.0;
uniform vec2 takeover_source;
uniform vec4 crest : source_color;

void fragment() {
	// The arena effects viewport is centred around the playable floor.
	vec2 p = FRAGCOORD.xy - 0.5 / SCREEN_PIXEL_SIZE;
	float edge = distance(p, source) - radius;
	float coverage = 1.0 - smoothstep(-108.0, 0.0, edge);
	float rim = 1.0 - smoothstep(0.0, 36.0, abs(edge + 51.0));
	float keep = smoothstep(-108.0, 0.0, distance(p, takeover_source) - retreat_radius);
	COLOR.rgb = mix(COLOR.rgb, crest.rgb, rim * 0.88);
	COLOR.a *= coverage * keep * (1.0 + 2.1 * rim);
}
