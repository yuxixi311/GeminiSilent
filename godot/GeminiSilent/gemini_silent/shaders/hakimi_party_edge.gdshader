shader_type canvas_item;
uniform vec2 bounds;
uniform vec2 center;
varying float offset;
void vertex(){
	offset=((MODEL_MATRIX * vec4(VERTEX,0.,1.)).x-center.x)*center.y;
}
void fragment(){
	COLOR.a*=smoothstep(bounds.x,bounds.x+42.,offset)*(1.-smoothstep(bounds.y-42.,bounds.y,offset));
}
