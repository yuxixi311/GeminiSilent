shader_type canvas_item;
render_mode unshaded;

// A transparent pass on a child of the official PortraitBorder keeps its
// original rarity material untouched underneath. No geometric edge model:
// only opaque texels with transparent neighbours below them can carry light.
uniform vec4 glow : source_color = vec4(0.957, 0.392, 0.573, 1.0);
uniform vec4 region_px = vec4(0.0, 0.0, 300.0, 230.0);
uniform vec2 texels_per_unit = vec2(1.0);
uniform int quality_tier : hint_range(0, 2) = 2;
uniform float u_time = 0.0;
varying vec4 vertex_tint;

void vertex() { vertex_tint = COLOR; }

float lower_region_mask(vec2 q, vec2 pixel) {
	return q.y / pixel.y < region_px.y + region_px.w ? 1.0 : 0.0;
}

void fragment() {
	float a = texture(TEXTURE, UV).a;
	vec2 local_uv = (UV / TEXTURE_PIXEL_SIZE - region_px.xy) / region_px.zw;
	vec2 band_uv = UV + vec2(0.0, TEXTURE_PIXEL_SIZE.y * texels_per_unit.y * 4.0);
	vec2 bevel_uv = UV + vec2(0.0, TEXTURE_PIXEL_SIZE.y * texels_per_unit.y);
	float band = max(0.0, a - texture(TEXTURE, band_uv).a * lower_region_mask(band_uv, TEXTURE_PIXEL_SIZE));
	float bevel = max(0.0, a - texture(TEXTURE, bevel_uv).a * lower_region_mask(bevel_uv, TEXTURE_PIXEL_SIZE));
	float lower = smoothstep(0.55, 0.66, local_uv.y);
	float glint = quality_tier == 0 ? 0.0 : 0.06 * (0.5 + 0.5 * cos(u_time * 1.2 - 6.0 * local_uv.x));
	vec3 inlay = mix(glow.rgb, vec3(1.0), bevel * 0.18 + glint);
	COLOR = vec4(inlay, band * lower * 0.90) * vertex_tint;
}
