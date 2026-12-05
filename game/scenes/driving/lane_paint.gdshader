shader_type spatial;

uniform sampler2D aggregate : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 cream : source_color;

// Strip UVs are signed lateral distance and route station in metres.
void fragment() {
	float grain = texture(aggregate, UV * 0.38).g;
	float wear = 1.0 - smoothstep(0.40, 0.56, grain);
	float near_weight = 1.0 - smoothstep(9.0, 28.0, -VERTEX.z);
	ALBEDO = cream.rgb * (1.0 - 0.54 * wear * near_weight);
	ROUGHNESS = 1.0;
}
