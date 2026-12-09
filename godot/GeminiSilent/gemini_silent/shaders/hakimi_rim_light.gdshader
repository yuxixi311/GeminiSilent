shader_type canvas_item;

// GeminiSilent Gate #2C v2 Production 360-Degree Normal-Assisted Anime Cel Rim-Light Shader
// Compatible with SpineSprite.normal_material on Godot 4.5.1 (Forward+ and OpenGL 3.3 Compatibility).
// - Page-1 Auto-Guard (tex_w > 3000.0 -> 4096x2048 character atlas): samples 1:1 hakimi_normal.png
// - Page-2 Auto-Guard (tex_w <= 3000.0 -> 2048x2048 hakimi_vfx.png): pure color passthrough + slot alpha,
//   100% bypassing character normal map with ZERO normal cross-contamination!
// - Supports `rim_prismatic_overdrive` iridescent animated rim wave for Blade Dance & After Image
// - Strict zero-halo transparency guard (albedo.a <= 0.004 -> vec4(0.0), strict_bg_max == 0)
// - Steam Deck 3-tier quality presets:
//     0 = Low    : zero-cost original art passthrough (+ minimal hit flash)
//     1 = Medium : crisp single-direction cel rim highlight
//     2 = High   : full 360-deg dual-color cel rim + opposite bounce + scatter + prismatic overdrive + hit flash

uniform sampler2D normal_atlas : filter_linear, repeat_disable;
uniform int quality_tier : hint_range(0, 2) = 2;
uniform vec3 light_dir = vec3(0.92, -0.15, 0.36);
uniform vec3 rim_color : source_color = vec3(0.24, 0.92, 1.00);
uniform vec3 bounce_color : source_color = vec3(0.66, 0.38, 1.00);
uniform float rim_intensity : hint_range(0.0, 2.5) = 0.24;
uniform float rim_sharpness : hint_range(0.5, 4.0) = 1.45;
uniform float cel_step_low : hint_range(0.0, 0.8) = 0.24;
uniform float cel_step_high : hint_range(0.1, 1.0) = 0.54;
uniform float bounce_intensity : hint_range(0.0, 1.0) = 0.30;
uniform float impact_flash : hint_range(0.0, 1.0) = 0.0;
uniform vec3 flash_color : source_color = vec3(1.00, 0.94, 1.00);
uniform float prismatic_overdrive : hint_range(0.0, 1.0) = 0.0;
uniform float prismatic_phase : hint_range(0.0, 6.283185) = 0.0;

varying vec4 v_slot_color;
varying float v_local_y;

void vertex() {
	v_slot_color = COLOR;
	v_local_y = VERTEX.y;
}

vec3 prismatic_spectrum(float t) {
	// Smooth cycle: Neon Cyan (#38FFFF) -> Hot Lilac-Magenta (#FF7CF8) -> Star Gold (#FFE075) -> Cyan
	vec3 c0 = vec3(0.220, 1.000, 1.000);
	vec3 c1 = vec3(1.000, 0.486, 0.973);
	vec3 c2 = vec3(1.000, 0.878, 0.459);
	float f = fract(t) * 3.0;
	if (f < 1.0) {
		return mix(c0, c1, f);
	} else if (f < 2.0) {
		return mix(c1, c2, f - 1.0);
	} else {
		return mix(c2, c0, f - 2.0);
	}
}

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	vec4 albedo = tex * v_slot_color;

	if (albedo.a <= 0.004) {
		COLOR = vec4(0.0);
	} else if ((1.0 / max(TEXTURE_PIXEL_SIZE.x, 0.000001)) < 3000.0) {
		// Page-2 VFX/Props Atlas (2048x2048): pure color passthrough, ZERO Page-1 normal bleed!
		COLOR = albedo;
	} else if (quality_tier <= 0) {
		vec3 low_rgb = mix(albedo.rgb, flash_color, clamp(impact_flash * 0.65, 0.0, 0.65));
		COLOR = vec4(low_rgb, albedo.a);
	} else {
		// Decode 1:1 tangent-space normal from [0,1] -> [-1,1] (X right, Y down, Z out)
		vec3 n_raw = texture(normal_atlas, UV).rgb * 2.0 - 1.0;
		vec3 n = normalize(vec3(n_raw.x, n_raw.y, max(n_raw.z, 0.06)));

		vec3 L = normalize(light_dir);
		vec2 L_xy = normalize(L.xy + vec2(0.00001, 0.0));

		float xy_len = length(n.xy);
		float edge_tilt = smoothstep(0.14, 0.62, xy_len);
		vec2 n_xy_dir = n.xy / max(xy_len, 0.001);

		float dir_align = max(dot(n_xy_dir, L_xy), 0.0);
		float dir_rim = edge_tilt * pow(dir_align, rim_sharpness);

		float cel_band = smoothstep(cel_step_low, cel_step_high, dir_rim);
		float soft_glow = dir_rim * 0.55;
		float rim_mask = clamp(cel_band * 0.92 + soft_glow, 0.0, 1.0);

		// Optional prismatic iridescence wave when rim_prismatic_overdrive is active (Tier 2)
		vec3 active_rim_col = rim_color;
		vec3 active_bounce_col = bounce_color;
		if (quality_tier >= 2 && prismatic_overdrive > 0.005) {
			float wave_t = (-v_local_y / 820.0) * 0.65 + (prismatic_phase / 6.283185) + atan(n.y, n.x) * 0.08;
			vec3 spec_a = prismatic_spectrum(wave_t);
			vec3 spec_b = prismatic_spectrum(wave_t + 0.42);
			active_rim_col = mix(rim_color, spec_a, prismatic_overdrive);
			active_bounce_col = mix(bounce_color, spec_b, prismatic_overdrive);
		}

		// Preserve dark #422B5A anime lineart crisply
		float lum = dot(albedo.rgb, vec3(0.299, 0.587, 0.114));
		float ink_protect = smoothstep(0.10, 0.30, lum);
		float final_rim = rim_mask * mix(0.42, 1.0, ink_protect) * rim_intensity;
		vec3 rim_add = active_rim_col * (final_rim * mix(0.95, 0.52, lum));

		vec3 out_rgb;
		if (quality_tier == 1) {
			out_rgb = albedo.rgb + rim_add * 0.85;
		} else {
			// High tier: opposite-side atmospheric bounce + subtle scatter + shadow-side depth contrast
			float opp_align = max(dot(n_xy_dir, -L_xy), 0.0);
			float bounce_mask = edge_tilt * pow(opp_align, 1.6) * bounce_intensity * smoothstep(0.01, 0.18, rim_intensity);
			float half_lit = smoothstep(0.10, 0.85, max(dot(n, L), 0.0)) * smoothstep(0.06, 0.35, xy_len);
			float scatter = half_lit * 0.22 * rim_intensity * ink_protect;
			float shadow_dip = 1.0 - (0.11 * smoothstep(0.02, 0.55, rim_intensity) * (1.0 - max(dot(n, L), 0.0)));

			vec3 lit = albedo.rgb * shadow_dip;
			vec3 scatter_add = active_rim_col * (scatter * mix(0.85, 0.35, lum));
			vec3 bounce_add = active_bounce_col * (bounce_mask * mix(0.85, 0.35, lum));
			out_rgb = lit + rim_add + scatter_add + bounce_add;
		}

		// Clean impact flash strictly clipped to opaque character pixels
		out_rgb = mix(out_rgb, flash_color, clamp(impact_flash * 0.72, 0.0, 0.72));
		COLOR = vec4(clamp(out_rgb, 0.0, 1.0), albedo.a);
	}
}
