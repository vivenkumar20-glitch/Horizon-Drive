shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled;

uniform sampler2D blades : source_color, filter_linear_mipmap, repeat_disable;
varying float tip;

void vertex() {
	// The authored mesh outlines individual blades; upturned normals soften thin back faces.
	NORMAL = normalize(NORMAL * 0.35 + vec3(0.0, 1.0, 0.0));
	tip = clamp(VERTEX.y / 0.28, 0.0, 1.0);
}

void fragment() {
	// Both sides of a sunlit blade should keep the upward canopy normal.
	if (!FRONT_FACING) { NORMAL = -NORMAL; }
	vec4 texel = texture(blades, UV);
	float variation = clamp(texel.g * 1.6, 0.0, 0.45);
	ALBEDO = mix(vec3(0.12, 0.15, 0.046), vec3(0.43, 0.49, 0.19), 0.65 * tip + variation);
	ROUGHNESS = 1.0;
}
