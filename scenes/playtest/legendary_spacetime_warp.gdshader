shader_type canvas_item;
render_mode unshaded;

// UV is local to the fullscreen ColorRect. Map offsets back into SCREEN_UV
// using the actual viewport ratio, not a hardcoded window resolution.
uniform sampler2D court : hint_screen_texture, repeat_disable, filter_linear;
uniform bool slice_mode = false;
uniform vec2 extent;
uniform vec2 pivot;
uniform vec2 source_point;
uniform vec2 axis;
uniform vec2 guard_a;
uniform vec2 guard_b;
uniform float guard_radius;
uniform float span;
uniform float width;
uniform float power;
uniform float elapsed;

float mask_actors(vec2 p) {
	float r = min(distance(p, guard_a), distance(p, guard_b));
	return smoothstep(.64 * guard_radius, 1.55 * guard_radius, r);
}

float hash_cell(vec2 p) {
	vec3 v = fract(p.xyx * vec3(.1031, .11369, .13787));
	v += dot(v, v.yzx + 19.19);
	return fract((v.x + v.y) * v.z);
}

vec4 split(vec2 p, vec2 uv, vec2 normal) {
	float along = dot(p - pivot, axis);
	float side = dot(p - pivot, normal);
	float lateral = abs(side);
	float u = abs(along) / max(span, 1.);
	float taper = 1. - smoothstep(.34, 1., u);
	float edge = lateral - width * (1. - min(1., u * u));
	float slip = sign(side) * power * taper * (1. - smoothstep(146., 500., lateral));
	// Shear along the fault and pull slightly away from its lips. Sample the
	// old position AND the new one when protecting the two live combatants.
	vec2 offset = (axis * (13. + 1.32 * width) + normal * 4.) * slip;
	float guard = min(mask_actors(p), mask_actors(p - offset));
	vec3 scene = texture(court, clamp(uv - offset * guard / extent, vec2(.001), vec2(.999))).rgb;
	float seam = 1. - smoothstep(-.55, .92, edge);
	float halo = 1. - smoothstep(0., 38. + width, abs(edge));
	vec3 hue = mix(vec3(.28,.09,.77), vec3(1.,.14,.55), smoothstep(-8., 8., side));
	vec3 col = scene * mix(vec3(.74,.57,.85), vec3(.81,.69,.94), taper);
	col += (hue * .47 + vec3(.14,.06,.22)) * halo * halo * (1. - seam) * taper;
	// Violet nebula, moving filaments and stars inside the separation only.
	if (seam > .001 && u < 1.) {
		vec2 q = vec2(along, side);
		float cloud = .5 + .5 * sin(along * .043 + side * .17 + 1.4 * sin(side * .1 + elapsed));
		float flow = .5 + .5 * sin(5. * cloud + elapsed * 2.5 + side * .19);
		vec3 nebula = vec3(.056,.014,.16) + mix(vec3(.24,.01,.43), vec3(.04,.15,.52), flow) * cloud * cloud;
		vec2 cell = (q + vec2(elapsed * 16., 0.)) / vec2(11., 8.);
		float h = hash_cell(floor(cell));
		float star = 1. - smoothstep(.014, .105, length(fract(cell) - vec2(.18 + .66*h, .16 + .64*fract(h*71.))));
		nebula += vec3(.78,.9,1.) * star * step(.40, h);
		nebula += hue * .8 * (1. - smoothstep(0., max(1., width*.43), abs(edge)));
		col = mix(col, nebula, seam * smoothstep(0., .08, taper));
	}
	return vec4(col, power * guard);
}

vec4 time_echo(vec2 p, vec2 uv, vec2 normal) {
	vec2 v = p - pivot;
	float r = length(v);
	float run = dot(v, axis);
	float side = dot(v, normal);
	float tooth = fract((run + 7. * side / 50.) / 48. + elapsed * .74);
	float band = smoothstep(.04, .18, tooth) * (1. - smoothstep(.74, .96, tooth));
	float corridor = (1. - smoothstep(64., 270., abs(side)))
		* (1. - smoothstep(32., 180., run))
		* smoothstep(-160., 20., dot(p - source_point, axis));
	float shock = 1. - smoothstep(0., 86., abs(r - span));
	float strength = clamp(.12 + corridor * .60 + shock * .75, 0., 1.);
	// Stagger the optical echoes in discrete bands of accelerated/reversed
	// court detail. No scene pause, camera offset or actor motion is involved.
	vec2 offset = (axis * (8. + band * 15.) + normal * (band - .4) * 7.) * strength * power;
	float protected = min(mask_actors(p), min(mask_actors(p + offset), mask_actors(p - offset)));
	offset *= protected;
	vec3 base = texture(court, uv).rgb;
	vec3 past = texture(court, uv - offset / extent).rgb;
	vec3 future = texture(court, uv + offset / extent).rgb;
	vec3 col = mix(base, vec3(future.r, base.g, past.b), strength * .65);
	col = mix(col, past * vec3(.58,.97,1.16), band * .68 * strength);
	col += max(future - base, vec3(.0)) * vec3(.39,.44,.74) * strength;
	col *= mix(vec3(.46,.58,.84), vec3(.60,.76,.97), strength);
	col += vec3(.03,.18,.38) * shock * shock + vec3(.03,.09,.21) * corridor;
	return vec4(col, power * protected);
}

void fragment() {
	vec2 p = UV * extent;
	vec2 normal = vec2(-axis.y, axis.x);
	if (slice_mode) {
		COLOR = split(p, SCREEN_UV, normal);
	} else {
		COLOR = time_echo(p, SCREEN_UV, normal);
	}
}
