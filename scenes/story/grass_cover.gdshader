shader_type canvas_item;
render_mode unshaded;

// Pixel coordinates relative to the shared foot anchor, independent of atlas frame.
varying vec2 local_pixel;
uniform float height_from;
uniform float height_to;
uniform float progress;
uniform float step_x;
uniform float foot_x;
uniform float lift;

void vertex() {
	local_pixel = VERTEX;
}

void fragment() {
	if (COLOR.a > 0.0) {
		float x = floor(local_pixel.x);
		float y = floor(local_pixel.y) - lift;
		// Cross the patch blade by blade when moving sideways.
		float blend = clamp(progress + step_x * x * progress * (1.0 - progress) / 5.0, 0.0, 1.0);
		float cover = mix(height_from, height_to, blend);
		float column = mod(foot_x + x, 16.0);
		float blade = mod(column * 2.0 + floor(column / 5.0), 5.0);
		float edge = min(7.0, floor(cover * (0.78 + blade * 0.09) + 0.5));
		// Expose the actual terrain behind the legs, with a narrow contact shadow.
		if (edge > 0.0 && y >= -edge) {
			COLOR.a = 0.0;
		} else if (edge > 0.0 && y >= -edge - 1.0) {
			COLOR.rgb *= vec3(0.72, 0.84, 0.70);
		}
	}
}
