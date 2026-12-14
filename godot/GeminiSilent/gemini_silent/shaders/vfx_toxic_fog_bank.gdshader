shader_type canvas_item;
// Dreamy, Translucent, Hazy Ethereal Toxic Mist Shader (D-021 v2.1 Noxious Fumes).
// Wide elliptical Gaussian falloff + gaseous FBM wispy transparency so ALL 3 enemies stay eerily,
// hazily visible RIGHT THROUGH the swirling emerald-violet toxic mist (ZERO solid pasted-sticker edges!).
// 100% pure u_time driven!

uniform float u_time = 0.0;
uniform float u_scroll_x : hint_range(-2.0, 2.0) = 0.28;
uniform float u_scroll_y : hint_range(-2.0, 2.0) = -0.05;
uniform float u_warp_amp : hint_range(0.0, 0.08) = 0.032;
uniform float u_density_boost : hint_range(0.4, 1.6) = 0.96;
uniform float u_alpha_scale : hint_range(0.0, 1.0) = 0.46;
uniform vec4 u_tint_emerald : source_color = vec4(0.16, 0.96, 0.68, 1.0);
uniform vec4 u_tint_violet : source_color = vec4(0.68, 0.36, 1.00, 1.0);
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
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

float fbm3(vec2 p) {
	float v = 0.0;
	v += 0.54 * vnoise(p);
	v += 0.30 * vnoise(p * 2.07 + vec2(3.1, 1.7));
	v += 0.16 * vnoise(p * 4.13 - vec2(1.9, 4.3));
	return v;
}

void fragment() {
	if (u_alpha_scale <= 0.002) {
		COLOR = vec4(0.0);
	} else {
		vec2 uv = UV;
		float w_scale = (u_quality_tier >= 1) ? 1.0 : 0.35;
		float n1 = fbm3(uv * vec2(3.4, 2.3) + vec2(-u_time * u_scroll_x * 2.2, u_time * u_scroll_y * 2.0));
		float n2 = fbm3(uv * vec2(5.2, 3.6) + vec2(-u_time * u_scroll_x * 3.1 + 4.1, -u_time * 0.42));
		vec2 warp = vec2(n1 - 0.5, n2 - 0.5) * (u_warp_amp * 2.2 * w_scale);

		vec2 uv_a = clamp(uv + warp, vec2(0.002), vec2(0.998));
		vec2 uv_b = clamp(uv - warp * 0.85 + vec2(sin(u_time * 1.3 + uv.y * 4.5) * 0.016, 0.0), vec2(0.002), vec2(0.998));

		vec4 tex_a = texture(TEXTURE, uv_a);
		vec4 tex_b = texture(TEXTURE, uv_b);

		// Wide soft elliptical Gaussian edge dissolution (zero sharp sticker edges!)
		vec2 pc = (uv - 0.5) * vec2(2.02, 2.08);
		float r2 = dot(pc, pc);
		float gauss_edge = exp(-r2 * 1.45) * smoothstep(1.02, 0.42, sqrt(r2));

		// Soft hazy gaseous density — blends texture wisps gently with ethereal FBM mist!
		float tex_soft = pow(clamp(mix(tex_a.a, tex_b.a, 0.45), 0.0, 1.0), 1.25);
		float wispy = mix(0.48, 1.15, n1) * (0.62 + 0.38 * n2);
		float a = clamp(tex_soft * wispy * u_density_boost * gauss_edge, 0.0, 0.85) * u_alpha_scale;

		vec3 base_rgb = mix(tex_a.rgb, tex_b.rgb, 0.42);
		vec3 nebula_tint = mix(u_tint_emerald.rgb, u_tint_violet.rgb, clamp(n2 * 1.22 - 0.14, 0.0, 1.0));
		// Dreamy ethereal inner bioluminescence + soft misty lift
		float glow_wisp = (u_quality_tier >= 2) ? pow(clamp(n1 * 0.55 + n2 * 0.55, 0.0, 1.0), 3.0) * 0.52 : 0.0;
		vec3 rgb = mix(base_rgb, nebula_tint * 1.12, 0.52) + vec3(0.42, 1.0, 0.86) * glow_wisp;

		COLOR = vec4(rgb, a);
	}
}
