shader_type canvas_item;
// Pure 2D flat iridescent stained-glass dragon-serpent shader (D-021 Serpent Form).
// Subtle vanilla-inspired 2D UV ripple + traveling diagonal dichroic rainbow-glass specular sweep.
// Also supports chromatic phantom echo mode (u_echo_mode > 0.5) for 3 live offset spectral silhouettes!

uniform float u_time = 0.0;
uniform float u_ripple_strength : hint_range(0.0, 0.03) = 0.009;
uniform float u_ripple_speed : hint_range(0.0, 6.0) = 1.65;
uniform float u_shine_speed : hint_range(-4.0, 4.0) = 0.65;
uniform float u_shine_intensity : hint_range(0.0, 1.5) = 0.52;
uniform float u_echo_mode : hint_range(0.0, 1.0) = 0.0;
uniform vec4 u_tint_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform float u_alpha_scale : hint_range(0.0, 1.0) = 1.0;
uniform int u_quality_tier : hint_range(0, 2) = 2;

vec3 iridescent_spectrum(float p) {
	vec3 c0 = vec3(0.22, 0.97, 1.00);  // Electric Ice-Cyan
	vec3 c1 = vec3(0.62, 0.34, 1.00);  // Star Violet
	vec3 c2 = vec3(1.00, 0.34, 0.90);  // Orchid Magenta
	vec3 c3 = vec3(1.00, 0.90, 0.52);  // Star Gold
	float f = fract(p) * 4.0;
	if (f < 1.0) return mix(c0, c1, f);
	if (f < 2.0) return mix(c1, c2, f - 1.0);
	if (f < 3.0) return mix(c2, c3, f - 2.0);
	return mix(c3, c0, f - 3.0);
}

void fragment() {
	if (u_alpha_scale <= 0.002) {
		COLOR = vec4(0.0);
	} else {
		vec2 uv = UV;
		// Subtle 2D flat vertical-flowing stained-glass shimmer (zero 3D carp-flag bulge!)
		float rip_scale = (u_quality_tier >= 1) ? 1.0 : 0.0;
		float wave_x = sin(uv.y * 11.0 + u_time * u_ripple_speed) * u_ripple_strength * rip_scale;
		float wave_y = cos(uv.x * 8.5 - u_time * (u_ripple_speed * 0.8)) * (u_ripple_strength * 0.55) * rip_scale;
		vec2 sample_uv = uv + vec2(wave_x, wave_y);

		if (sample_uv.x < 0.0 || sample_uv.x > 1.0 || sample_uv.y < 0.0 || sample_uv.y > 1.0) {
			COLOR = vec4(0.0);
		} else {
			vec4 tex = texture(TEXTURE, sample_uv);
			if (tex.a <= 0.004) {
				COLOR = vec4(0.0);
			} else {
				float diag = sample_uv.x * 0.72 - sample_uv.y * 0.68;
				float band_pos = fract(u_time * u_shine_speed) * 2.2 - 0.6;
				float sweep = exp(-pow((diag - band_pos) / 0.14, 2.0));
				vec3 prism = iridescent_spectrum(diag * 1.15 + u_time * 0.38);

				if (u_echo_mode > 0.5) {
					// Chromatic Phantom Silhouette Echo: luminous glass-edge contour + glowing translucent aura!
					float luma = dot(tex.rgb, vec3(0.299, 0.587, 0.114));
					float edge_glow = pow(1.0 - clamp(tex.a, 0.0, 1.0), 0.7) * 0.55 + (0.45 + 0.55 * luma);
					float pulse = 0.80 + 0.20 * sin(u_time * 3.2 + sample_uv.y * 6.0);
					vec3 rgb = u_tint_color.rgb * (0.75 + 0.65 * edge_glow) + prism * (sweep * 0.35);
					COLOR = vec4(rgb * pulse, tex.a * u_tint_color.a * u_alpha_scale);
				} else {
					float shine_k = (u_quality_tier >= 2) ? u_shine_intensity : (u_shine_intensity * 0.45);
					float facet_spark = 0.5 + 0.5 * sin(sample_uv.x * 36.0 + sample_uv.y * 28.0 - u_time * 2.8);
					vec3 rgb = tex.rgb * u_tint_color.rgb + prism * (sweep * shine_k * (0.65 + 0.35 * facet_spark));
					rgb += vec3(0.95, 0.98, 1.0) * (sweep * sweep * shine_k * 0.32);
					COLOR = vec4(rgb, tex.a * u_tint_color.a * u_alpha_scale);
				}
			}
		}
	}
}
