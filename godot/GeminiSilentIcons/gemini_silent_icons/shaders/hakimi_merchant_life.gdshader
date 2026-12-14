shader_type canvas_item;
// Module C-2 (Wave 2 v2.1) — Hakimi Spire Merchant Shop Independent Sprite Shader
// Pure u_time driven + v_modulate (ZERO built-in GLSL TIME, ZERO COLOR*COLOR RGB-squaring!).
// Subtle happy bouncing idle breath anchored strictly at boots (uv.y = 0.97) + playful tail/hair sway!

uniform float u_time = 0.0;
uniform float u_bounce_amp = 0.0080;
uniform float u_sway_amp = 0.0045;

varying vec4 v_modulate;

void vertex() {
	v_modulate = COLOR;
}

void fragment() {
	vec2 uv = UV;
	float lift_mask = clamp((0.95 - uv.y) / 0.90, 0.0, 1.0);
	float bounce = sin(u_time * 3.1) * u_bounce_amp * lift_mask * lift_mask;
	// Playful tail & outer hair wag on left side (uv.x < 0.42)
	float tail_mask = clamp((0.46 - uv.x) * 2.4, 0.0, 1.0) * clamp((0.82 - uv.y) * 1.4, 0.0, 1.0);
	float wag = sin(u_time * 4.2 + uv.y * 5.0) * u_sway_amp * tail_mask;

	vec2 suv = clamp(vec2(uv.x + wag, uv.y + bounce), vec2(0.001), vec2(0.999));
	vec4 tex = texture(TEXTURE, suv);
	if (tex.a < 0.01) {
		COLOR = vec4(0.0);
	} else {
		// Delicate warm shop lantern highlight shimmer
		float gleam = 0.5 + 0.5 * sin(u_time * 2.6 + uv.x * 3.0);
		float hi = smoothstep(0.55, 0.95, dot(tex.rgb, vec3(0.299, 0.587, 0.114))) * gleam * 0.05;
		vec3 col = clamp(tex.rgb + vec3(1.0, 0.92, 0.72) * hi, 0.0, 1.0);
		COLOR = vec4(col, tex.a) * v_modulate;
	}
}
