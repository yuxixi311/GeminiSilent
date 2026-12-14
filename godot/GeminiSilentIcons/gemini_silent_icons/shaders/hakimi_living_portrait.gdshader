shader_type canvas_item;

// Wave 2 (Module C-2 v2.0) — Living 60fps Animated Hero Splash Shader (ZERO built-in GLSL TIME!)
// Driven strictly by uniform `u_time` from HakimiKillShowOverlay (`0.0%` drift across 30/60/144fps!).
//   - Gentle breathing sway anchored smoothly at bottom edge (face stays razor-sharp!)
//   - Subtle harmonic wind flutter strictly on outer flowing hair/ribbon edges (`abs(uv.x - 0.5) > 0.14`)
//   - Soft diagonal iridescent starlight rim shimmer sweep

uniform float u_time = 0.0;
uniform vec4 u_accent_color : source_color = vec4(0.208, 0.969, 1.0, 1.0);
uniform float u_shimmer_strength : hint_range(0.0, 0.6) = 0.22;

varying vec4 v_modulate;

void vertex() {
	v_modulate = COLOR;
}

void fragment() {
	vec2 uv = UV;

	// 1) Subtle harmonic outer hair/ribbon wind flutter (strictly 0 distortion on center face/eyes!)
	float outer_mask = smoothstep(0.15, 0.36, abs(uv.x - 0.5)) * smoothstep(0.05, 0.28, uv.y) * smoothstep(0.98, 0.78, uv.y);
	float wind_x = sin(uv.y * 10.5 - u_time * 3.4 + uv.x * 3.0) * 0.0032 * outer_mask;
	float wind_y = cos(uv.x * 8.0 + u_time * 2.6) * 0.0018 * outer_mask;

	// 2) Subtle upper-torso breathing lift anchored at bottom (uv.y = 1.0 -> 0 shift so 0px bottom gap stays locked!)
	float breath = sin(u_time * 2.4) * 0.0035 * (1.0 - uv.y);

	vec2 suv = clamp(uv + vec2(wind_x, wind_y + breath), vec2(0.001), vec2(0.999));
	vec4 tex = texture(TEXTURE, suv);
	if (tex.a < 0.005) {
		COLOR = vec4(0.0);
	} else {
		// 3) Soft iridescent diagonal starlight sheen sweeping cleanly across highlights
		float diag = fract((uv.x * 0.85 + uv.y * 0.55) - u_time * 0.32);
		float band = exp(-pow((diag - 0.5) * 11.0, 2.0));
		float lum = dot(tex.rgb, vec3(0.299, 0.587, 0.114));
		float spec_mask = smoothstep(0.45, 0.92, lum) * band;
		vec3 col = tex.rgb + mix(u_accent_color.rgb, vec3(1.0, 0.97, 0.88), 0.45) * spec_mask * u_shimmer_strength;
		COLOR = vec4(clamp(col, 0.0, 1.0), tex.a) * v_modulate;
	}
}
