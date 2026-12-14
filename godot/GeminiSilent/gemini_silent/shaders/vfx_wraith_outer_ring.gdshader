shader_type canvas_item;
// Pure u_time Wraith Form Horizontal Floor Outer-Ring Radial Mask Shader (D-021 v2.2).
// Isolates & illuminates the sleek outer astrolabe rim of `vfx_hd_06` + crisp glowing outer geometric halo
// so the outer ring's horizontal radial expand/contract breathing rhythm reads crisply on the ground plane!

uniform float u_time = 0.0;
uniform float u_pulse_norm : hint_range(0.0, 1.0) = 0.5;
uniform vec4 u_color_primary : source_color = vec4(0.32, 0.96, 1.00, 1.0);
uniform vec4 u_color_accent : source_color = vec4(0.92, 0.54, 1.00, 1.0);
uniform float u_alpha_scale : hint_range(0.0, 1.0) = 1.0;

void fragment() {
	if (u_alpha_scale <= 0.002) {
		COLOR = vec4(0.0);
	} else {
		vec2 p = UV * 2.0 - 1.0;
		float r = length(p);
		if (r >= 0.995) {
			COLOR = vec4(0.0);
		} else {
			vec4 tex = texture(TEXTURE, UV);
			float ang = atan(p.y, p.x);

			// Radial mask cleanly isolating the outer rim band (r in 0.62..0.98)
			float outer_band = smoothstep(0.56, 0.72, r) * smoothstep(0.995, 0.93, r);
			// Crisp glowing geometric outer perimeter ring + delicate double hairline + 12 star-ticks
			float rim_main = exp(-pow((r - 0.875) / 0.022, 2.0));
			float rim_halo = exp(-pow((r - 0.875) / 0.068, 2.0)) * 0.55;
			float rim_inner = exp(-pow((r - 0.765) / 0.012, 2.0)) * 0.58;
			float ticks = pow(0.5 + 0.5 * cos(ang * 12.0), 8.0) * exp(-pow((r - 0.82) / 0.048, 2.0)) * 0.72;

			float sweep = 0.74 + 0.26 * sin(ang * 3.0 - u_time * 2.4);
			float breath_glow = 0.84 + 0.30 * u_pulse_norm;

			vec3 ring_col = mix(u_color_primary.rgb, u_color_accent.rgb, 0.5 + 0.5 * sin(ang * 2.0 + u_time * 1.1));
			vec3 tex_rgb = tex.rgb * ring_col * 1.25;
			float tex_a = tex.a * outer_band * 0.92;
			float geo_k = (rim_main * 1.15 + rim_halo + rim_inner + ticks) * sweep * breath_glow;

			vec3 rgb = tex_rgb * tex_a + ring_col * geo_k + vec3(0.95, 0.99, 1.0) * (rim_main * 0.55 * breath_glow);
			float a = clamp(tex_a + geo_k * 0.82, 0.0, 1.0) * u_alpha_scale;
			COLOR = vec4(rgb / max(0.001, a), a);
		}
	}
}
