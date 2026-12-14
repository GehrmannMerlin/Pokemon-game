shader_type canvas_item;
render_mode unshaded;
varying vec4 tint;
void vertex() {
	tint = COLOR;
}
void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	float light = dot(tex.rgb, vec3(0.30, 0.59, 0.11));
	COLOR = vec4(mix(vec3(0.54, 0.78, 1.0), vec3(1.0), light), tex.a * tint.a);
}
