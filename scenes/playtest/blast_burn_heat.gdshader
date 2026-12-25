shader_type canvas_item;
render_mode unshaded;
uniform sampler2D scene_color : hint_screen_texture, repeat_disable, filter_linear;
uniform float clock_s = 0.0;
uniform float strength : hint_range(0.0, 1.0) = 0.0;
void fragment() {
	vec2 shape = (UV - vec2(0.5)) * 2.0;
	float mask = 1.0 - smoothstep(0.34, 1.0, length(shape));
	float t=clock_s;
	float h=UV.y;
	float wave=sin(h*31.0-t*8.4+UV.x*5.0)+0.43*sin(h*56.0+t*11.5-UV.x*17.0)+0.27*cos(h*81.0-t*16.0);
	float ripple=cos(UV.x*23.0+h*9.0-t*7.4);
	vec2 delta=vec2(wave*7.0,ripple*2.3)*SCREEN_PIXEL_SIZE*mask*strength;
	vec3 clean=texture(scene_color,SCREEN_UV).rgb;
	vec3 warped=texture(scene_color,clamp(SCREEN_UV+delta,vec2(0.001),vec2(0.999))).rgb;
	COLOR=vec4(mix(clean,warped+vec3(0.065,0.017,-0.010)*mask*strength,smoothstep(0.0,0.28,mask)*strength),1.0);
}
