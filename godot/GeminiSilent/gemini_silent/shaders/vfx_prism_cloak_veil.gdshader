shader_type canvas_item;
// Refractive Starlit Prism Cloak Veil shader (D-021 Cloak & Dagger — mounted on 20x20 MeshInstance2D!).
// Features:
//   - Gentle vertex() silk-billow sway anchored near collar (UV.x < 0.35) & billowing along flowing cape hem!
//   - Diagonal optical-camouflage polygonal glass-facet refraction bands shimmering across midnight-indigo silk!
//   - Smooth diagonal wipe-in (u_reveal: 0 -> 1) wrapping Hakimi's front!
//   - Crystalline diamond-grid shatter dissolve (u_dissolve: 0 -> 1) turning the cloak into blazing cyan-violet light-diamonds!

uniform float u_time = 0.0;
uniform float u_reveal : hint_range(0.0, 1.0) = 1.0;
uniform float u_dissolve : hint_range(0.0, 1.0) = 0.0;
uniform float u_billow_amp : hint_range(0.0, 28.0) = 13.0;
uniform float u_alpha_scale : hint_range(0.0, 1.0) = 1.0;
uniform int u_quality_tier : hint_range(0, 2) = 2;

float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 19.19);
	return fract(p.x * p.y);
}

void vertex() {
	// Anchor near collar (u≈0.28, v≈0.35), let flowing right/bottom cloak hem billow like heavy starry silk!
	float dist_collar = clamp(length(UV - vec2(0.30, 0.36)) * 1.25, 0.0, 1.0);
	float amp = u_billow_amp * dist_collar * ((u_quality_tier >= 1) ? 1.0 : 0.0);
	float sway_x = sin(UV.y * 6.5 - u_time * 4.8 + UV.x * 3.0) * amp * 0.65;
	float sway_y = cos(UV.x * 7.2 - u_time * 5.4) * amp;
	// Subtle outward crystalline expansion as dissolve accelerates
	vec2 exp_dir = normalize(UV - vec2(0.45, 0.48) + vec2(0.001));
	VERTEX += vec2(sway_x, sway_y) + exp_dir * (u_dissolve * u_dissolve * 34.0);
}

void fragment() {
	if (u_alpha_scale <= 0.002) {
		COLOR = vec4(0.0);
	} else {
		vec4 tex = texture(TEXTURE, UV);
		if (tex.a <= 0.005) {
			COLOR = vec4(0.0);
		} else {
			// 1) Smooth diagonal silk wipe-in (from collar outward across torso)
			float sweep_coord = UV.x * 0.68 + UV.y * 0.32;
			float rev_edge = mix(-0.18, 1.18, u_reveal);
			float rev_mask = smoothstep(rev_edge + 0.14, rev_edge - 0.06, sweep_coord);
			float rev_glint = exp(-pow((sweep_coord - rev_edge) / 0.06, 2.0)) * (1.0 - smoothstep(0.92, 1.0, u_reveal));

			// 2) Optical-camouflage polygonal diamond refraction bands!
			vec2 rot_uv = vec2(UV.x + UV.y, UV.x - UV.y) * 9.5;
			vec2 cell_id = floor(rot_uv);
			vec2 cell_f = fract(rot_uv) - 0.5;
			float diamond_d = abs(cell_f.x) + abs(cell_f.y);
			float cell_rand = hash21(cell_id);

			float refract_pos = fract(u_time * 0.72) * 2.2 - 0.6;
			float diag = UV.x * 0.75 - UV.y * 0.65;
			float band = exp(-pow((diag - refract_pos) / 0.16, 2.0));
			float facet_hi = smoothstep(0.46, 0.20, diamond_d) * (0.45 + 0.55 * sin(cell_rand * 20.0 + u_time * 4.5));

			// 3) Crystalline diamond-grid shatter dissolve (Beat 2!)
			float diss_threshold = cell_rand * 0.62 + (1.0 - UV.x) * 0.24 + diamond_d * 0.14;
			float diss_cutoff = u_dissolve * 1.18;
			float diss_mask = smoothstep(diss_cutoff - 0.04, diss_cutoff + 0.05, diss_threshold);
			float diss_edge = exp(-pow((diss_threshold - diss_cutoff) / 0.075, 2.0)) * step(0.005, u_dissolve);

			vec3 prism_col = mix(vec3(0.24, 0.96, 1.00), vec3(0.76, 0.42, 1.00), cell_rand);
			vec3 rgb = tex.rgb;
			rgb += prism_col * (band * 0.48 * (0.5 + 0.7 * facet_hi));
			rgb += vec3(0.75, 0.96, 1.00) * (rev_glint * 0.85);
			rgb += mix(vec3(0.32, 0.98, 1.00), vec3(0.88, 0.52, 1.00), cell_rand) * (diss_edge * 1.55);

			float final_a = tex.a * rev_mask * diss_mask * u_alpha_scale;
			COLOR = vec4(rgb, clamp(final_a, 0.0, 1.0));
		}
	}
}
