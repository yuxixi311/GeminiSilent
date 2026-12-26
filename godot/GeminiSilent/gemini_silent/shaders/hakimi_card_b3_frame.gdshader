shader_type canvas_item;
render_mode unshaded;

// The frame pass is a transparent inlay over the native TextureRect. It does
// not replace the underlying night-sky mapping or paint the description box.
// The plaque pass runs on the genuine NinePatchRect, never on its text.
uniform bool plaque = false;
uniform vec4 glow : source_color = vec4(0.957, 0.392, 0.573, 1.0);
uniform vec4 jewel : source_color = vec4(0.431, 0.141, 0.251, 1.0);
uniform vec4 region_px = vec4(0.0, 0.0, 300.0, 422.0);
uniform vec2 texels_per_unit = vec2(1.0);
uniform int quality_tier : hint_range(0, 2) = 2;
uniform float u_time = 0.0;
varying vec4 vertex_tint;

void vertex() { vertex_tint = COLOR; }

float region_mask(vec2 xy, vec2 pixel) {
	vec2 p = xy / pixel;
	if (any(lessThan(p, region_px.xy)) || any(greaterThanEqual(p, region_px.xy + region_px.zw))) {
		return 0.0;
	}
	return 1.0;
}

void fragment() {
	vec4 src = texture(TEXTURE, UV);
	float luma = dot(src.rgb, vec3(0.299, 0.587, 0.114));
	vec4 result;
	if (plaque) {
		vec3 metal = jewel.rgb * (0.72 + 0.58 * luma);
		metal = mix(metal, glow.rgb, smoothstep(0.73, 0.99, luma) * 0.26);
		result = vec4(metal, src.a);
	} else {
		vec2 uv = (UV / TEXTURE_PIXEL_SIZE - region_px.xy) / region_px.zw;
		vec2 span = 5.0 * texels_per_unit * TEXTURE_PIXEL_SIZE;
		// From each outer side sample ONLY outwards. Internal holes in the
		// frame (including the illustration window) never become a neon border.
		float edge = 0.0;
		if (uv.x < 0.09) { edge = max(edge, 1.0 - texture(TEXTURE, UV - vec2(span.x, 0.0)).a * region_mask(UV - vec2(span.x, 0.0), TEXTURE_PIXEL_SIZE)); }
		if (uv.x > 0.91) { edge = max(edge, 1.0 - texture(TEXTURE, UV + vec2(span.x, 0.0)).a * region_mask(UV + vec2(span.x, 0.0), TEXTURE_PIXEL_SIZE)); }
		if (uv.y < 0.065) { edge = max(edge, 1.0 - texture(TEXTURE, UV - vec2(0.0, span.y)).a * region_mask(UV - vec2(0.0, span.y), TEXTURE_PIXEL_SIZE)); }
		if (uv.y > 0.935) { edge = max(edge, 1.0 - texture(TEXTURE, UV + vec2(0.0, span.y)).a * region_mask(UV + vec2(0.0, span.y), TEXTURE_PIXEL_SIZE)); }
		float breath = quality_tier == 0 ? 1.0 : 0.94 + 0.06 * sin(u_time * 1.1 + uv.y * 2.0);
		result = vec4(glow.rgb, src.a * edge * 0.60 * breath);
	}
	COLOR = result * vertex_tint;
}
