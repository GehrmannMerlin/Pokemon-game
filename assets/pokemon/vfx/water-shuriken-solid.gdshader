shader_type canvas_item;
render_mode unshaded;

void fragment() {
	// Recolor every blade pixel while preserving the atlas silhouette and edge alpha.
	COLOR.rgb = vec3(142.0, 220.0, 255.0) / 255.0;
}
