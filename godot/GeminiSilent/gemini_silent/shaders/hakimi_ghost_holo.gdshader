shader_type canvas_item;

// GeminiSilent Gate #2C v2 Holographic Translucent Afterimage Clone Shader
// Renders frozen SpineSprite clones of Hakimi (Page-1 character silhouette ONLY; automatically hides
// Page-2 VFX slots via tex_w < 3000 guard!) into glowing translucent cyan/violet/magenta/gold mirages
// faithful to afterimage.png. Compatible with Godot 4.5.1 OpenGL 3.3 Compatibility & Forward+.

uniform vec3 tint_top : source_color = vec3(0.486, 1.000, 1.000);
uniform vec3 tint_bottom : source_color = vec3(0.180, 0.659, 1.000);
uniform float ghost_alpha : hint_range(0.0, 1.0) = 0.75;
uniform float rim_boost : hint_range(0.5, 2.2) = 1.35;

varying vec4 v_slot_color;
varying float v_local_y;

void vertex() {
	v_slot_color = COLOR;
	v_local_y = VERTEX.y;
}

void fragment() {
	float tex_w = 1.0 / max(TEXTURE_PIXEL_SIZE.x, 0.000001);
	if (tex_w < 3000.0) {
		// Suppress Page-2 VFX sprites on ghost clones so ONLY Hakimi's silhouette echoes cleanly
		COLOR = vec4(0.0);
	} else {
		vec4 tex = texture(TEXTURE, UV);
		float a = tex.a * v_slot_color.a;
		if (a <= 0.025) {
			COLOR = vec4(0.0);
		} else {
			// Smooth vertical gradient from boots (0) -> cat ears (1)
			float h_t = clamp(-v_local_y / 840.0, 0.0, 1.0);
			vec3 grad = mix(tint_bottom, tint_top, h_t);

			// Preserve crisp anime silhouette detail & lineart readability inside translucent mirage
			// High cel_tone floor (0.72) keeps dark navy sleeves luminous pastel-hologram (ZERO muddy olive, ZERO white clip!)
			float lum = dot(tex.rgb, vec3(0.299, 0.587, 0.114));
			float cel_tone = mix(0.72, 1.06, smoothstep(0.08, 0.88, lum));
			vec3 holo_rgb = mix(grad * cel_tone, vec3(0.95, 0.97, 1.0), smoothstep(0.72, 0.98, lum) * 0.22);
			holo_rgb *= rim_boost;

			// Slight translucent lift on inner regions so stacked clones read clearly like afterimage.png
			float final_a = clamp(a * ghost_alpha, 0.0, 0.92);
			COLOR = vec4(clamp(holo_rgb, 0.0, 1.0), final_a);
		}
	}
}
