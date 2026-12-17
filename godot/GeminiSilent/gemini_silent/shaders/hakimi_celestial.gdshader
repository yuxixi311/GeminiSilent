shader_type canvas_item;
render_mode unshaded;
varying vec4 paint;
void vertex() {paint = COLOR;}
void fragment() {
	vec4 albedo = texture(TEXTURE, UV);
	// Remove the paper-thin matte at the edges of the painted atlas cells.
	float coverage = smoothstep(0.29, 0.88, albedo.a);
	COLOR = vec4(albedo.rgb * paint.rgb, coverage * paint.a);
}
