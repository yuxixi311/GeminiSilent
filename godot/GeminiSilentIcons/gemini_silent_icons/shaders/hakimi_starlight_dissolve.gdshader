shader_type canvas_item;
// Module C-2 (v0.9.3) — Hakimi Iridescent Starlight Dissolve Shader (炫彩星辉消散)
// Compatible with SpineSprite.normal_material on Godot 4.5.1 (works across both Page-1 & Page-2 atlases!).
// Pure u_time & u_dissolve driven + varying v_slot_color (ZERO built-in GLSL TIME, ZERO COLOR*COLOR darkening!).
// Sweeps multi-wave iridescent starlight (cyan -> sapphire -> orchid -> star gold -> white core)
// upward and diagonally across Hakimi's combat silhouette as she dissolves gracefully into stardust!

uniform float u_time = 0.0;
uniform float u_dissolve : hint_range(0.0, 1.0) = 0.0;

varying vec4 v_slot_color;
varying vec2 v_local_pos;

void vertex() {
	v_slot_color = COLOR;
	v_local_pos = VERTEX.xy;
}

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float value_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

vec3 starlight_spectrum(float t) {
	// Neon Star-Cyan -> Sapphire -> Orchid-Magenta -> Champagne Gold
	vec3 c0 = vec3(0.22, 0.98, 1.00);
	vec3 c1 = vec3(0.46, 0.56, 1.00);
	vec3 c2 = vec3(0.96, 0.48, 0.98);
	vec3 c3 = vec3(1.00, 0.88, 0.46);
	float f = fract(t) * 4.0;
	if (f < 1.0) return mix(c0, c1, f);
	if (f < 2.0) return mix(c1, c2, f - 1.0);
	if (f < 3.0) return mix(c2, c3, f - 2.0);
	return mix(c3, c0, f - 3.0);
}

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	vec4 albedo = tex * v_slot_color;
	if (albedo.a <= 0.004 || u_dissolve >= 0.998) {
		COLOR = vec4(0.0);
	} else {
		// Normalize Spine local coordinates (feet ~ y=0, head ~ y=-840, width ~ [-340..+340])
		vec2 np = vec2(v_local_pos.x / 360.0, (-v_local_pos.y) / 860.0);
		float n1 = value_noise(np * vec2(7.0, 11.0) + vec2(-u_time * 1.2, -u_time * 2.1));
		float n2 = value_noise(np * vec2(19.0, 26.0) + vec2(u_time * 1.9, -u_time * 3.4));
		float sparkle = value_noise(np * vec2(36.0, 44.0) + vec2(0.0, -u_time * 4.2));

		// Swirling diagonal iridescent starlight sweep field (0.0 at bottom-right -> 1.0 at upper-left)
		float swirl = sin(np.y * 5.2 - u_time * 3.5 + np.x * 2.4) * 0.08;
		float field = clamp(np.y * 0.52 + (0.5 - np.x * 0.16) * 0.18 + n1 * 0.24 + n2 * 0.14 + swirl, 0.0, 1.0);

		float thresh = u_dissolve * 1.28 - 0.14;
		float edge_width = 0.16;

		if (field < thresh - 0.02) {
			COLOR = vec4(0.0);
		} else {
			float dist = field - thresh;
			float alpha_fade = smoothstep(-0.02, 0.045, dist);
			float glow_band = 1.0 - smoothstep(0.0, edge_width, dist);
			float core_hot = 1.0 - smoothstep(0.0, 0.055, dist);

			// Iridescent starlight glow sweeping across the dissolving body + sparkling starlight veil
			vec3 spec = starlight_spectrum(np.y * 0.9 + np.x * 0.5 - u_time * 0.65 + n1 * 0.35);
			float body_shimmer = u_dissolve * (0.28 + 0.25 * sparkle);
			vec3 lit = mix(albedo.rgb, spec * 1.28, clamp(body_shimmer + glow_band * 0.78, 0.0, 0.92));
			lit += vec3(1.0, 0.98, 1.0) * (core_hot * 0.85);

			// Final graceful overall fade near end of dissolve
			float tail_a = 1.0 - smoothstep(0.84, 0.995, u_dissolve);
			COLOR = vec4(clamp(lit, 0.0, 1.0), albedo.a * alpha_fade * tail_a);
		}
	}
}
