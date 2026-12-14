shader_type canvas_item;
render_mode unshaded;

// Keep the outer corners of the walkable tile clear. The two halves of
// the original General tree use a continuous 32-pixel crown.
varying vec2 pixel;
void vertex() {
	pixel = VERTEX + vec2(0.0, 11.0);
}
void fragment() {
	float side = abs(floor(pixel.x) - 15.5);
	float top = floor(side * side * 0.048);
	// Extend the middle of the foliage at native pixel scale.
	if (pixel.y >= 14.0 && pixel.y < 24.0) {
		vec2 delta = vec2(32.0 - 2.0 * pixel.x, -8.0);
		COLOR = texture(TEXTURE, UV + delta * TEXTURE_PIXEL_SIZE);
		COLOR.rgb *= vec3(0.84, 0.92, 0.82);
	} else if (pixel.y >= 24.0) {
		COLOR = texture(TEXTURE, UV - vec2(0.0, 12.0) * TEXTURE_PIXEL_SIZE);
	}
	if (pixel.y < top || (pixel.y < 9.0 && COLOR.b > COLOR.r * 1.2)) {
		COLOR.a = 0.0;
	}
}
