shader_type spatial;
render_mode unshaded, cull_disabled;

// UV.x encodes signed beam height, with VERTEX on the centre line.
// The far ribbon reaches full height before the first detailed batch can end.
void vertex() {
	float d = distance(CAMERA_POSITION_WORLD, (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz);
	VERTEX.y += UV.x * smoothstep(96.0, 114.0, d);
}
void fragment() {
	ALBEDO = vec3(0.34, 0.36, 0.35);
}
