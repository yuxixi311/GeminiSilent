shader_type canvas_item;
// Dense swirling indigo-violet-cyan dimensional FBM star-nebula mist veil (D-021 Wraith Form).
// Smooth radial falloff on a quad — ZERO hard box borders, ZERO draw_rect!

uniform float u_time = 0.0;
uniform float u_alpha_scale : hint_range(0.0, 1.0) = 1.0;
uniform int u_quality_tier : hint_range(0, 2) = 2;

float hash21(vec2 p) {
	p = fract(p * vec2(234.34, 435.345));
	p += dot(p, p + 34.23);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash21(i), hash21(i + vec2(1.0, 0.0)), f.x),
	           mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), f.x), f.y);
}

float fbm(vec2 p) {
	float v = 0.55 * vnoise(p);
	v += 0.28 * vnoise(p * 2.1 + vec2(2.4, -1.3));
	v += 0.17 * vnoise(p * 4.3 + vec2(-3.1, 2.7));
	return v;
}

void fragment() {
	if (u_alpha_scale <= 0.002) {
		COLOR = vec4(0.0);
	} else {
		vec2 p = UV * 2.0 - 1.0;
		p.y *= 0.88;
		float r = length(p);
		if (r >= 0.99) {
			COLOR = vec4(0.0);
		} else {
			float ang = atan(p.y, p.x);
			vec2 swirl_uv = vec2(p.x * cos(u_time * 0.22) - p.y * sin(u_time * 0.22),
			                     p.x * sin(u_time * 0.22) + p.y * cos(u_time * 0.22));
			float f1 = fbm(swirl_uv * 2.4 + vec2(0.0, u_time * 0.55));
			float f2 = fbm(p * 3.8 - vec2(u_time * 0.35, u_time * 0.65));

			float radial = pow(smoothstep(0.99, 0.12, r), 1.35);
			float wisp = smoothstep(0.28, 0.85, f1 * 0.65 + f2 * 0.45);
			float veil_a = radial * (0.28 + 0.72 * wisp);

			// Subtle twinkling dimensional stars inside the nebula veil
			float star = 0.0;
			if (u_quality_tier >= 2) {
				vec2 g = floor(UV * 28.0);
				vec2 lf = fract(UV * 28.0) - 0.5;
				float sh = hash21(g);
				if (sh > 0.92) {
					float d_st = length(lf);
					float tw = 0.45 + 0.55 * sin(u_time * (3.5 + sh * 4.0) + sh * 30.0);
					star = exp(-d_st * d_st * 42.0) * tw * radial;
				}
			}

			vec3 c_ind = vec3(0.24, 0.18, 0.68);
			vec3 c_cyn = vec3(0.24, 0.94, 1.00);
			vec3 c_mag = vec3(0.95, 0.44, 0.96);
			vec3 rgb = mix(c_ind, c_cyn, clamp(f1 * 1.15, 0.0, 1.0));
			rgb = mix(rgb, c_mag, clamp(f2 * 0.85 - 0.15, 0.0, 0.75) * (0.5 + 0.5 * sin(ang * 2.0 - u_time * 1.2)));
			rgb += vec3(0.95, 0.98, 1.0) * star * 1.2;

			COLOR = vec4(rgb, clamp(veil_a * 0.64 + star * 0.75, 0.0, 0.88) * u_alpha_scale);
		}
	}
}
