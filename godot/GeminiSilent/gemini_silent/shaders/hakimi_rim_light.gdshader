shader_type canvas_item;

// GeminiSilent Gate #2C v2 Production 360-Degree Normal-Assisted Anime Cel Rim-Light Shader
// Compatible with SpineSprite.normal_material on Godot 4.5.1 (Forward+ and OpenGL 3.3 Compatibility).
// - Page-1 Auto-Guard (tex_w > 3000.0 -> 4096x2048 character atlas): samples 1:1 hakimi_normal.png
// - Page-2 Auto-Guard (tex_w <= 3000.0 -> 2048x2048 hakimi_vfx.png): pure color passthrough + slot alpha,
//   100% bypassing character normal map with ZERO normal cross-contamination!
// - Supports `rim_prismatic_overdrive` iridescent animated rim wave for Blade Dance & After Image
// - Strict zero-halo transparency guard (albedo.a <= 0.004 -> vec4(0.0), strict_bg_max == 0)
// - Steam Deck 3-tier quality presets:
//     0 = Low    : zero-cost original art passthrough (+ minimal hit flash)
//     1 = Medium : crisp single-direction cel rim highlight
//     2 = High   : full 360-deg dual-color cel rim + opposite bounce + scatter + prismatic overdrive + hit flash

uniform sampler2D silver_prop : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D normal_atlas : filter_linear, repeat_disable;
uniform int quality_tier : hint_range(0, 2) = 2;
uniform vec3 light_dir = vec3(0.92, -0.15, 0.36);
uniform vec3 rim_color : source_color = vec3(0.24, 0.92, 1.00);
uniform vec3 bounce_color : source_color = vec3(0.66, 0.38, 1.00);
uniform float rim_intensity : hint_range(0.0, 2.5) = 0.24;
uniform float rim_sharpness : hint_range(0.5, 4.0) = 1.45;
uniform float cel_step_low : hint_range(0.0, 0.8) = 0.24;
uniform float cel_step_high : hint_range(0.1, 1.0) = 0.54;
uniform float bounce_intensity : hint_range(0.0, 1.0) = 0.30;
uniform float impact_flash : hint_range(0.0, 1.0) = 0.0;
uniform vec3 flash_color : source_color = vec3(1.00, 0.94, 1.00);
uniform float prismatic_overdrive : hint_range(0.0, 1.0) = 0.0;
uniform float prismatic_phase : hint_range(0.0, 6.283185) = 0.0;

// Wraith, intangible and shadowmeld are costume-only pigments. The shared
// clock is supplied by the character's deterministic advance, never by GLSL.
uniform float wraith_phase : hint_range(0.0, 1.0) = 0.0;
uniform float intangible_phase : hint_range(0.0, 1.0) = 0.0;
uniform float shadowmeld_phase : hint_range(0.0, 1.0) = 0.0;
uniform float phase_clock = 0.0;

varying vec4 v_slot_color;
uniform float lake_light = 0.;
uniform float cue_power = 0.0;
uniform vec2 cue_center = vec2(0.);
uniform vec2 cue_face = vec2(0.);
uniform vec3 cue_light = vec3(1.);
varying vec2 v_cue_pos;
varying float v_local_y;

void vertex() {
	v_slot_color = COLOR;
	v_local_y = VERTEX.y;
	v_cue_pos = VERTEX;
}

vec3 prismatic_spectrum(float t) {
	// Smooth cycle: Neon Cyan (#38FFFF) -> Hot Lilac-Magenta (#FF7CF8) -> Star Gold (#FFE075) -> Cyan
	vec3 c0 = vec3(0.220, 1.000, 1.000);
	vec3 c1 = vec3(1.000, 0.486, 0.973);
	vec3 c2 = vec3(1.000, 0.878, 0.459);
	float f = fract(t) * 3.0;
	if (f < 1.0) {
		return mix(c0, c1, f);
	} else if (f < 2.0) {
		return mix(c1, c2, f - 1.0);
	} else {
		return mix(c2, c0, f - 2.0);
	}
}

// The same two pigments are present on both the coat and the lower bounce.
// Use remaining channel headroom instead of clipping added light to white.
// Local positions use the untouched Spine rig; protect facial contrast.
vec3 brush_light(vec3 base, vec3 accent, float opacity) {
	float face = 1.0 - smoothstep(62.0, 119.0, distance(v_cue_pos,cue_face));
	float cloth = (1.0-face) * smoothstep(0.015,0.45,opacity);
	float lo = smoothstep(-480.0,-20.0,v_local_y);
	float lum = dot(base,vec3(.299,.587,.114));
	float edge = smoothstep(0.11,0.93,opacity);
	float amount = mix(.049,.033,face) + .020 * lo;
	vec3 shade = mix(vec3(.83,.79,.94), vec3(.91,.80,.88),lo);
	vec3 paint = base * mix(vec3(1.),shade,cloth*.21);
	paint *= 1.0 - amount * smoothstep(.22,.88,lum);
	paint = mix(paint, vec3(.155,.103,.231), .043*cloth*(1.0-lum));
	vec3 mist = vec3(.073,.046,.094) * (lake_light * lo * lo * cloth);
	paint += (1.0-paint)*(mist + accent*edge*mix(.83,.36,face));
	return paint;
}


// The page-one rectangles are the face/iris entries in the existing character
// atlas. Keep expression attachments opaque even if the pose swings away from
// the sampled eye bone; the cue-based soft mask also covers moving face art on
// secondary costume pages and the neighbouring bangs.
bool phase_atlas_rect(vec2 p, vec2 origin, vec2 extent) {
	return all(greaterThanEqual(p, origin - vec2(1.0))) && all(lessThanEqual(p, origin + extent + vec2(1.0)));
}

float phase_face_atlas(vec2 p) {
	bool covered = phase_atlas_rect(p, vec2(2581.,522.),vec2(323.,390.))
		|| phase_atlas_rect(p,vec2(3766.,6.),vec2(177.,180.))
		|| phase_atlas_rect(p,vec2(3766.,198.),vec2(177.,180.))
		|| phase_atlas_rect(p,vec2(3745.,390.),vec2(177.,180.))
		|| phase_atlas_rect(p,vec2(3489.,739.),vec2(177.,180.))
		|| phase_atlas_rect(p,vec2(3678.,582.),vec2(177.,180.))
		|| phase_atlas_rect(p,vec2(3867.,582.),vec2(177.,180.))
		|| phase_atlas_rect(p,vec2(3678.,774.),vec2(177.,180.))
		|| phase_atlas_rect(p,vec2(701.,1739.),vec2(69.,52.))
		|| phase_atlas_rect(p,vec2(658.,1991.),vec2(44.,51.))
		|| phase_atlas_rect(p,vec2(2904.,924.),vec2(81.,62.))
		|| phase_atlas_rect(p,vec2(3955.,333.),vec2(78.,45.))
		|| phase_atlas_rect(p,vec2(4045.,333.),vec2(40.,45.))
		|| phase_atlas_rect(p,vec2(658.,1869.),vec2(31.,43.))
		|| phase_atlas_rect(p,vec2(3703.,64.),vec2(50.,50.))
		|| phase_atlas_rect(p,vec2(2283.,2015.),vec2(40.,24.))
		|| phase_atlas_rect(p,vec2(1377.,1803.),vec2(58.,30.))
		|| phase_atlas_rect(p,vec2(3663.,503.),vec2(70.,46.))
		|| phase_atlas_rect(p,vec2(3703.,6.),vec2(51.,46.))
		|| phase_atlas_rect(p,vec2(2581.,1020.),vec2(32.,22.));
	return covered ? 1.0 : 0.0;
}

vec4 costume_phase(vec4 base, vec2 uv, vec2 atlas_size, float outline) {
	float ghost = clamp(wraith_phase,0.0,1.0);
	float intangible = clamp(intangible_phase,0.0,1.0);
	float shadow = clamp(shadowmeld_phase,0.0,1.0);
	vec2 eye_delta = v_cue_pos - cue_face;
	float face = 1.0 - smoothstep(0.90,1.48,length((eye_delta + vec2(26.0,-28.0))/vec2(170.0,182.0)));
	float iris_rect = 0.0;
	if (all(lessThan(abs(atlas_size-vec2(4096.,2048.)),vec2(.5)))) {
		vec2 p = uv * atlas_size;
		face = max(face,phase_face_atlas(p));
		iris_rect = (phase_atlas_rect(p,vec2(658.,1991.),vec2(44.,51.))
			|| phase_atlas_rect(p,vec2(658.,1869.),vec2(31.,43.))) ? 1.0 : 0.0;
	}
	float clear_cloth = 1.0-face;
	float low = smoothstep(-520.0,-40.0,v_local_y);
	float wave = 0.5 + 0.5*sin(v_local_y*0.023 - phase_clock*2.1 + v_cue_pos.x*.006);
	float lum = dot(base.rgb,vec3(.299,.587,.114));
	float pigment = smoothstep(.06,.31,lum);

	// A low-key indigo veil darkens the cloth, not the expression or lashes.
	vec3 shaded = base.rgb * vec3(.49,.47,.72);
	shaded += (vec3(1.)-shaded)*vec3(.040,.026,.103)*(.34+.66*pigment);
	vec3 paint = mix(base.rgb,shaded,shadow*clear_cloth);

	// Blue moonlight and a silver-blue contour on the wraith's existing art.
	// Modulate remaining headroom rather than adding an overexposed white rim.
	float moon_edge = 0.08 + 0.22*outline;
	vec3 moon = mix(paint*vec3(.68,.89,1.00),lum*vec3(.58,.85,1.00),.27);
	moon += (vec3(1.)-moon)*vec3(.15,.49,.64)*moon_edge*pigment;
	paint = mix(paint,moon,ghost*clear_cloth);

	// The distinct intangible motif is frosted silver gauze with a shallow
	// travelling phase ripple. Combining phases uses the softer transmission
	// envelope, not multiplicative opacity loss.
	vec3 frost = mix(paint,lum*vec3(.87,.96,1.00),.58);
	float frost_light = .13+.065*wave+.10*outline;
	frost += (vec3(1.)-frost)*vec3(.58,.77,.87)*frost_light*pigment;
	paint = mix(paint,frost,intangible*clear_cloth);

	// Preserve the original pink/gold hue. Only warm chromatic iris pixels
	// (atlas cells or the immediate eye line in an alternative expression)
	// receive a small brightness gain; keep black outlines and sclera intact.
	float chroma = max(base.r,max(base.g,base.b))-min(base.r,min(base.g,base.b));
	float pink = smoothstep(.015,.14,base.r-base.g) * smoothstep(.025,.18,base.b-base.g);
	float gold = smoothstep(.06,.21,base.r-base.b) * smoothstep(.025,.12,base.g-base.b);
	float eye_line = 1.0-smoothstep(.60,1.0,length((eye_delta+vec2(42.,0.))/vec2(116.,45.)));
	float iris = max(iris_rect,eye_line*face) * smoothstep(.09,.25,chroma) * max(pink,gold) * pigment;
	paint = mix(paint,base.rgb*(1.0+.14*iris),shadow*iris);
	// A new phase cannot lift any channel over the soft highlight ceiling
	// unless the original art was already brighter there.
	paint = clamp(min(paint,max(base.rgb,vec3(.94))),0.0,1.0);
	float wraith_transmission = mix(.80,.74,low);
	float intangible_transmission = mix(.705,.64,low) + .012*(wave-.5);
	float transmission = min(mix(1.0,wraith_transmission,ghost),mix(1.0,intangible_transmission,intangible));
	transmission = mix(transmission,1.0,face);
	return vec4(paint,base.a*transmission);
}

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	// R20. Only the old 520 x 112 projectile on page 2. Spine still supplies its
	// motion, draw order and opacity. No change to the rig or other atlas pages.
	if (all(lessThan(abs(1.0/TEXTURE_PIXEL_SIZE-vec2(2048.0)), vec2(.5)))) {
		vec2 prop=(UV*2048.0-vec2(10.0,1804.0))/vec2(520.0,112.0);
		if (all(greaterThanEqual(prop,vec2(0.0))) && all(lessThanEqual(prop,vec2(1.0)))) {
			// Horizontal +X in Spine is the top of the upright atlas tile.
			vec2 tile = (vec2(3.0,1.0)+vec2(prop.y,1.0-prop.x))*.25;
			tex = texture(silver_prop,tile);
		}
	}
	// Page 3 has its own painted views. Trace the hair silhouette with a
	// soft key light rather than sampling the main sheet's unrelated normals.
	if (all(lessThan(abs(1.0 / TEXTURE_PIXEL_SIZE - vec2(1254.0)), vec2(0.5)))) {
		tex.a *= smoothstep(0.06, 0.49, tex.a);
		if (quality_tier > 0 && tex.a > 0.004) {
			float edge = 1.0 - texture(TEXTURE, UV - vec2(9.0, 14.0) * TEXTURE_PIXEL_SIZE).a;
			float hair = smoothstep(0.01, 0.21, tex.b - tex.g);
			tex.rgb = brush_light(tex.rgb, vec3(0.50, 0.47, 0.55) * hair * (0.03 + edge * 0.16), tex.a);
		}
		tex.rgb = mix(tex.rgb, flash_color, clamp(impact_flash * 0.65, 0.0, 0.65));
	}
	vec4 albedo = tex * v_slot_color;

	if (albedo.a <= 0.004) {
		COLOR = vec4(0.0);
	} else if ((1.0 / max(TEXTURE_PIXEL_SIZE.x, 0.000001)) < 3000.0) {
		// Page-2 VFX/Props Atlas (2048x2048): pure color passthrough, ZERO Page-1 normal bleed!
		COLOR = albedo;
		// Secondary costume pages share the phase, but the 2048 prop/VFX
		// page must keep its original pure passthrough.
		vec2 sheet = 1.0/TEXTURE_PIXEL_SIZE;
		if (quality_tier > 0 && max(wraith_phase,max(intangible_phase,shadowmeld_phase)) > 0.0
			&& !all(lessThan(abs(sheet-vec2(2048.)),vec2(.5)))) {
			float edge = 1.0 - min(texture(TEXTURE,UV+vec2(4.,0.)*TEXTURE_PIXEL_SIZE).a,texture(TEXTURE,UV-vec2(4.,0.)*TEXTURE_PIXEL_SIZE).a);
			COLOR = costume_phase(albedo,UV,sheet,edge);
		}
	} else if (quality_tier <= 0) {
		vec3 low_rgb = mix(albedo.rgb, flash_color, clamp(impact_flash * 0.65, 0.0, 0.65));
		COLOR = vec4(low_rgb, albedo.a);
	} else {
		// Decode 1:1 tangent-space normal from [0,1] -> [-1,1] (X right, Y down, Z out)
		vec3 n_raw = texture(normal_atlas, UV).rgb * 2.0 - 1.0;
		vec3 n = normalize(vec3(n_raw.x, n_raw.y, max(n_raw.z, 0.06)));

		vec3 L = normalize(light_dir);
		vec2 L_xy = normalize(L.xy + vec2(0.00001, 0.0));

		float xy_len = length(n.xy);
		float edge_tilt = smoothstep(0.14, 0.62, xy_len);
		vec2 n_xy_dir = n.xy / max(xy_len, 0.001);

		float dir_align = max(dot(n_xy_dir, L_xy), 0.0);
		float dir_rim = edge_tilt * pow(dir_align, rim_sharpness);

		float cel_band = smoothstep(cel_step_low, cel_step_high, dir_rim);
		float soft_glow = dir_rim * 0.55;
		float rim_mask = clamp(cel_band * 0.92 + soft_glow, 0.0, 1.0);

		// Optional prismatic iridescence wave when rim_prismatic_overdrive is active (Tier 2)
		vec3 active_rim_col = rim_color;
		vec3 active_bounce_col = bounce_color;
		if (quality_tier >= 2 && prismatic_overdrive > 0.005) {
			float wave_t = (-v_local_y / 820.0) * 0.65 + (prismatic_phase / 6.283185) + atan(n.y, n.x) * 0.08;
			vec3 spec_a = prismatic_spectrum(wave_t);
			vec3 spec_b = prismatic_spectrum(wave_t + 0.42);
			active_rim_col = mix(rim_color, spec_a, prismatic_overdrive);
			active_bounce_col = mix(bounce_color, spec_b, prismatic_overdrive);
		}

		// Preserve dark #422B5A anime lineart crisply
		float lum = dot(albedo.rgb, vec3(0.299, 0.587, 0.114));
		float ink_protect = smoothstep(0.10, 0.30, lum);
		float final_rim = rim_mask * mix(0.42, 1.0, ink_protect) * rim_intensity;
		vec3 rim_add = active_rim_col * (final_rim * mix(0.95, 0.52, lum));

		vec3 out_rgb;
		if (quality_tier == 1) {
			out_rgb = brush_light(albedo.rgb, rim_add * 0.32, albedo.a);
		} else {
			// High tier: opposite-side atmospheric bounce + subtle scatter + shadow-side depth contrast
			float opp_align = max(dot(n_xy_dir, -L_xy), 0.0);
			float bounce_mask = edge_tilt * pow(opp_align, 1.6) * bounce_intensity * smoothstep(0.01, 0.18, rim_intensity);
			float half_lit = smoothstep(0.10, 0.85, max(dot(n, L), 0.0)) * smoothstep(0.06, 0.35, xy_len);
			float scatter = half_lit * 0.22 * rim_intensity * ink_protect;
			float shadow_dip = 1.0 - (0.053 * smoothstep(0.02, 0.55, rim_intensity) * (1.0 - max(dot(n, L), 0.0)));

			vec3 lit = albedo.rgb * shadow_dip;
			vec3 scatter_add = active_rim_col * (scatter * mix(0.85, 0.35, lum));
			vec3 bounce_add = active_bounce_col * (bounce_mask * mix(0.85, 0.35, lum));
			out_rgb = brush_light(lit, rim_add*0.30 + scatter_add*0.22 + bounce_add*0.25, albedo.a);
		}

		// Light stays inside the costume atlas. Keep the face and ink unlit.
		if (cue_power > 0.001) {
			float pulse = 1.0 - smoothstep(18.0, 166.0, distance(v_cue_pos, cue_center));
			float clear_face = smoothstep(80.0, 117.0, distance(v_cue_pos, cue_face));
			float fabric = (0.18 + 0.45 * edge_tilt) * ink_protect * (1.0 - 0.68 * lum);
			out_rgb += (vec3(1.0)-out_rgb) * cue_light * (0.50 * cue_power * clear_face * pulse * fabric);
		}

		// Clean impact flash strictly clipped to opaque character pixels
		out_rgb = mix(out_rgb, flash_color, clamp(impact_flash * 0.72, 0.0, 0.72));
		COLOR = vec4(clamp(out_rgb, 0.0, 1.0), albedo.a);
		if (max(wraith_phase,max(intangible_phase,shadowmeld_phase)) > 0.0) {
			float edge = 1.0 - min(texture(TEXTURE,UV+vec2(4.,0.)*TEXTURE_PIXEL_SIZE).a,texture(TEXTURE,UV-vec2(4.,0.)*TEXTURE_PIXEL_SIZE).a);
			COLOR = costume_phase(vec4(clamp(out_rgb,0.0,1.0),albedo.a), UV, 1.0/TEXTURE_PIXEL_SIZE, max(rim_mask,edge));
		}
	}
}
