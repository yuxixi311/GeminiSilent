shader_type canvas_item;
// Detached Enemy-Zone Anime "Judgment Cut" Dimensional Slash-Rifts (`裂空星光斩痕`) for D-021 v2.1 Grand Finale!
// ZERO torso-attached ribbons! All 4 criss-crossing razor slash-rifts tear strictly across the enemy arena
// (x in 0.48..0.98) synchronized to Hakimi's Right-Arm Strike 1 (Rifts 1-2) & Left-Arm Strike 2 (Rifts 3-4),
// then blaze incandescent moonlight-white & champagne star-gold during the 0.16s Snap Impact Frame!

uniform float u_time = 0.0;
uniform float u_rift1 : hint_range(0.0, 1.0) = 0.0;
uniform float u_rift2 : hint_range(0.0, 1.0) = 0.0;
uniform float u_rift3 : hint_range(0.0, 1.0) = 0.0;
uniform float u_rift4 : hint_range(0.0, 1.0) = 0.0;
uniform float u_alpha_scale : hint_range(0.0, 1.0) = 0.0;
uniform float u_impact_freeze : hint_range(0.0, 1.0) = 0.0;

vec4 eval_judgment_rift(vec2 p_aspect, vec2 a_uv, vec2 b_uv, float prog, vec3 aura_col, float time_val, float imp) {
	if (prog <= 0.002) {
		return vec4(0.0);
	}
	vec2 aspect = vec2(1.7778, 1.0);
	vec2 pa = a_uv * aspect;
	vec2 pb = b_uv * aspect;
	vec2 ab = pb - pa;
	float seg_len = max(0.001, length(ab));
	vec2 dir = ab / seg_len;
	vec2 nrm = vec2(-dir.y, dir.x);

	vec2 rel = p_aspect - pa;
	float along_u = dot(rel, dir) / seg_len;
	float perp = dot(rel, nrm);

	// Razor sweep along rift from 0 -> prog with crisp tapered diamond tips at both ends!
	float head = smoothstep(prog + 0.04, prog - 0.07, along_u);
	float tail = smoothstep(-0.02, 0.09, along_u);
	float in_seg = head * tail * step(0.0, along_u) * step(along_u, 1.0);
	if (in_seg <= 0.001) {
		return vec4(0.0);
	}

	float belly = sin(clamp(along_u, 0.0, 1.0) * 3.1415926);
	// Subtle crystalline dimensional fracture ripple along the rift edge
	float ripple = sin(along_u * 28.0 - time_val * 14.0) * 0.0032 * belly;
	float d = abs(perp + ripple);

	float core_w = mix(0.0022, 0.0115, pow(belly, 0.72)) * (1.0 + imp * 0.45);
	float halo_w = mix(0.008, 0.046, pow(belly, 0.65)) * (1.0 + imp * 0.30);

	float core = exp(-pow(d / max(0.0015, core_w), 2.0)) * in_seg;
	float halo = exp(-pow(d / max(0.005, halo_w), 2.0)) * in_seg * 0.82;

	// High-energy spark flash right at the leading slash head while tearing open
	float head_flash = exp(-pow((along_u - prog) / 0.055, 2.0)) * exp(-pow(d / 0.032, 2.0)) * (1.0 - smoothstep(0.88, 1.0, prog));

	vec3 c_halo = mix(aura_col, vec3(1.0, 0.90, 0.56), imp * 0.72);
	vec3 c_core = vec3(1.0, 0.99, 0.95);
	vec3 rgb = c_halo * (halo * 1.15) + c_core * (core * 1.55 + head_flash * 1.4);
	float a = clamp(core * 1.0 + halo * 0.78 + head_flash * 0.95, 0.0, 1.0);
	return vec4(rgb, a);
}

void fragment() {
	if (u_alpha_scale <= 0.002) {
		COLOR = vec4(0.0);
	} else {
		vec2 p = UV * vec2(1.7778, 1.0);
		// 4 crisp detached criss-crossing enemy-zone Judgment Cut slash-rifts (strictly x in 0.49..0.98!)
		// Strike 1 (Right Arm): 2 bold downward-right diagonals across Enemy #1 & #2
		vec4 r1 = eval_judgment_rift(p, vec2(0.50, 0.34), vec2(0.78, 0.80), u_rift1, vec3(0.24, 0.97, 1.00), u_time, u_impact_freeze);
		vec4 r2 = eval_judgment_rift(p, vec2(0.61, 0.25), vec2(0.92, 0.79), u_rift2, vec3(0.66, 0.40, 1.00), u_time + 0.5, u_impact_freeze);
		// Strike 2 (Left Arm Reverse Cross-Slash): 2 bold upward-right diagonals across Enemy #1/#2/#3 forming X-star lattice!
		vec4 r3 = eval_judgment_rift(p, vec2(0.52, 0.81), vec2(0.87, 0.31), u_rift3, vec3(1.00, 0.36, 0.90), u_time + 1.1, u_impact_freeze);
		vec4 r4 = eval_judgment_rift(p, vec2(0.65, 0.85), vec2(0.97, 0.35), u_rift4, vec3(1.00, 0.88, 0.48), u_time + 1.7, u_impact_freeze);

		vec3 rgb = r1.rgb + r2.rgb + r3.rgb + r4.rgb;
		float a = clamp(r1.a + r2.a + r3.a + r4.a, 0.0, 1.0) * u_alpha_scale;
		COLOR = vec4(rgb, a);
	}
}
