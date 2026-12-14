shader_type canvas_item;
// Soft Ethereal FBM Atmospheric Toxic Haze Veil + Out-of-Focus Glowing Bokeh Spores (D-021 v2.1).
// Wraps seamlessly around & beyond textured mist plumes with wide radial Gaussian falloff (ZERO hard edges!).

uniform float u_time = 0.0;
uniform float u_alpha_scale : hint_range(0.0, 1.0) = 0.30;
uniform float u_scroll_x : hint_range(-2.0, 2.0) = 0.24;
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
		float r = length(p);
		if (r >= 0.995) {
			COLOR = vec4(0.0);
		} else {
			float f1 = fbm(UV * vec2(4.2, 2.8) + vec2(-u_time * u_scroll_x * 2.0, u_time * 0.28));
			float f2 = fbm(UV * vec2(6.5, 4.2) + vec2(-u_time * u_scroll_x * 2.8 + 3.2, -u_time * 0.35));
			float radial = pow(smoothstep(0.995, 0.08, r), 1.45);
			float haze = radial * smoothstep(0.18, 0.88, f1 * 0.65 + f2 * 0.45);

			// Out-of-focus soft glowing bokeh spores drifting gently through the toxic haze!
			float bokeh = 0.0;
			if (u_quality_tier >= 2) {
				vec2 b_uv = UV * vec2(14.0, 8.0) + vec2(-u_time * 0.45, u_time * 0.52);
				vec2 gi = floor(b_uv);
				vec2 gf = fract(b_uv) - 0.5;
				float h = hash21(gi);
				if (h > 0.80) {
					vec2 off = vec2(sin(u_time * 1.4 + h * 18.0), cos(u_time * 1.1 + h * 12.0)) * 0.22;
					float bd = length(gf - off);
					float br = 0.12 + fract(h * 7.3) * 0.16;
					bokeh = smoothstep(br, br * 0.22, bd) * (0.45 + 0.55 * sin(u_time * 2.8 + h * 30.0)) * radial;
				}
			}

			vec3 col_em = vec3(0.16, 0.96, 0.68);
			vec3 col_vi = vec3(0.68, 0.38, 1.00);
			vec3 rgb = mix(col_em, col_vi, clamp(f2 * 1.15 - 0.10, 0.0, 1.0));
			rgb += vec3(0.65, 1.0, 0.90) * bokeh * 0.95;
			float a = clamp(haze * 0.85 + bokeh * 0.55, 0.0, 1.0) * u_alpha_scale;
			COLOR = vec4(rgb, a);
		}
	}
}
