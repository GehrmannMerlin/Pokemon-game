shader_type canvas_item;
render_mode unshaded;
uniform sampler2D scene : hint_screen_texture, repeat_disable, filter_linear;
uniform float clock;

// Continuous noise on a rotating cylinder. No angular seam at the rear.
float hash3(vec3 p) {
	p = fract(p * vec3(.1031,.1030,.0973));
	p += dot(p, p.yxz + 33.33);
	return fract((p.x + p.y)*p.z);
}
float field(vec3 p) {
	vec3 b = floor(p);
	vec3 u = fract(p);
	u = u*u*(3.0-2.0*u);
	vec3 k = vec3(0.,1.,0.);
	vec4 a = vec4(hash3(b),hash3(b+k.yxx),hash3(b+k.xyx),hash3(b+k.yyx));
	vec4 d = vec4(hash3(b+k.xxy),hash3(b+k.yxy),hash3(b+k.xyy),hash3(b+1.));
	vec4 v = mix(a,d,u.z);
	return mix(mix(v.x,v.y,u.x),mix(v.z,v.w,u.x),u.y);
}
// Horizontal vortices share the rotating noise field, but ice diffuses into
// a broad, low bank. Local +X follows the projected path, even on steep shots.
vec4 stream(vec2 uv, vec2 screen, vec2 pixel, float frost, float slash, float t) {
	vec2 p = uv*2.-1.;
	float edge = (1.-smoothstep(.61,1.,abs(p.x)))*(1.-smoothstep(mix(.46,.78,slash),1.,abs(p.y)));
	float noise = field(vec3(p*vec2(2.,3.)-vec2(t*4.,0.),t*2.));
	if(slash>.5) {
		float arc = p.x-.47+1.35*p.y*p.y;
		float taper = max(0.,1.-p.y*p.y);
		float cut = exp(-abs(arc)*44.);
		float sheet = exp(-abs(arc+.115*taper)*6.)*(.47+.42*noise);
		float wake = exp(-abs(arc+.49)*2.7)*noise*noise;
		float line = smoothstep(.36,.86,sin(p.y*29.+t*13.+noise*5.))*.35;
		float alpha = edge*min(1.,cut+sheet+wake*line);
		vec3 rgb = mix(vec3(.33,.87,.96),vec3(.96,1.,1.),clamp(cut+sheet*.57,0.,1.));
		vec3 bg = texture(scene,screen+pixel*vec2(4.,-3.)*sheet).rgb;
		return vec4(mix(bg,rgb,alpha),edge);
	}
	float x = p.x;
	float y = p.y+.125*sin(4.*x-t*7.)+.22*(noise-.5);
	float width = .49+.12*sin(x*2.7+.5)+.11*frost;
	vec3 rgb = vec3(0.);
	float a = 0.;
	for(int j=0;j<14;j++){
		float z = .91-float(j)*.14;
		float r = length(vec2(y,z));
		float twist = x*mix(4.7,2.8,frost)-t*7.+noise;
		vec2 ring = mat2(vec2(cos(twist),sin(twist)),vec2(-sin(twist),cos(twist)))*vec2(y,z);
		vec3 v = vec3(x*1.85-t*3.2,ring*3.);
		float n = field(v);
		n = .64*n+.25*field(v*2.4+n)+.11*field(v*5.7);
		float flank = (r-width*(.58+.7*(n-.5)))/(.19+.21*frost);
		float shell = exp(-flank*flank);
		float front = 1.-smoothstep(.49,.93,x+.51*r*r);
		float tail = smoothstep(-1.,-.12,x+n*.24-.42*r);
		float plume = 1.-smoothstep(.39,.91,r+.21*x*x+.19*(noise-.5));
		float density = shell*front*tail*plume*smoothstep(.28,.77,n)*(.32+.035*frost);
		vec3 tint = mix(vec3(.37,.76,.76),vec3(.26,.69,1.),frost);
		vec3 local = mix(tint,vec3(.96,1.,1.),smoothstep(.29,.81,n+.15*z));
		rgb += (1.-a)*density*local;
		a += (1.-a)*density;
	}
	vec3 bg = texture(scene,screen+pixel*vec2(noise-.5,y)*a*6.).rgb;
	return vec4(rgb+bg*(1.-a),edge*min(1.,a*3.));
}

#include "res://scenes/playtest/orb_field.gdshaderinc"

void fragment() {
	if(COLOR.r>.99 && COLOR.g>.99) {
		COLOR = orb_field(UV,SCREEN_UV,SCREEN_PIXEL_SIZE,COLOR.b,COLOR.a,clock);
	} else if(COLOR.b>.5) {
		float fade = COLOR.a;
		COLOR = stream(UV,SCREEN_UV,SCREEN_PIXEL_SIZE,COLOR.g,COLOR.r,clock);
		COLOR.a *= fade;
	} else {
	float dragon = COLOR.g;
	float fire = COLOR.r;
	float fade = COLOR.a;
	vec2 q = vec2((UV.x-.5)*2.48, (.98-UV.y*1.11)/.81);
	float t = clock*(1.+.3*dragon);
	float x = q.x-.074*sin(q.y*6.-t*4.)-.036*sin(q.y*12.+t*5.);
	float gust = field(vec3(x*3.,q.y*4.-t*2.,t*1.6))-.5;
	vec3 light = vec3(0.);
	float alpha = 0.;
	// March from the viewer to the far bank. The hollow core lets the far wall show through.
	for(int i=0;i<20;i++){
		float z = .997-float(i)*.105;
		float h = q.y+z*.145;
		if(h<-.05 || h>1.17) continue;
		float waist = .35+.28*(1.-smoothstep(0.,.30,h))+.51*smoothstep(.29,1.06,h);
		waist = mix(waist,.16+.8*smoothstep(.02,.94,h)+.14*h,dragon);
		float theta = 9.2*h-t*6.1+.67*gust+.41*sin(h*9.-t*3.);
		vec2 ring = mat2(vec2(cos(theta),sin(theta)),vec2(-sin(theta),cos(theta)))*vec2(x,z);
		float r = length(ring);
		if(r>waist+.36 || r<.06) continue;
		vec3 loc = vec3(ring*3.35,(h-t*.48)*4.2);
		float billow = field(loc);
		float ripple = field(loc*2.7+billow*1.7+vec3(t*.65,0.,0.));
		float grain = field(loc*6.7+ripple*.8);
		float rough = .54*billow+.31*ripple+.15*grain;
		float w = waist*(.77+.50*(rough-.5)+.12*gust);
		float radial = (r-w)/(.15+.105*fire+.07*h);
		float helix = sin(26.*h-t*11.+2.6*x+z*2.+gust*3.+rough*4.);
		float veil = exp(-radial*radial*1.3);
		float cap = smoothstep(-.04,.07,h)*(1.-smoothstep(.69,1.08,h+(.5-rough)*.58+gust*.23));
		float strength = rough+.125*helix+.13*veil;
		float density = cap*veil*smoothstep(.29,.77,strength);
		float lit = clamp((strength-.34)*1.78+z*.13,0.,1.);
		vec3 cold = mix(vec3(.12,.37,.52),vec3(.66,.91,.97),lit);
		cold = mix(cold,vec3(.98,1.,1.),smoothstep(.67,1.,lit));
		vec3 hot = mix(vec3(.67,.085,.018),vec3(1.,.37,.025),smoothstep(.15,.59,lit));
		hot = mix(hot,vec3(1.,.93,.46),smoothstep(.51,.92,lit));
		if(dragon>.5) {
			cold = mix(vec3(.18,.08,.54),vec3(.69,.48,1.),lit);
			float glint = smoothstep(.77,1.,lit+.14*helix);
			cold = mix(cold,vec3(.36,1.,.94),glint);
			density *= 1.18;
		}
		float coverage = (1.-alpha)*density*mix(.42,.56,fire);
		light += coverage*mix(cold,hot,fire);
		alpha += coverage;
	}
	vec2 offset = vec2(gust,sin(q.y*19.-t*10.)*.33)*SCREEN_PIXEL_SIZE*4.;
	vec3 bg = texture(scene,SCREEN_UV+offset*alpha).rgb;
	float glow = exp(-x*x*3.6)*smoothstep(-.04,.17,q.y)*(1.-smoothstep(.57,1.08,q.y));
	light += vec3(.36,.084,.008)*glow*fire;
	// Thin the near wall around the fighter's feet without cutting a hard hole.
	float opening = exp(-x*x*12.0 - (q.y-.115)*(q.y-.115)*75.);
	float mask = (1.-opening*mix(.27,.64,fire))*smoothstep(0.,.09,UV.y)*(1.-smoothstep(.91,1.,UV.y))*(1.-smoothstep(.96,1.23,abs(q.x)));
	COLOR = vec4(light+bg*(1.-alpha), mask*fade*min(1.,alpha*4.+glow*fire));
}
}
