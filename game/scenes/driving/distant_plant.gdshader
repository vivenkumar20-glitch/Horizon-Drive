shader_type spatial;
render_mode unshaded, cull_disabled;
uniform sampler2D portrait : source_color, filter_linear_mipmap, repeat_disable;

void vertex() {
	vec3 center = MODEL_MATRIX[3].xyz;
	float d = distance(CAMERA_POSITION_WORLD, center);
	// Each card expands behind its own mesh before the detailed blades recede.
	float near_weight = smoothstep(256.0 * INSTANCE_CUSTOM.r - 20.0, 256.0 * INSTANCE_CUSTOM.r - 10.0, d);
	float far_weight = 1.0 - smoothstep(256.0 * INSTANCE_CUSTOM.g - 30.0, 256.0 * INSTANCE_CUSTOM.g, d);
	vec3 right = normalize(vec3(INV_VIEW_MATRIX[0].x, 0.0, INV_VIEW_MATRIX[0].z));
	float width = length(MODEL_MATRIX[0].xyz);
	float height = length(MODEL_MATRIX[1].xyz);
	vec3 world = center + (right * VERTEX.x * width + vec3(0.0, (VERTEX.y + 0.5) * height, 0.0)) * near_weight * far_weight;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(world, 1.0);
}

void fragment() {
	vec4 sample_color = texture(portrait, UV);
	ALBEDO = sample_color.rgb;
	ALPHA = sample_color.a;
	ALPHA_SCISSOR_THRESHOLD = 0.28;
}
