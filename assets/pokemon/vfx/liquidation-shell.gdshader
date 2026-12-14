shader_type canvas_item;
render_mode unshaded;

uniform vec2 extent;
uniform vec2 radii;
uniform vec2 heading = vec2(1.0, 0.0);
uniform float age = 0.0;
uniform float power = 0.0;

void fragment() {
	vec2 screen = (UV - 0.5) * extent;
	vec2 side = vec2(-heading.y, heading.x);
	vec2 p = vec2(dot(screen, heading), dot(screen, side)) / radii;
	float flow = age * 24.0;
	float wave = sin(p.x * 11.0 + flow) * 0.043 + sin(p.x * 20.0 + flow * 1.3) * 0.021;
	float forward = p.x * (p.x > 0.0 ? 1.12 : 0.68);
	float taper = mix(0.50, 1.0, smoothstep(-1.36, 0.20, p.x));
	float cross = (p.y + wave) / taper;
	float distance = length(vec2(forward, cross));
	float inside = 1.0 - smoothstep(0.96, 1.03, distance);
	float rim = smoothstep(0.66, 0.93, distance) * inside;
	float nose = smoothstep(0.23, 0.85, p.x) * rim;
	float ripple = sin(p.x * 7.7 + flow + p.y * 4.2) + sin(p.y * 24.0 - p.x * 3.3 + flow * 0.30);
	float streaks = smoothstep(0.84, 1.78, ripple) * inside;
	float foam = smoothstep(0.04, 0.76, streaks) * rim;
	vec3 color = mix(vec3(0.04, 0.23, 0.61), vec3(0.02, 0.66, 0.93), clamp(rim + streaks * 0.38, 0.0, 1.0));
	color = mix(color, vec3(0.90, 0.99, 1.0), clamp(nose * 0.80 + foam * 0.76, 0.0, 1.0));
	float opacity = inside * (0.13 + rim * 0.62 + streaks * 0.18 + nose * 0.17);
	COLOR = vec4(color, opacity * power);
}
