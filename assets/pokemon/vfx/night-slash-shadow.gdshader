shader_type canvas_item;
render_mode unshaded;

void fragment() {
	float body = texture(TEXTURE, UV).a;
	vec2 pixel = TEXTURE_PIXEL_SIZE * 1.4;
	float edge = max(texture(TEXTURE, UV + vec2(pixel.x, 0.0)).a,
		texture(TEXTURE, UV - vec2(pixel.x, 0.0)).a);
	edge = max(edge, texture(TEXTURE, UV + vec2(0.0, pixel.y)).a);
	edge = max(edge, texture(TEXTURE, UV - vec2(0.0, pixel.y)).a);
	vec3 violet = vec3(0.68, 0.32, 0.99);
	vec3 ink = vec3(0.09, 0.045, 0.18);
	COLOR = vec4(mix(violet, ink, body), max(body, edge * 0.88));
}
