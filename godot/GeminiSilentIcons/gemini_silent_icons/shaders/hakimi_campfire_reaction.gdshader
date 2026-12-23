shader_type canvas_item;
render_mode blend_mix;

// Authored character pixels stay put; no UV warp changes the hand or foot lock.
uniform float u_time = 0.0;
uniform vec3 u_fire_color = vec3(1.0, 0.66, 0.30);
uniform float u_light_strength : hint_range(0.0, 1.0) = 1.0;
uniform float flash : hint_range(0.0, 1.0) = 0.0;
// Optional scene exclusion is used on props/echo only, never on body ink.
uniform float u_mask_enabled=0.0;
uniform int u_exclude_count=0;
uniform vec4 u_exclude[13];
uniform float u_exclude_feather=12.0;
uniform vec4 u_own_face;
varying vec2 v_world;
varying vec4 v_modulate;

float exclusions(){
	float keep=1.0;
	for(int i=0;i<13;i++){
		if(i>=u_exclude_count) break;
		vec4 rect=u_exclude[i];
		vec2 d=max(rect.xy-v_world,v_world-rect.zw);
		float gap=length(max(vec2(0.0),d))+min(max(d.x,d.y),0.0);
		keep=min(keep,smoothstep(u_exclude_feather*0.22,u_exclude_feather,gap));
	}
	return mix(1.0,keep,u_mask_enabled);
}

void vertex() {
	v_modulate = COLOR;
	v_world=(MODEL_MATRIX*vec4(VERTEX,0.0,1.0)).xy;
}

void fragment() {
	vec4 paint = texture(TEXTURE, UV);
	float flicker = 0.72 + 0.18*sin(u_time*5.3) + 0.10*sin(u_time*8.9+1.4);
	float cool = 1.0-smoothstep(0.10,0.44,UV.x);
	float lower = smoothstep(0.34,0.93,UV.y);
	// Clear natural skin and eyes survive the subtle cave shading.
	float face_light = (1.0-smoothstep(0.23,0.43,UV.y))
		*smoothstep(0.24,0.40,UV.x)*(1.0-smoothstep(0.65,0.80,UV.x));
	float shade = mix(1.0,0.38,face_light)*u_light_strength;
	vec3 color = paint.rgb*(vec3(1.0)-cool*shade*vec3(0.105,0.092,0.045));
	float warm = smoothstep(0.45,0.95,UV.x)*shade*flicker;
	float rim = max(0.0,paint.a-texture(TEXTURE,clamp(UV+vec2(3.0*TEXTURE_PIXEL_SIZE.x,0.0),vec2(0.0),vec2(1.0))).a);
	color += u_fire_color * warm * ((0.060+0.105*lower)*(vec3(0.45)+0.55*paint.rgb)+0.24*rim);
	color = mix(clamp(color,0.0,1.0),vec3(1.0,0.96,0.90),flash);
	COLOR = vec4(color,paint.a*exclusions())*v_modulate;
}
