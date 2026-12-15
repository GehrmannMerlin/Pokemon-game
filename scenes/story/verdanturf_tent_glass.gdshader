shader_type spatial;
render_mode blend_mix, cull_back, specular_schlick_ggx, depth_prepass_alpha;

uniform float presence : hint_range(0.0, 1.0) = 1.0;
uniform vec3 blue_deep : source_color = vec3(0.20, 0.42, 0.68);
uniform vec3 blue_sky : source_color = vec3(0.43, 0.74, 0.93);
uniform vec3 reflection : source_color = vec3(0.85, 0.95, 0.99);
varying vec3 pane_pos;

void vertex() {
	pane_pos = VERTEX - vec3(2.5, 0.0, 2.321);
}

void fragment() {
	float h = clamp((pane_pos.y - 0.853) / 1.101, 0.0, 1.0);
	float a = atan(pane_pos.x, pane_pos.z / 0.929);
	// Frost-blue sky reflection sits high in the glass: wide enough to
	// survive the story camera, with a tight pale highlight along its edge.
	float upper = smoothstep(0.40, 0.92, h);
	float tilt = 0.69 + 0.095 * sin(a * 2.0 + 0.55);
	float band = 1.0 - smoothstep(0.125, 0.230, abs(h - tilt));
	float edge = 1.0 - smoothstep(0.031, 0.056, abs(h - tilt - 0.064));
	float large = 0.50 + 0.50 * smoothstep(-0.40, 0.82, sin(a * 2.0 + 1.27));
	float fresnel = pow(1.0 - max(0.0,dot(normalize(NORMAL),normalize(VIEW))), 2.23);
	float shine = min(0.87, (0.42 * band + 0.34 * edge) * large + 0.36 * fresnel);
	vec3 glass = mix(blue_deep, blue_sky, 0.41 + 0.34*upper);
	ALBEDO = mix(glass, reflection, shine);
	EMISSION = mix(glass, reflection, shine) * (0.08 + 0.13 * shine);
	ROUGHNESS = 0.23;
	METALLIC = 0.0;
	SPECULAR = 0.51;
	// Expose the subtly ribbed inner lining through the blue layer.
	// Compound the player's visibility fade without changing the glass tint.
	ALPHA = clamp(0.64 + 0.17*fresnel + 0.15*shine, 0.0, 0.94) * presence;
}
