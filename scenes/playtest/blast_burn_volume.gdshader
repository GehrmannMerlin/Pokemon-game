shader_type spatial;
render_mode unshaded, blend_mix, cull_back, depth_draw_never, fog_disabled;
uniform sampler2D depth_tex : hint_depth_texture, repeat_disable, filter_nearest;
uniform float clock_s = 0.0;
uniform float seed_v = 0.0;
uniform float strength : hint_range(0.0,1.0) = 1.0;
uniform float cool : hint_range(0.0,1.0) = 0.0;
uniform float shape : hint_range(0.0,1.0) = 0.0;
uniform float morph : hint_range(0.0,1.0) = 0.0;
uniform float reveal : hint_range(0.0,1.0) = 0.0;
varying vec3 proxy_point;
varying vec3 box_center;
varying vec3 box_dim;
varying vec3 local_eye;
float hash3(vec3 p) {
	p=fract(p*0.3183099+vec3(0.17,0.31,0.47));
	p*=17.0;
	return fract(p.x*p.y*p.z*(p.x+p.y+p.z));
}
float noise3(vec3 p) {
	vec3 i=floor(p);
	vec3 f=fract(p);
	vec3 u=f*f*(3.0-2.0*f);
	return mix(mix(mix(hash3(i),hash3(i+vec3(1,0,0)),u.x),mix(hash3(i+vec3(0,1,0)),hash3(i+vec3(1,1,0)),u.x),u.y),
	mix(mix(hash3(i+vec3(0,0,1)),hash3(i+vec3(1,0,1)),u.x),mix(hash3(i+vec3(0,1,1)),hash3(i+vec3(1,1,1)),u.x),u.y),u.z);
}
void vertex(){
	proxy_point=VERTEX;
	box_center=MODEL_MATRIX[3].xyz;
	box_dim=vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));
	local_eye=(INV_VIEW_MATRIX[3].xyz-box_center)/box_dim;
}
vec4 density_at(vec3 p) {
	float y=p.y+0.5;
	float t=clock_s;
	vec3 npos=vec3(p.x*6.8,p.y*3.2-t*1.45,p.z*6.8)+vec3(seed_v*0.73);
	float n=noise3(npos);
	float small=noise3(npos*2.15+vec3(0.0,-t*1.3,seed_v*0.2));
	float tur=n*0.75+small*0.25;
	vec2 shift=vec2(sin(y*8.0-t*2.2+seed_v),cos(y*6.6+t*1.9-seed_v))*0.022;
	vec2 xz=(p.xz-shift)*2.0;
	float r=length(xz);
	float rad=0.87+0.035*sin(y*11.0-t*2.9+seed_v)+0.075*(tur-0.5);
	// Wide rising cylinder with soft turbulence, not a narrowing pointed tip.
	float col_edge=1.0-smoothstep(rad-0.32,rad+0.04,r);
	float col_gate=smoothstep(0.0,0.038,y)*(1.0-smoothstep(0.82,0.998,y));
	float core=1.0-smoothstep(0.24+0.04*tur,0.58+0.02*tur,r);
	float base_glow=exp(-y*20.0)*exp(-r*r*2.9);
	float col_density=col_edge*col_gate*(0.18+0.20*tur+core*(1.42+0.14*tur)+base_glow*0.23);
	float streak=0.91+0.12*tur+0.07*sin(p.x*19.0+p.z*12.0+y*14.0-t*7.0);
	float col_hot=clamp((1.0-smoothstep(0.15,0.76,r))*streak+base_glow*0.16+0.05*tur,0.0,1.0);
	// Real spherical volume and a broad helical vortex. Morph field and
	// actual mesh bounds change continuously together.
	float rr=length(p*2.0);
	float sphere_edge=0.90+0.18*(tur-0.5)+0.06*sin(t*4.0+seed_v);
	float ball_core=1.0-smoothstep(0.22,0.72,rr);
	float sphere_density=(1.0-smoothstep(sphere_edge-0.33,sphere_edge+0.055,rr))*(0.27+0.42*tur+ball_core*1.20);
	float sphere_hot=clamp((1.0-smoothstep(0.18,0.77,rr))*1.02+0.14*tur,0.0,1.0);
	float angle=atan(xz.y,xz.x);
	float helix=0.5+0.5*sin(angle*2.0-y*15.5-t*4.5+seed_v+tur*2.6);
	float vortex_radius=0.39+0.54*smoothstep(0.10,0.93,y)+0.075*sin(y*7.2+t*2.1);
	float vortex_edge=1.0-smoothstep(vortex_radius-0.15,vortex_radius+0.05+0.08*tur,r);
	float band=0.08+0.92*smoothstep(0.20,0.84,helix);
	float mass=exp(-pow((r-vortex_radius*0.53)/0.29,2.0));
	float inner=1.0-smoothstep(0.22,0.52,r);
	float vortex_density=vortex_edge*col_gate*(0.065+mass*band*(1.55+0.32*tur)+inner*band*0.32);
	float clearing=1.0-reveal*(1.0-smoothstep(0.24,0.56,r))* (1.0-smoothstep(0.28,0.67,y));
	vortex_density*=clearing;
	float vortex_hot=clamp(0.25+0.55*helix+0.19*inner+0.07*tur,0.,1.);
	float density=mix(col_density,mix(sphere_density,vortex_density,morph),shape);
	float temp=clamp(mix(col_hot,mix(sphere_hot,vortex_hot,morph),shape),0.0,1.0);
	temp*=1.0-cool*0.77;
	// Saturated crimson shell, rising orange plasma, near-white golden core.
	vec3 red=vec3(1.02,0.025,0.045);
	vec3 orange=vec3(1.65,0.40,0.02);
	vec3 gold=vec3(2.0,1.24,0.23);
	vec3 white_gold=vec3(2.34,2.05,1.34);
	vec3 heat=mix(red,orange,smoothstep(0.04,0.50,temp));
	heat=mix(heat,gold,smoothstep(0.40,0.84,temp));
	heat=mix(heat,white_gold,smoothstep(0.82,1.0,temp));
	heat=mix(heat,vec3(0.41,0.043,0.025),cool*0.63);
	return vec4(heat,density);
}
void fragment(){
	vec3 ro=local_eye;
	vec3 rd=normalize(proxy_point-ro);
	vec3 invr=1.0/(rd+sign(rd)*0.00001+vec3(0.000001));
	vec3 a=(-vec3(0.5)-ro)*invr;
	vec3 b=(vec3(0.5)-ro)*invr;
	vec3 lo=min(a,b);
	vec3 hi=max(a,b);
	float entry=max(max(lo.x,lo.y),max(lo.z,0.0));
	float exit_=min(min(hi.x,hi.y),hi.z);
	// Clip volume integration to the true opaque depth, so shaded debris
	// inside the column is seen through only the gas IN FRONT of the rock.
	float dep=texture(depth_tex,SCREEN_UV).x;
	#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	vec3 ndc=vec3(SCREEN_UV,dep)*2.0-1.0;
	#else
	vec3 ndc=vec3(SCREEN_UV*2.0-1.0,dep);
	#endif
	vec4 vx=INV_PROJECTION_MATRIX*vec4(ndc,1.0);
	vx.xyz/=max(abs(vx.w),0.000001);
	vec3 world_scene=(INV_VIEW_MATRIX*vec4(vx.xyz,1.0)).xyz;
	vec3 opaque=(world_scene-box_center)/box_dim;
	float opaque_t=dot(opaque-ro,rd);
	if (opaque_t>entry && dep>0.000001) {
		exit_=min(exit_,opaque_t);
	}
	if (exit_<=entry || strength<=0.006) discard;
	float dt=(exit_-entry)/24.0;
	vec4 accum=vec4(0.0);
	float jitter=fract(sin(dot(FRAGCOORD.xy,vec2(12.9898,78.233)))*43758.5453);
	for(int i=0;i<24;i++){
		float d=entry+(float(i)+0.22+0.56*jitter)*dt;
		vec4 smp=density_at(ro+rd*d);
		float a_=1.0-exp(-smp.a*dt*7.0*strength);
		accum.rgb+=(1.0-accum.a)*smp.rgb*a_;
		accum.a+=(1.0-accum.a)*a_;
		if(accum.a>0.985) break;
	}
	if(accum.a<0.004) discard;
	vec3 rgb=accum.rgb/max(accum.a,0.0001);
	ALBEDO=rgb;
	ALPHA=accum.a*strength;
}
