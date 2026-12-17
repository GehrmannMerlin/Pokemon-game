shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;

uniform sampler2D pose_atlas : source_color, filter_nearest, repeat_disable;
uniform vec2 cell_origin;
uniform vec2 cell_size;
uniform vec2 heel;
uniform bool mirrored;
uniform float power : hint_range(0.0, 1.0);
uniform float clock;
varying vec2 cell_pixel;

void vertex() {
	VERTEX.x *= 1.42;
	cell_pixel = vec2(VERTEX.x, -VERTEX.y) + heel;
}

void fragment() {
	vec2 pixel = cell_pixel;
	float band = floor((pixel.y + sin(clock * 9.0) * 3.0) / 5.0);
	float wave = sin(pixel.y * 0.162 - clock * 16.0);
	float seam = sin(band * 2.29 + clock * 14.1);
	pixel.x += (wave * 12.0 + seam * 6.3) * power;
	pixel.y += cos(pixel.y * 0.27 - clock * 21.0) * 1.2 * power;
	if (mirrored) {
		pixel.x = cell_size.x - pixel.x;
	}
	if (any(lessThan(pixel, vec2(0.0))) || any(greaterThanEqual(pixel, cell_size))) {
		discard;
	}
	vec2 texel = (cell_origin + floor(pixel) + 0.5) / vec2(textureSize(pose_atlas, 0));
	vec4 ink = texture(pose_atlas, texel);
	if (ink.a * COLOR.a < 0.18) {
		discard;
	}
	vec3 sheen = mix(vec3(0.89, 0.28, 0.63), vec3(1.0, 0.85, 0.94), 0.5 + 0.5 * wave);
	ALBEDO = mix(ink.rgb * COLOR.rgb, sheen, power * (0.08 + 0.24 * abs(seam)));
}
