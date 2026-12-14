shader_type canvas_item;
// Smooth concentric polar aurora energy rings (elevated STS2 vfx_scream_ring_polar).
// Pure u_time driven, rendered on a quad with soft radial falloff (zero hard corners!).

uniform float u_time = 0.0;
uniform float u_progress : hint_range(0.0, 1.0) = 0.35;
uniform float u_ring_width : hint_range(0.02, 0.25) = 0.085;
uniform vec4 u_color_a : source_color = vec4(0.22, 0.97, 1.00, 1.0);
uniform vec4 u_color_b : source_color = vec4(0.68, 0.36, 1.00, 1.0);
uniform vec4 u_color_c : source_color = vec4(1.00, 0.36, 0.90, 1.0);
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
			float ang = atan(p.y, p.x);
			float wobble = sin(ang * 6.0 - u_time * 3.8) * 0.016 + cos(ang * 11.0 + u_time * 5.2) * 0.008;
			float target_r = mix(0.14, 0.90, u_progress) + wobble;
			float d = abs(r - target_r);
			float core = exp(-pow(d / max(0.008, u_ring_width * 0.36), 2.0));
			float halo = exp(-pow(d / max(0.015, u_ring_width * 1.15), 2.0)) * 0.58;
			// Secondary delicate inner harmonic ring
			float d2 = abs(r - target_r * 0.78);
			float inner = exp(-pow(d2 / max(0.010, u_ring_width * 0.45), 2.0)) * 0.42;

			float ray = 0.72 + 0.28 * sin(ang * 8.0 + u_time * 4.0);
			float edge_fade = smoothstep(0.995, 0.84, r);
			float a = clamp((core + halo + inner) * ray * edge_fade, 0.0, 1.0) * u_alpha_scale;

			float cyc = fract(ang / 6.283185 + u_time * 0.28);
			vec3 col = (cyc < 0.333) ? mix(u_color_a.rgb, u_color_b.rgb, cyc * 3.0)
				: ((cyc < 0.666) ? mix(u_color_b.rgb, u_color_c.rgb, (cyc - 0.333) * 3.0)
				: mix(u_color_c.rgb, u_color_a.rgb, (cyc - 0.666) * 3.0));
			col += vec3(0.95, 0.99, 1.0) * (core * 0.42);
			COLOR = vec4(col, a);
		}
	}
}
