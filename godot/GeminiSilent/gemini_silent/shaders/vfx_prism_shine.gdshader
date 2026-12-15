shader_type canvas_item;
// Pure u_time diagonal crystalline shine + subtle chromatic highlight for vfx_hd_06 & vfx_hd_12 Shivs!

// Opt-in on the perfect-block material only. All card casts retain their palette.
uniform bool u_full_guard = false;
uniform float u_time = 0.0;
uniform float u_shine_speed : hint_range(-4.0, 4.0) = 0.95;
uniform float u_shine_width : hint_range(0.05, 0.40) = 0.15;
uniform float u_pulse_intensity : hint_range(0.0, 0.6) = 0.22;
uniform vec4 u_tint_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform float u_alpha_scale : hint_range(0.0, 1.0) = 1.0;

void fragment() {
	if (u_alpha_scale <= 0.002) {
		COLOR = vec4(0.0);
	} else {
		vec4 tex = texture(TEXTURE, UV);
		if (tex.a <= 0.004) {
			COLOR = vec4(0.0);
		} else {
			float diag = UV.x * 0.75 + UV.y * 0.65;
			float sweep_pos = fract(u_time * u_shine_speed) * 2.2 - 0.6;
			float shine = exp(-pow((diag - sweep_pos) / max(0.04, u_shine_width), 2.0));
			float pulse = 1.0 + sin(u_time * 4.2) * u_pulse_intensity;
			vec3 rgb = tex.rgb * u_tint_color.rgb * pulse + vec3(0.85, 0.98, 1.0) * (shine * 0.55);
			if (u_full_guard) {
				// Follow the painted eight-point inlay with a soft mask. Keep its
				// original light and shadow, even while the glint crosses the rim.
				vec2 d = abs(UV - vec2(0.5)) / vec2(0.168, 0.177);
				float major = max(d.x, d.y);
				float minor = min(d.x, d.y);
				float star = 1.0 - smoothstep(0.88, 1.08, min(major + 3.2 * minor, 3.25 * major - 1.15 * minor));
				float light = dot(tex.rgb, vec3(0.28, 0.57, 0.15));
				float glass = smoothstep(0.0, 0.16, tex.b - tex.r);
				vec3 ice = mix(tex.rgb, light * vec3(0.63, 1.09, 1.15), glass * 0.69);
				vec3 gold = vec3(1.13, 0.93, 0.58) * light + vec3(0.067, 0.03, 0.012);
				rgb = mix(ice, gold, star * 0.91) * pulse;
				rgb += vec3(0.79, 0.97, 1.0) * shine * (0.21 - 0.18 * star);
			}
			COLOR = vec4(rgb, tex.a * u_tint_color.a * u_alpha_scale);
		}
	}
}
