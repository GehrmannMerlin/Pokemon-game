shader_type canvas_item;
render_mode unshaded;

// 以逻辑像素为单位做阶梯斜切，交错半格排列的球纹缓慢往返。
void fragment() {
	vec2 p = floor(UV * vec2(448.0, 320.0)) * 2.0;
	float edge = p.x + p.y * 0.46;
	vec3 ink = vec3(0.839, 0.105, 0.235);
	if (edge > 596.0) { ink = vec3(0.716, 0.076, 0.182); }
	if (edge > 702.0) {
		vec2 q = p - vec2(692., 224.) + vec2(46., 75.) * sin(TIME * 0.39);
		float row = floor((q.y + 197.) / 394.);
		q.x += mod(row, 2.) * 227.;
		q = mod(q + vec2(227.,197.), vec2(454.,394.)) - vec2(227.,197.);
		float d = length(q);
		float belt = abs(dot(q,vec2(0.47,0.883)));
		bool stroke = (d > 156. && d < 184.) || (d > 46. && d < 65.) || (belt < 10. && d > 56. && d < 170.);
		ink = stroke ? vec3(0.992,0.992,1.) : vec3(0.905,0.906,0.961);
	}
	if (p.y >= 570. && edge > 702.) { ink = vec3(0.033,0.029,0.048); }
	COLOR = vec4(ink, 1.);
}
