shader_type canvas_item;
render_mode blend_add;

// Keep Spine's original color and timings. Only card_shiv has these two
// additive attachments, both on the 2048 square effects page.
void fragment() {
	if (all(lessThan(abs(1.0/TEXTURE_PIXEL_SIZE-vec2(2048.0)),vec2(.5)))) {
		vec2 point = UV * 2048.0;
		vec2 ring = (point-vec2(1350.,1080.))/170.;
		vec2 slip = (point-vec2(1248.,1634.))/vec2(240.,64.);
		if (all(lessThanEqual(abs(ring),vec2(1.)))) {
			// Split the sonic wave into an upper bow and shorter returning curl.
			// Their tapers ride the three animated ellipses in the original rig.
			float rise = -ring.y-.42*ring.x;
			float tail = ring.y+.49*ring.x;
			float bow = smoothstep(.15,.81,rise);
			float curl = smoothstep(.32,.89,tail);
			float edge = length(ring);
			float thin = 1.-smoothstep(.015,.126,abs(edge-.812+.064*ring.x));
			float pigment = mix(.23,.92,thin);
			COLOR.a *= (.62*bow+.45*curl)*pigment*1.12;
			COLOR.rgb *= mix(vec3(.77,.68,.98),vec3(.98,.86,.71),bow);
		} else if (all(lessThanEqual(abs(slip),vec2(1.)))) {
			// Preserve the long wake but leave a clear channel for the blade.
			float lip = smoothstep(.01,.31,abs(slip.y));
			float front = smoothstep(-.34,.87,slip.x);
			COLOR.a *= (.72-.52*front)*(.55+.45*lip);
			COLOR.rgb *= vec3(.89,.83,.98);
		}
	}
}
