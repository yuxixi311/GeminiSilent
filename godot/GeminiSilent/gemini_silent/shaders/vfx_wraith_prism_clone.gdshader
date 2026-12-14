shader_type canvas_item;
// Real-time live-pose SpineSprite prismatic phantom clone shader (D-021 Wraith Form Centerpiece!).
// Pure u_time driven silky spectral scan-shimmer + iridescent rim glow + chromatic edge aura.

uniform float u_time = 0.0;
uniform vec4 u_color_top : source_color = vec4(0.24, 0.96, 1.00, 1.0);
uniform vec4 u_color_bot : source_color = vec4(0.66, 0.38, 1.00, 1.0);
uniform vec4 u_rim_accent : source_color = vec4(1.00, 0.90, 0.62, 1.0);
uniform float u_clone_alpha : hint_range(0.0, 1.0) = 0.52;
uniform float u_phase_offset = 0.0;

void fragment() {
	if (u_clone_alpha <= 0.002) {
		COLOR = vec4(0.0);
	} else {
		vec4 src = texture(TEXTURE, UV);
		if (src.a <= 0.01) {
			COLOR = vec4(0.0);
		} else {
			float luma = dot(src.rgb, vec3(0.299, 0.587, 0.114));
			float grad_t = clamp(UV.y * 1.08, 0.0, 1.0);
			vec3 grad = mix(u_color_top.rgb, u_color_bot.rgb, grad_t);

			// Dreamy ethereal scan-shimmer ribbons gliding up the phantom body
			float scan = 0.84 + 0.16 * sin(SCREEN_UV.y * 90.0 - u_time * 5.2 + u_phase_offset);
			float prism_wave = 0.5 + 0.5 * sin(SCREEN_UV.y * 16.0 + SCREEN_UV.x * 10.0 - u_time * 3.2 + u_phase_offset);
			vec3 rgb = mix(grad * (0.72 + 0.55 * luma), u_rim_accent.rgb, pow(prism_wave, 3.0) * 0.34);
			rgb *= scan * 1.18;

			// Soft spectral silhouette transparency preserving crisp hair/ear/outfit contours
			float a = src.a * u_clone_alpha * (0.86 + 0.14 * sin(u_time * 2.8 + u_phase_offset));
			COLOR = vec4(rgb, clamp(a, 0.0, 0.85));
		}
	}
}
