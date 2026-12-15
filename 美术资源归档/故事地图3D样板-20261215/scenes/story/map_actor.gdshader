shader_type spatial;
render_mode unshaded, cull_disabled;

// Camera-facing actor sprites in the story perspective layer. The cutout
// mirrors grass_cover.gdshader in 3D local space so tall grass still trims the
// actor's feet after the map is rendered on the tilted ground plane.
uniform sampler2D atlas_tex : source_color, filter_nearest, repeat_disable;
uniform float cover_from = 0.0;
uniform float cover_to = 0.0;
uniform float cover_progress = 0.0;
uniform float cover_step_x = 0.0;
uniform float cover_foot_x = 0.0;

varying float local_x;
varying float local_y;

void vertex() {
	local_x = VERTEX.x;
	local_y = VERTEX.y;
}

void fragment() {
	vec4 color = texture(atlas_tex, UV);
	if (color.a < 0.18) {
		discard;
	}
	float cover = mix(cover_from, cover_to, clamp(
		cover_progress + cover_step_x * floor(local_x) * cover_progress * (1.0 - cover_progress) / 5.0,
		0.0, 1.0));
	if (cover > 0.0) {
		float column = mod(cover_foot_x + floor(local_x), 16.0);
		float blade = mod(column * 2.0 + floor(column / 5.0), 5.0);
		float edge = min(7.0, floor(cover * (0.78 + blade * 0.09) + 0.5));
		if (edge > 0.0 && local_y > 0.0 && local_y <= edge) {
			discard;
		} else if (edge > 0.0 && local_y > edge && local_y <= edge + 1.0) {
			color.rgb *= vec3(0.72, 0.84, 0.70);
		}
	}
	ALBEDO = color.rgb;
}
