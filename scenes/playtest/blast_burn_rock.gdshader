shader_type spatial;
render_mode unshaded, cull_back;
uniform float clock_s=0.0;
uniform float heat=1.0;
uniform float seed_v=0.0;
varying vec3 pos_v;
varying vec3 norm_world;
void vertex() {
	pos_v=VERTEX;
	norm_world=normalize((MODEL_MATRIX*vec4(NORMAL,0.0)).xyz);
}
void fragment() {
	vec3 n=normalize(norm_world);
	float grain=fract(sin(dot(floor(pos_v*15.0+seed_v),vec3(53.3,117.2,51.7)))*7589.319);
	float lit=0.23+0.52*max(0.0,dot(n,normalize(vec3(-0.62,-0.41,0.8))))+0.17*max(0.0,-n.y);
	vec3 cool_color=mix(vec3(0.16,0.083,0.049),vec3(0.42,0.25,0.14),grain*0.27+0.55*lit);
	vec3 warm_color=mix(vec3(0.30,0.105,0.040),vec3(0.87,0.35,0.083),lit*0.78);
	vec3 stone=mix(cool_color,warm_color,heat*0.88);
	stone+=vec3(0.39,0.10,0.016)*heat*pow(max(0.0,-n.y),1.1);
	ALBEDO=stone;
}
