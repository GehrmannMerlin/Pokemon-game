shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;

// The rendered fighter is a Sprite3D with pixel_size 1, a fixed heel anchor,
// and an AtlasTexture. Sample only its current cell, never the framebuffer.
uniform sampler2D pose_atlas : source_color, filter_nearest, repeat_disable;
uniform vec2 cell_origin;
uniform vec2 cell_size;
uniform vec2 heel;
uniform bool mirrored;
uniform float direction;
uniform float progress : hint_range(0.0, 1.0);
varying vec2 cell_pixel;

void vertex() {
	// Leave headroom for wide hurt poses. The inverse mapping below keeps
	// the original pixel scale; only the generated vertices expand.
	VERTEX.x *= 1.27;
	cell_pixel = vec2(VERTEX.x, -VERTEX.y) + heel;
}

void fragment() {
	float strength = (0.45 + 0.55 * smoothstep(0.0, 0.15, progress))
		* (1.0 - smoothstep(0.35, 1.0, progress));
	float height = heel.y - cell_pixel.y;
	float phase = height * 0.149 - progress * 9.9;
	float wave = sin(phase) + 0.15 * sin(2.0 * phase + 0.7);
	vec2 pixel = cell_pixel;
	// Successive slices of head, torso and feet bend in opposite directions.
	// The wave recoils and settles before the event expires.
	pixel.x -= direction * strength * 11.8 * wave;
	pixel.y += strength * 1.7 * cos(phase);
	if (mirrored) {
		pixel.x = cell_size.x - pixel.x;
	}
	if (any(lessThan(pixel, vec2(0.0))) || any(greaterThanEqual(pixel, cell_size))) {
		discard;
	}
	vec2 atlas_uv = (cell_origin + floor(pixel) + 0.5) / vec2(textureSize(pose_atlas, 0));
	vec4 ink = texture(pose_atlas, atlas_uv);
	if (ink.a * COLOR.a < 0.18) {
		discard;
	}
	vec3 sheen = mix(vec3(0.31, 0.91, 1.0), vec3(0.78, 0.47, 1.0), 0.5 + 0.5 * wave);
	ALBEDO = mix(ink.rgb * COLOR.rgb, sheen, 0.18 * strength * abs(wave));
}
