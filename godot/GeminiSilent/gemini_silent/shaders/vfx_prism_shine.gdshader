shader_type canvas_item;
// Pure u_time diagonal crystalline shine + subtle chromatic highlight for vfx_hd_06 & vfx_hd_12 Shivs!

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
			COLOR = vec4(rgb, tex.a * u_tint_color.a * u_alpha_scale);
		}
	}
}
