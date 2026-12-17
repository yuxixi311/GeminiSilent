shader_type canvas_item;
// Pure u_time 2.5D tilted perspective orbital/helical ribbon & volumetric 3D-tube shader (D-034 v3).
// Works with dual-split static ArrayMesh pairs (BACK in Zone C behind Hakimi, FRONT in Zone B in front of Hakimi).
// Vertex COLOR encoding:
//   COLOR.r = normalized depth in [0.0 = far back (-1), 1.0 = near front (+1)]
//   COLOR.g = static longitudinal fade [0.0..1.0] (1.0 for closed orbits; 0->1->0 for helical spirals)
// Vertex UV encoding:
//   UV.x = continuous angle fraction (theta / TAU, >= 0.0)
//   UV.y = cross-section [0.0 = outer/top, 1.0 = inner/bottom]
// Straight-alpha BLEND_MODE_MIX output (linear-space tint multipliers, ZERO :source_color darkening crush!).
// Modes:
//   u_tube_mode == 0 : Textured braided/silk ribbon with optional 3-stop iridescent gradient & gust-pulse rhythm.
//   u_tube_mode == 1 : True 3D cylindrical volumetric shaded vine/energy tube (normal-extruded -> ZERO edge-pinch!).

uniform float u_time = 0.0;
uniform float u_alpha_scale : hint_range(0.0, 1.0) = 0.0;
uniform float u_speed : hint_range(-4.0, 4.0) = 0.35;
uniform float u_repeats : hint_range(0.25, 4.0) = 1.0;
uniform float u_phase : hint_range(0.0, 1.0) = 0.0;
uniform float u_window_len : hint_range(0.15, 1.0) = 0.85;
uniform float u_head_fade : hint_range(0.0, 0.35) = 0.14;
uniform float u_tail_fade : hint_range(0.0, 0.35) = 0.18;

uniform float u_wave_amp : hint_range(0.0, 0.18) = 0.03;
uniform float u_wave_freq : hint_range(1.0, 24.0) = 7.0;
uniform float u_wave_speed : hint_range(0.0, 8.0) = 2.6;

uniform vec4 u_near_tint = vec4(1.12, 1.08, 1.02, 1.0);
uniform vec4 u_far_tint = vec4(0.62, 0.66, 0.96, 1.0);
uniform float u_near_alpha : hint_range(0.0, 1.0) = 0.94;
uniform float u_far_alpha : hint_range(0.0, 1.0) = 0.62;
uniform float u_glow_boost : hint_range(0.5, 2.5) = 1.0;
uniform float u_shimmer_intensity : hint_range(0.0, 0.6) = 0.16;

// D-034 v3: Volumetric 3D tube & 3-stop iridescent gradient / gust rhythm
uniform int u_tube_mode : hint_range(0, 1) = 0;
uniform float u_irid_mix : hint_range(0.0, 1.0) = 0.0;
uniform float u_gust_amp : hint_range(0.0, 0.8) = 0.0;
uniform vec4 u_grad_a = vec4(0.28, 0.96, 1.08, 1.0);
uniform vec4 u_grad_b = vec4(0.28, 1.04, 0.72, 1.0);
uniform vec4 u_grad_c = vec4(0.78, 0.62, 1.12, 1.0);
uniform int u_quality_tier : hint_range(0, 2) = 2;

varying vec4 v_data;

void vertex() {
	v_data = COLOR;
}

vec3 sample_tri_grad(float t) {
	float s = clamp(t, 0.0, 1.0);
	if (s < 0.5) {
		return mix(u_grad_a.rgb, u_grad_b.rgb, s * 2.0);
	}
	return mix(u_grad_b.rgb, u_grad_c.rgb, (s - 0.5) * 2.0);
}

void fragment() {
	if (u_alpha_scale <= 0.002) {
		COLOR = vec4(0.0);
	} else {
		float end_a = clamp(v_data.g, 0.0, 1.0);
		float depth_t = clamp(v_data.r, 0.0, 1.0);
		vec3 dtint = mix(u_far_tint.rgb, u_near_tint.rgb, depth_t);
		float da = mix(u_far_alpha, u_near_alpha, depth_t);

		if (u_tube_mode == 1) {
			// True 3D cylindrical shaded twisted antique-gold & emerald-mint thorny vine (organic, NOT a smooth brass hoop!)
			float u_flow = UV.x * u_repeats - u_time * u_speed + u_phase;
			float ny_raw = clamp(UV.y * 2.0 - 1.0, -1.0, 1.0);
			// Subtle organic braided-vine thickness modulation so edges feel like living twisted filigree
			float swell = 0.80 + 0.20 * sin(u_flow * 24.0) * cos(u_flow * 11.0 + 0.7);
			float ny = ny_raw / max(0.55, swell);
			float ay = abs(ny);
			float edge_a = smoothstep(1.0, 0.62, ay);
			if (edge_a * end_a <= 0.004) {
				COLOR = vec4(0.0);
			} else {
				float nz = sqrt(max(0.0, 1.0 - ny * ny));
				float ndotl = clamp(nz * 0.84 - ny * 0.22, 0.0, 1.0);
				float spec = pow(clamp(nz * 0.92 - ny * 0.26, 0.0, 1.0), 8.0);
				// Deep diagonal twisted vine rope ridges (strong dark groove contrast!)
				float rope = sin(u_flow * 36.0 + ny * 4.2);
				float rope_hi = smoothstep(-0.2, 0.85, rope);
				float groove = smoothstep(0.15, -0.75, rope);
				// Vivid interwoven emerald-mint glowing tendril spiraling around the antique bronze-gold vine
				float tendril = smoothstep(0.62, 0.94, sin(u_flow * 22.0 - ny * 4.8 + 1.2)) * smoothstep(0.10, 0.68, nz);
				vec3 col = mix(u_grad_b.rgb * 0.52, u_grad_a.rgb * 0.88, (0.18 + 0.82 * ndotl) * (0.42 + 0.58 * rope_hi));
				col = mix(col, u_grad_b.rgb * 0.24, groove * 0.58);
				col = mix(col, u_grad_c.rgb * 1.18, tendril * 0.84);
				// Crisp dark-bronze outer rim contour for solid comic/anime thickness over bright skirt & dark sky
				float dark_rim = smoothstep(0.50, 0.84, ay);
				col = mix(col, u_grad_b.rgb * 0.20, dark_rim * 0.88);
				// Traveling luminous catalytic-gold specular pulses along the braided vine (never vanishes!)
				float pulse_w = 0.76 + 0.24 * sin(u_flow * 6.28318 * 2.0);
				float shim = exp(-pow((fract(u_flow) - 0.5) / 0.14, 2.0)) * u_shimmer_intensity * (0.45 + 0.55 * depth_t);
				col = col * dtint * u_glow_boost * pulse_w + vec3(1.00, 0.94, 0.76) * (spec * 0.30 * (0.5 + 0.5 * depth_t) + shim * nz);
				float out_a = clamp(edge_a * da * end_a * u_alpha_scale, 0.0, 1.0);
				COLOR = vec4(col, out_a);
			}
		} else {
			float u_cyc = fract(UV.x * u_repeats - u_time * u_speed + u_phase);
			if (u_cyc > u_window_len) {
				COLOR = vec4(0.0);
			} else {
				float win_u = u_cyc / u_window_len;
				float wf_t = (u_tail_fade > 0.001) ? smoothstep(0.0, u_tail_fade, win_u) : 1.0;
				float wf_h = (u_head_fade > 0.001) ? smoothstep(1.0, 1.0 - u_head_fade, win_u) : 1.0;
				float win_fade = wf_t * wf_h;
				if (win_fade * end_a <= 0.002) {
					COLOR = vec4(0.0);
				} else {
					float w_amp = (u_quality_tier >= 1) ? u_wave_amp : (u_wave_amp * 0.3);
					float dy = sin(win_u * u_wave_freq - u_time * u_wave_speed) * w_amp * sin(UV.y * 3.14159);
					float sy = UV.y + dy;
					if (sy <= 0.003 || sy >= 0.997) {
						COLOR = vec4(0.0);
					} else {
						vec4 tex = texture(TEXTURE, vec2(clamp(win_u, 0.002, 0.998), sy));
						if (tex.a <= 0.004) {
							COLOR = vec4(0.0);
						} else {
							vec3 base_rgb = tex.rgb;
							if (u_irid_mix > 0.01) {
								float lum = dot(tex.rgb, vec3(0.299, 0.587, 0.114));
								float g_pos = fract(win_u * 1.15 - u_time * 0.42 + u_phase + UV.y * 0.32);
								float tri_t = 1.0 - abs(g_pos * 2.0 - 1.0);
								vec3 irid = sample_tri_grad(tri_t);
								// Bright silky pearlescent-gold core highlight on the densest filament ridge
								float ridge = smoothstep(0.58, 0.94, lum * tex.a);
								vec3 styled = mix(irid * (0.82 + 0.56 * lum), vec3(1.00, 0.96, 0.82), ridge * 0.52);
								// Keep feathered edges luminous cool sapphire-lavender (no muddy dark grey fringe!)
								float edge_c = smoothstep(0.48, 0.10, tex.a);
								styled = mix(styled, mix(u_grad_a.rgb, u_grad_c.rgb, 0.65) * 0.92, edge_c * 0.42);
								base_rgb = mix(tex.rgb, styled, u_irid_mix);
							}
							float gust_k = 1.0;
							if (u_gust_amp > 0.005) {
								float gw = pow(0.5 + 0.5 * sin(win_u * 6.28318 * 1.5 - u_time * 4.6 + u_phase * 6.28318), 1.6);
								gust_k = (1.0 - u_gust_amp) + u_gust_amp * (0.45 + 0.95 * gw);
							}
							float shim_pos = fract(u_time * 0.86 + u_phase);
							float shim = exp(-pow((win_u - shim_pos) / 0.13, 2.0)) * u_shimmer_intensity * (0.45 + 0.55 * depth_t);
							vec3 rgb = base_rgb * dtint * u_glow_boost * gust_k + vec3(1.00, 0.98, 0.90) * shim;
							float out_a = clamp(tex.a * da * win_fade * end_a * u_alpha_scale * (0.72 + 0.28 * gust_k), 0.0, 1.0);
							COLOR = vec4(rgb, out_a);
						}
					}
				}
			}
		}
	}
}
