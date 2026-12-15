shader_type spatial;
render_mode cull_disabled, specular_disabled;

uniform sampler2D atlas : source_color, filter_nearest, repeat_disable;
uniform vec2 player_xz;

void vertex() {
	// MultiMesh translation is the individual root, not the forest origin.
	vec3 root = MODEL_MATRIX[3].xyz;
	vec3 eye = CAMERA_POSITION_WORLD - root;
	vec3 forward = normalize(vec3(eye.x, 0., eye.z));
	// Keep the horizontal tangent level in the pitched camera. Only the
	// convex depth follows the local sightline, avoiding roll at the edges.
	vec3 right = normalize(vec3(INV_VIEW_MATRIX[0].x,0.,INV_VIEW_MATRIX[0].z));
	mat3 yaw = mat3(right,vec3(0.,1.,0.),forward);
	float distance_z = max(dot(eye, INV_VIEW_MATRIX[2].xyz), 1.);
	float shear = dot(eye, right) * INV_VIEW_MATRIX[2].y / distance_z;
	VERTEX = yaw * VERTEX + right * VERTEX.y * shear;
	NORMAL = yaw * NORMAL;
	vec2 delta = root.xz - player_xz;
	if (delta.y > 0. && delta.y < 2.39 && abs(delta.x) < 1.28) {
		COLOR.a = .2;
	}
}

void fragment() {
	vec4 leaf = texture(atlas, UV);
	ALBEDO = leaf.rgb * COLOR.rgb;
	ALPHA = leaf.a;
	ALPHA_SCISSOR_THRESHOLD = .5;
	if (COLOR.a < .5 && mod(floor(FRAGCOORD.x)+2.*floor(FRAGCOORD.y),5.) > .5) {
		discard;
	}
}
