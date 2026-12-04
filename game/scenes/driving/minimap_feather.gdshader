shader_type canvas_item;

void fragment() {
	vec2 edges = min(UV, vec2(1.0) - UV);
	// Fade the panel into the driving view without any fullscreen read or blur.
	float feather = smoothstep(0.0, 0.085, edges.x) * smoothstep(0.0, 0.13, edges.y);
	vec4 tile = texture(TEXTURE, UV);
	COLOR = vec4(tile.rgb, tile.a * feather);
}
