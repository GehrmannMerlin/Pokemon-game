// Integrate a rotating turbulent shell in local sphere coordinates. The
// screen sample stays transparent through the lens, including during hitstop.
vec4 orb_field(vec2 uv, vec2 screen, vec2 pixel, float style, float fade, float t) {
	vec2 p = (uv-.5)*3.5;
	float r = length(p);
	float safe = 1.-smoothstep(1.36,1.73,r);
	float n = field(vec3(p*2.7,t*2.3));
	vec2 ray = p/max(.001,r);
	if(style>.05 && style<.94) {
		float ripple = sin(16.*r-t*17.+n*2.);
		float wall = exp(-abs(r-.93+.045*ripple)*13.);
		float lens = 1.-smoothstep(.63,1.22,r);
		vec3 bg = texture(scene,screen+pixel*ray*safe*(4.*ripple+3.)*lens).rgb;
		vec3 light = vec3(1.,.28,.88)*(.30*wall+.19*lens)+vec3(.49,.28,.8)*pow(.5+.5*ripple,4.)*.32*lens;
		return vec4(bg+light,fade*safe);
	}
	bool shadow = style<.05;
	float dir = shadow ? -1. : 1.;
	float core = 1.-smoothstep(.49,.94,r);
	vec3 sum = vec3(0.);
	float opacity = 0.;
	for(int i=0;i<16;i++) {
		float z = 1.23-.164*float(i);
		float dist = length(vec3(p,z));
		if(dist>1.51) continue;
		float a = dir*t*3.6 + z*1.9 + dist*3.7 + n*.92;
		vec2 q = mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)))*p;
		vec3 v = vec3(q*2.55,z*2.7-t*dir*1.55);
		float g = field(v);
		g = .6*g+.29*field(v*2.6+g*2.1)+.11*field(v*6.2-g);
		float shell = 1.-smoothstep(.78,1.2,dist-(g-.5)*.68);
		float flame = smoothstep(.42,.82,g);
		float rim = exp(-abs(dist-.94-(g-.5)*.48)*12.);
		float a0 = (1.-opacity)*min(.96,.32*shell+.46*rim*flame);
		float heat = min(1.,1.44*flame+.53*rim);
		vec3 ink = mix(vec3(.045,.009,.115),vec3(.57,.105,.91),heat);
		ink += vec3(.49,.36,.45)*pow(heat,5.);
		ink *= 1.-.93*core;
		vec3 ki = mix(vec3(.95,.22,.025),vec3(1.,.86,.25),heat);
		ki += vec3(.4,.65,.85)*core+vec3(.21,.19,.09)*rim;
		sum += a0*(shadow ? ink : ki);
		opacity += a0;
	}
	float halo = exp(-abs(r-1.)*3.)*(.18+n*.46);
	sum += halo*(shadow ? vec3(.41,.015,.68) : vec3(1.,.51,.06));
	vec3 bg = texture(scene,screen+ray*pixel*(n*8.-2.)*dir*safe).rgb;
	return vec4(sum+bg*(1.-opacity),safe*fade*min(1.,opacity*3.+halo));
}
