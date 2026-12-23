shader_type canvas_item;
// 像素立绘贴纸描边：只沿不透明轮廓生成白色贴纸边与深色偏移投影，不给透明矩形描边。

uniform sampler2D tex : source_color, filter_nearest, repeat_disable;
uniform vec2 tex_size = vec2(80.0, 80.0);
uniform vec2 display_size = vec2(400.0, 400.0);
uniform vec4 outline_color : source_color = vec4(0.965, 0.953, 0.918, 1.0);
uniform vec4 shadow_color : source_color = vec4(0.031, 0.051, 0.102, 0.90);
uniform vec2 shadow_px = vec2(3.0, 4.0);

uniform vec2 cell_origin = vec2(0.0);
uniform float padding_px = 0.0;

vec4 sample_frame(vec2 uv) {
	vec2 pixel = uv * tex_size - padding_px;
	vec2 bounds = tex_size - 2.0 * padding_px;
	if (any(lessThan(pixel, vec2(0.0))) || any(greaterThanEqual(pixel, bounds))) {
		return vec4(0.0);
	}
	return texture(tex, (cell_origin + floor(pixel) + 0.5) / vec2(textureSize(tex, 0)));
}

float alpha_at(vec2 uv) {
	return sample_frame(uv).a;
}

void fragment() {
	vec2 px = 1.0 / tex_size;
	vec4 base = sample_frame(UV);
	float outline = 0.0;
	if (base.a < 0.5) {
		for (int y = -1; y <= 1; y++) {
			for (int x = -1; x <= 1; x++) {
				if (x == 0 && y == 0) {
					continue;
				}
				outline = max(outline, alpha_at(UV + vec2(float(x), float(y)) * px));
			}
		}
	}
	vec2 shift = shadow_px / display_size;
	float shadow = alpha_at(UV - shift);
	vec4 color = vec4(0.0);
	if (shadow > 0.5) {
		color = shadow_color;
	}
	if (outline > 0.5) {
		color = outline_color;
	}
	if (base.a > 0.5) {
		color = base;
	}
	COLOR = color;
}
