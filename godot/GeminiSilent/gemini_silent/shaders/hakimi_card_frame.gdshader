shader_type canvas_item;

// GeminiSilent — 蓝紫幻彩星夜卡框 Shader（100% 原创 GLSL）
// 支持 Steam Deck 3 档画质预设：
//   quality_tier = 0 (Low)    : 静态高明度星夜蓝紫金渐变，零动态开销
//   quality_tier = 1 (Medium) : 柔和斜向幻彩棱镜流光
//   quality_tier = 2 (High)   : 完整幻彩棱镜流光 + 细微四芒星辉微闪

uniform int quality_tier : hint_range(0, 2) = 2;
uniform float shimmer_speed : hint_range(0.0, 2.0) = 1.0;

uniform vec3 deep_indigo : source_color = vec3(0.11, 0.12, 0.30);
uniform vec3 sky_azure : source_color = vec3(0.36, 0.62, 0.98);
uniform vec3 pastel_lavender : source_color = vec3(0.66, 0.52, 0.98);
uniform vec3 prism_pink : source_color = vec3(0.95, 0.58, 0.88);
uniform vec3 star_gold : source_color = vec3(1.00, 0.89, 0.58);

varying vec4 modulate_color;

void vertex() {
	modulate_color = COLOR;
}

float star_spark(vec2 uv, vec2 center, float size) {
	vec2 d = abs(uv - center);
	float cross_h = exp(-d.y * (18.0 / size)) * exp(-d.x * (3.2 / size));
	float cross_v = exp(-d.x * (18.0 / size)) * exp(-d.y * (3.2 / size));
	return clamp((cross_h + cross_v) * 0.75, 0.0, 1.0);
}

void fragment() {
	vec4 src = texture(TEXTURE, UV);
	float lum = dot(src.rgb, vec3(0.299, 0.587, 0.114));

	// 沿卡牌对角线构造天蓝 -> 淡紫 -> 粉紫高明度渐变
	float grad_t = clamp(UV.x * 0.55 + UV.y * 0.45, 0.0, 1.0);
	vec3 mid_prism = mix(sky_azure, pastel_lavender, smoothstep(0.0, 0.55, grad_t));
	mid_prism = mix(mid_prism, prism_pink, smoothstep(0.50, 1.0, grad_t));

	// 依据原框灰度映射：深靛青阴影 -> 幻彩蓝紫中调 -> 星金描边高光
	vec3 mapped = mix(deep_indigo, mid_prism, smoothstep(0.12, 0.68, lum));
	mapped = mix(mapped, star_gold, smoothstep(0.72, 0.98, lum) * 0.88);

	if (quality_tier >= 1 && shimmer_speed > 0.001) {
		float wave = sin((UV.x * 4.5 - UV.y * 3.0) + TIME * 1.6 * shimmer_speed);
		float band = smoothstep(0.65, 1.0, wave) * smoothstep(0.25, 0.85, lum);
		vec3 prism_tint = mix(sky_azure, prism_pink, 0.5 + 0.5 * sin(TIME * 0.9 * shimmer_speed + UV.y * 4.0));
		mapped += prism_tint * band * 0.18;
	}

	if (quality_tier >= 2 && shimmer_speed > 0.001) {
		float t = TIME * shimmer_speed;
		float twinkle1 = 0.5 + 0.5 * sin(t * 2.3 + 0.7);
		float twinkle2 = 0.5 + 0.5 * sin(t * 1.9 + 3.1);
		float s1 = star_spark(UV, vec2(0.16, 0.14), 0.12) * twinkle1;
		float s2 = star_spark(UV, vec2(0.84, 0.18), 0.11) * twinkle2;
		float s3 = star_spark(UV, vec2(0.82, 0.82), 0.10) * twinkle1;
		mapped += star_gold * (s1 + s2 + s3) * 0.35 * smoothstep(0.15, 0.65, lum);
	}

	COLOR = vec4(mapped, src.a) * modulate_color;
}
