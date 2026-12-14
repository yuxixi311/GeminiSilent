shader_type canvas_item;
// Grand Finale (D-021 "月下星幕·极光谢幕终章") Full-Screen Backdrop Shader (CanvasLayer 60).
// Renders:
//   - Deep velvety midnight-indigo starry cosmos immersion (keeps Hakimi bright inside spotlight!)
//   - Sweeping luminous multi-ribbon aurora borealis waves (ice-cyan, cornflower, royal lavender, rose-magenta, star-gold!)
//   - Monumental Silver-Violet Celestial Moonlight Spotlight Beam pouring from zenith onto Hakimi!
//   - Smooth Act 3 starlight-snow dissolve back into Spire arena!

uniform float u_time = 0.0;
uniform float u_immersion : hint_range(0.0, 1.0) = 0.0;
uniform float u_beam_alpha : hint_range(0.0, 1.0) = 0.0;
uniform float u_impact_contrast : hint_range(0.0, 1.0) = 0.0;
uniform vec2 u_hakimi_uv = vec2(0.22, 0.55);
uniform int u_quality_tier : hint_range(0, 2) = 2;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash21(i), hash21(i + vec2(1.0, 0.0)), f.x),
	           mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	if (u_immersion <= 0.002 && u_beam_alpha <= 0.002) {
		COLOR = vec4(0.0);
	} else {
		vec2 uv = UV;

		// 1) Deep midnight-indigo cosmos vignette (0.0 crystal-clear spotlight window around Hakimi!)
		vec2 d_hak = (uv - u_hakimi_uv) * vec2(1.77, 1.0);
		float r_hak = length(d_hak);
		float spot_clear = smoothstep(0.18, 0.50, r_hak);
		vec3 cosmos_col = mix(vec3(0.020, 0.016, 0.082), vec3(0.050, 0.024, 0.135), 1.0 - uv.y);
		// Deep obsidian-amethyst boost during 0.16s anime impact frame!
		cosmos_col = mix(cosmos_col, vec3(0.008, 0.004, 0.032), u_impact_contrast);
		float bg_alpha = u_immersion * mix(0.00, 0.90, spot_clear);
		bg_alpha = mix(bg_alpha, clamp(bg_alpha + 0.12 * spot_clear, 0.0, 0.96), u_impact_contrast);

		// 2) C-infinity smooth multi-ribbon iridescent Aurora Borealis waves (ZERO noise-cell vertical seams!)
		float aur_y1 = 0.23 + 0.075 * sin(uv.x * 5.2 - u_time * 1.4) + 0.035 * cos(uv.x * 10.4 + u_time * 2.0);
		float aur_y2 = 0.37 + 0.085 * cos(uv.x * 4.4 + u_time * 1.1) + 0.038 * sin(uv.x * 9.2 - u_time * 1.7);
		float aur_y3 = 0.15 + 0.055 * sin(uv.x * 6.6 + u_time * 1.6);

		float curtain_fold = 0.66 + 0.20 * sin(uv.x * 14.0 - u_time * 1.8) + 0.14 * cos(uv.x * 23.0 + u_time * 2.4 + uv.y * 3.0);
		float rib1 = exp(-pow((uv.y - aur_y1) / 0.105, 2.0)) * curtain_fold;
		float rib2 = exp(-pow((uv.y - aur_y2) / 0.125, 2.0)) * (0.68 + 0.32 * sin(uv.x * 19.0 + u_time * 2.6));
		float rib3 = exp(-pow((uv.y - aur_y3) / 0.075, 2.0)) * curtain_fold;

		vec3 c_cyan = vec3(0.23, 0.96, 1.00);
		vec3 c_corn = vec3(0.47, 0.58, 1.00);
		vec3 c_lav  = vec3(0.66, 0.42, 1.00);
		vec3 c_rose = vec3(1.00, 0.36, 0.91);
		vec3 c_gold = vec3(1.00, 0.90, 0.54);

		vec3 aur_rgb = c_cyan * rib1 * 0.76 + mix(c_lav, c_rose, uv.x) * rib2 * 0.68 + mix(c_corn, c_gold, 0.35 + 0.35 * sin(uv.x * 6.0 - u_time)) * rib3 * 0.58;
		float aur_a = clamp((rib1 * 0.54 + rib2 * 0.48 + rib3 * 0.40) * u_immersion * (1.0 - u_impact_contrast * 0.55), 0.0, 0.82);

		// 3) Monumental Silver-Violet Celestial Moonlight Beam from zenith (feathered gently over Hakimi's face for 100% crispness!)
		float beam_cx = mix(u_hakimi_uv.x - 0.03, u_hakimi_uv.x + 0.01, uv.y);
		float beam_hw = mix(0.062, 0.160, uv.y);
		float dx_b = abs(uv.x - beam_cx);
		float beam_core = exp(-pow(dx_b / (beam_hw * 0.42), 2.0));
		float beam_halo = exp(-pow(dx_b / beam_hw, 2.0)) * 0.55;
		float shafts = 0.80 + 0.20 * sin(dx_b * 115.0 - u_time * 2.4);
		float beam_y_fade = smoothstep(0.95, 0.72, uv.y);
		float face_protect = mix(0.26, 1.0, smoothstep(0.09, 0.28, r_hak));
		float beam_k = (beam_core * 0.54 + beam_halo * 0.44) * shafts * beam_y_fade * face_protect * u_beam_alpha;
		vec3 beam_rgb = mix(vec3(0.72, 0.62, 1.00), vec3(0.96, 0.96, 1.00), beam_core);

		// 4) Twinkling multi-depth cosmic starfield
		float star_k = 0.0;
		if (u_quality_tier >= 2) {
			vec2 g = floor(uv * vec2(44.0, 26.0));
			vec2 lf = fract(uv * vec2(44.0, 26.0)) - 0.5;
			float sh = hash21(g);
			if (sh > 0.91) {
				float tw = 0.35 + 0.65 * sin(u_time * (2.6 + sh * 4.5) + sh * 50.0);
				float sd = length(lf);
				star_k = exp(-sd * sd * 56.0) * tw * u_immersion * smoothstep(0.88, 0.12, uv.y);
			}
		}

		vec3 final_rgb = cosmos_col * bg_alpha + aur_rgb * aur_a + beam_rgb * beam_k + vec3(0.95, 0.97, 1.0) * star_k;
		float final_a = clamp(bg_alpha + aur_a * 0.65 + beam_k * 0.72 + star_k * 0.85, 0.0, 0.95);
		COLOR = vec4(final_rgb / max(0.001, final_a), final_a);
	}
}
