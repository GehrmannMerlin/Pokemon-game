shader_type canvas_item;
render_mode unshaded, blend_add;
uniform float phase;
uniform float charge;

void fragment() {
	vec2 px = TEXTURE_PIXEL_SIZE;
	float mask = texture(TEXTURE, UV).a;
	float rim = 0.0;
	for (int i = 0; i < 8; i++) {
		float a = float(i) * 0.785398;
		vec2 d = round(vec2(cos(a), sin(a)) * 2.0);
		rim = max(rim, abs(texture(TEXTURE, UV + d * px).a - mask));
	}
	vec2 p = floor(UV / px);
	float flicker = smoothstep(-0.6, 0.45, sin(p.x * 0.46 + p.y * 0.27 + phase));
	COLOR = vec4(mix(vec3(1.0,0.48,0.02),vec3(1.0,1.0,0.62),flicker),
		charge * (rim * (0.38 + 0.58 * flicker) + mask * 0.1));
}
