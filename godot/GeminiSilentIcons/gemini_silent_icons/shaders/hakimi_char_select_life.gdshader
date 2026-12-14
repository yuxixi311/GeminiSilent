shader_type canvas_item;
// Module C-2 (v1.0.0 RC3) — Lively Hakimi Floating Character-Select Portrait Living Shader!
// - Pure u_time uniform driven (ZERO built-in GLSL TIME -> 0% drift across 30/60/144fps!)
// - Strict face & eyes distortion shield (uv centered at (0.505, 0.195)) so her mischievous grin & heterochromia stay razor crisp!
// - Subtle lively periodic cat-ear tip micro-twitch (right ear ~(0.388, 0.095), left ear ~(0.580, 0.056))!
// - Weightless zero-gravity hair, billowing twin coat-tails, ruffled skirt & curved cat-tail starlight breeze!
// - Subtle iridescent rim shimmer & chest starlight pulse!
// - Never multiplies * COLOR twice in fragment() (uses varying v_modulate)!

uniform float u_time = 0.0;

varying vec4 v_modulate;

void vertex() {
	v_modulate = COLOR;
}

void fragment() {
	vec2 uv = UV;
	float t = u_time;

	// 1) Strict face + cat-paw distortion shield (zero wobble on eyes, mischievous fang grin & curled paw!)
	vec2 face_d = (uv - vec2(0.495, 0.198)) / vec2(0.125, 0.095);
	float face_shield = smoothstep(0.68, 1.30, length(face_d));

	// 2) Subtle lively cat-ear tip micro-twitch (periodic cute twitch every ~3.4s!)
	float twitch_cyc = mod(t, 3.4);
	float twitch_pulse = exp(-pow((twitch_cyc - 1.15) / 0.11, 2.0)) * sin((twitch_cyc - 1.15) * 42.0);
	float r_ear_mask = 1.0 - smoothstep(0.02, 0.068, length((uv - vec2(0.395, 0.096)) / vec2(1.0, 0.85)));
	float l_ear_mask = 1.0 - smoothstep(0.02, 0.072, length((uv - vec2(0.578, 0.066)) / vec2(1.0, 0.85)));
	vec2 ear_disp = vec2(
		(r_ear_mask * -0.0028 + l_ear_mask * 0.0032) * twitch_pulse,
		(r_ear_mask * 0.0022 + l_ear_mask * 0.0026) * abs(twitch_pulse)
	);

	// 3) Gentle lively upper-torso breathing heave
	float breath = sin(t * 2.35) * 0.0024;
	float torso_mask = smoothstep(0.16, 0.30, uv.y) * (1.0 - smoothstep(0.44, 0.62, uv.y));
	float breath_y = -breath * torso_mask * face_shield;

	// 4) Zero-gravity sweeping long hair (left & right billowing locks!)
	float hair_r_mask = smoothstep(0.58, 0.72, uv.x) * smoothstep(0.14, 0.25, uv.y) * (1.0 - smoothstep(0.48, 0.60, uv.y));
	float hair_l_mask = (1.0 - smoothstep(0.24, 0.36, uv.x)) * smoothstep(0.22, 0.32, uv.y) * (1.0 - smoothstep(0.46, 0.56, uv.y));
	float hair_wave_r = sin(t * 2.55 - uv.x * 13.0 + uv.y * 5.0) * 0.0056 * hair_r_mask;
	float hair_wave_l = sin(t * 2.35 + uv.x * 12.0 + uv.y * 4.5 + 1.1) * 0.0052 * hair_l_mask;

	// 5) Flaring twin coat-tails & fluffy curved cat tail (lower half buoyant sway!)
	float lower_mask = smoothstep(0.45, 0.66, uv.y);
	float side_tail_mask = (smoothstep(0.64, 0.80, uv.x) + (1.0 - smoothstep(0.18, 0.34, uv.x))) * lower_mask;
	float cat_tail_mask = (1.0 - smoothstep(0.05, 0.16, length((uv - vec2(0.635, 0.715)) / vec2(0.9, 1.15))));
	float coat_sway_x = sin(t * 2.10 - uv.y * 9.5) * 0.0062 * side_tail_mask;
	float tail_sway_x = sin(t * 2.85 - uv.y * 11.0 + 0.7) * 0.0075 * cat_tail_mask;
	float tail_sway_y = cos(t * 2.25 - uv.x * 8.0) * 0.0032 * (side_tail_mask + cat_tail_mask);

	vec2 warped_uv = uv + ear_disp + vec2(
		(hair_wave_r + hair_wave_l + coat_sway_x + tail_sway_x) * face_shield,
		breath_y + (hair_wave_r * 0.32 - hair_wave_l * 0.28 + tail_sway_y) * face_shield
	);
	warped_uv = clamp(warped_uv, vec2(0.001), vec2(0.999));

	vec4 tex = texture(TEXTURE, warped_uv);

	// 6) Soft iridescent starlight rim gleam + left-hip cyan potion glow pulse!
	float shimmer_band = sin((uv.x * 5.5 - uv.y * 4.0) - t * 2.4) * 0.5 + 0.5;
	float rim_gleam = pow(shimmer_band, 5.0) * 0.085 * tex.a * face_shield;
	vec3 prism_tint = mix(vec3(0.42, 0.94, 1.0), vec3(0.98, 0.64, 0.96), 0.5 + 0.5 * sin(t * 1.4 + uv.y * 6.0));

	// Local cyan potion vial internal luminescence pulse at uv=(0.522, 0.486)
	float vial_mask = (1.0 - smoothstep(0.015, 0.048, length((uv - vec2(0.522, 0.486)) / vec2(0.95, 1.15)))) * tex.a;
	float vial_pulse = (0.55 + 0.45 * sin(t * 3.8)) * 0.22 * vial_mask;

	// Local left-ear 4-point star hairpin glint at uv=(0.596, 0.124)
	float pin_mask = (1.0 - smoothstep(0.012, 0.042, length(uv - vec2(0.596, 0.124)))) * tex.a;
	float pin_pulse = pow(max(0.0, sin(t * 3.1 + 0.6)), 3.0) * 0.24 * pin_mask;

	vec3 final_rgb = tex.rgb + prism_tint * rim_gleam + vec3(0.20, 0.96, 1.0) * vial_pulse + vec3(0.96, 0.94, 1.0) * pin_pulse;
	COLOR = vec4(final_rgb, tex.a) * v_modulate;
}
