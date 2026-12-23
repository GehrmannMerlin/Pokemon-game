shader_type canvas_item;
render_mode unshaded;

// 选主角与设置昵称共用的「绯红纸影」背景。
// 取色与精灵球简笔图形来自 scenes/lobby/party_background.gdshader；
// 这里把交错球纹做成规则平铺，覆盖整张画布，并沿用同样的缓慢往返节奏。

uniform vec4 crimson : source_color = vec4(0.839, 0.106, 0.235, 1.0);
uniform vec4 crimson_dark : source_color = vec4(0.718, 0.075, 0.180, 1.0);
uniform vec4 pattern_color : source_color = vec4(0.992, 0.973, 0.965, 1.0);
uniform float pattern_alpha : hint_range(0.0, 1.0) = 0.18;
uniform float split_edge = 820.0;
uniform float sway_x = 22.0;
uniform float sway_y = 36.0;
uniform float sway_speed = 0.39;

const vec2 LOGICAL_GRID = vec2(448.0, 320.0);
const vec2 CELL = vec2(224.0, 196.0);
const float BALL_RADIUS = 64.0;
const float STROKE = 5.0;

void fragment() {
	vec2 p = floor(UV * LOGICAL_GRID) * 2.0;
	vec3 color = crimson.rgb;
	if (p.x + p.y * 0.46 > split_edge) {
		color = crimson_dark.rgb;
	}

	vec2 q = p + vec2(sway_x, sway_y) * sin(TIME * sway_speed);
	float row = floor(q.y / CELL.y);
	q.x += mod(row, 2.0) * CELL.x * 0.5;
	q = mod(q, CELL) - CELL * 0.5;

	float d = length(q);
	float belt = abs(dot(q, vec2(0.47, 0.883)));
	float inner = BALL_RADIUS * 0.27;
	bool stroke = (d > BALL_RADIUS - STROKE && d < BALL_RADIUS)
		|| (d > inner && d < inner + STROKE)
		|| (belt < 3.5 && d > inner && d < BALL_RADIUS);
	if (stroke) {
		color = mix(color, pattern_color.rgb, pattern_alpha);
	}
	COLOR = vec4(color, 1.0);
}
