shader_type canvas_item;
// Module C-2 (Wave 2 v2.0) — Hakimi Campfire Rest Site Living Sprite Shader
// Pure u_time driven (ZERO built-in GLSL TIME -> 0.0% 30/60/144fps drift!).
// Adds:
//  1) Gentle cozy breathing chest/shoulder lift (anchored cleanly at seated bottom y=1.0 -> boots never float!)
//  2) Subtle warm campfire amber rim flicker on the right-facing fire side
//  3) Delicate cool starlight shimmer on the planted crystal daggers (lower-left region)

uniform float u_time = 0.0;
uniform float u_breath_amp = 0.0085;
uniform float u_sway_amp = 0.0038;
uniform float u_fire_flicker = 0.14;

varying vec4 v_modulate;

void vertex() {
	v_modulate = COLOR;
}

void fragment() {
	vec2 uv = UV;
	// Pin seated boots/tail bottom at uv.y = 0.96 so character stays firmly seated on ground
	float lift_mask = clamp((0.92 - uv.y) / 0.85, 0.0, 1.0);
	float breath = sin(u_time * 1.85) * u_breath_amp * lift_mask * lift_mask;
	// Soft hair/ribbon breeze on upper-left flowing hair region
	float hair_mask = clamp((0.55 - uv.x) * 2.0, 0.0, 1.0) * clamp((0.78 - uv.y) * 1.4, 0.0, 1.0);
	float sway = sin(u_time * 2.3 + uv.y * 5.2) * u_sway_amp * hair_mask;

	vec2 suv = clamp(vec2(uv.x + sway, uv.y + breath), vec2(0.001), vec2(0.999));
	vec4 tex = texture(TEXTURE, suv);
	if (tex.a < 0.01) {
		COLOR = vec4(0.0);
	} else {
		// Organic campfire flicker from the right side (uv.x -> 1.0)
		float flick = 0.65 + 0.22 * sin(u_time * 5.3) + 0.13 * sin(u_time * 8.9 + 1.4);
		float right_rim = smoothstep(0.32, 0.92, uv.x) * smoothstep(0.05, 0.88, uv.y);
		vec3 warm_tint = vec3(1.00, 0.68, 0.34) * (u_fire_flicker * flick * right_rim);

		// Subtle blue-violet nightlight pulse on twin planted crystal daggers (bottom-left x<0.32, y>0.55)
		float dag_mask = smoothstep(0.36, 0.10, uv.x) * smoothstep(0.50, 0.86, uv.y);
		float dag_pulse = 0.5 + 0.5 * sin(u_time * 2.8);
		vec3 dag_glow = vec3(0.28, 0.72, 1.00) * (0.09 * dag_pulse * dag_mask);

		vec3 col = clamp(tex.rgb + warm_tint + dag_glow, 0.0, 1.0);
		COLOR = vec4(col, tex.a) * v_modulate;
	}
}
