shader_type canvas_item;
// Full-Screen Colossal Prismatic Four-Point Star Supernova (`✦`) + Dual Rainbow-Aurora Shockwave Rings! (D-021 Act 2 Climax!)

uniform float u_time = 0.0;
uniform float u_burst_u : hint_range(0.0, 1.0) = 0.0;
uniform float u_alpha_scale : hint_range(0.0, 1.0) = 0.0;
uniform vec2 u_center_uv = vec2(0.72, 0.56);

vec3 aurora_hue(float p) {
	vec3 c0 = vec3(0.24, 0.97, 1.00);
	vec3 c1 = vec3(0.64, 0.42, 1.00);
	vec3 c2 = vec3(1.00, 0.36, 0.90);
	vec3 c3 = vec3(1.00, 0.90, 0.52);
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
		vec2 p = (UV - u_center_uv) * vec2(1.7778, 1.0);
		float r = length(p);
		float ang = atan(p.y, p.x);

		// 1) Colossal Prismatic Four-Point Star Supernova (`✦`) radiating across the entire enemy arena!
		float star_scale = mix(0.18, 0.95, 1.0 - pow(1.0 - u_burst_u, 2.6));
		float star_fade = (1.0 - smoothstep(0.35, 1.0, u_burst_u));
		// Razor horizontal & vertical 4-point star spikes + rotated 45-deg secondary prism spikes
		float s_h = exp(-abs(p.y) / max(0.004, 0.032 * star_scale)) * exp(-abs(p.x) / max(0.04, 0.92 * star_scale));
		float s_v = exp(-abs(p.x) / max(0.004, 0.030 * star_scale)) * exp(-abs(p.y) / max(0.04, 0.68 * star_scale));
		vec2 pr = vec2(p.x * 0.7071 - p.y * 0.7071, p.x * 0.7071 + p.y * 0.7071);
		float s_d1 = exp(-abs(pr.y) / max(0.004, 0.018 * star_scale)) * exp(-abs(pr.x) / max(0.03, 0.48 * star_scale)) * 0.65;
		float s_d2 = exp(-abs(pr.x) / max(0.004, 0.018 * star_scale)) * exp(-abs(pr.y) / max(0.03, 0.48 * star_scale)) * 0.65;
		float core_orb = exp(-r * r / max(0.002, 0.042 * star_scale * star_scale));
		float star_k = clamp((s_h + s_v + s_d1 + s_d2 + core_orb * 1.4), 0.0, 1.6) * star_fade;

		// 2) Dual Sweeping Rainbow-Aurora Shockwave Rings expanding across 100% of viewport!
		float r1 = mix(0.04, 1.42, 1.0 - pow(1.0 - u_burst_u, 2.2));
		float r2 = mix(0.01, 1.12, 1.0 - pow(1.0 - max(0.0, u_burst_u - 0.10) / 0.90, 2.0));
		float w1 = exp(-pow((r - r1) / 0.055, 2.0)) * (1.0 - u_burst_u) * 0.95;
		float w2 = exp(-pow((r - r2) / 0.038, 2.0)) * (1.0 - u_burst_u * 0.85) * 0.72 * step(0.10, u_burst_u);

		// Subtle radial aurora rays
		float rays = (0.55 + 0.45 * sin(ang * 12.0 - u_time * 5.0)) * exp(-r * 1.8) * star_fade * 0.42;

		vec3 hue = aurora_hue(ang / 6.283185 + r * 0.8 - u_time * 0.55);
		vec3 rgb = hue * (w1 + w2 + rays + star_k * 0.62) + vec3(1.0, 0.98, 0.92) * (star_k * 0.75 + w1 * 0.35);
		float a = clamp((star_k * 0.92 + w1 + w2 + rays) * u_alpha_scale, 0.0, 1.0);
		COLOR = vec4(rgb, a);
	}
}
