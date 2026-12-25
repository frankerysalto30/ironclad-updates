shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// Kurzer Lichtblitz am Einschlag
uniform vec3 color : source_color = vec3(1.0,0.72,0.40);
uniform float power = 5.0;
varying float age;
void vertex(){
	age = INSTANCE_CUSTOM.y; float s = length(MODEL_MATRIX[0].xyz);
	vec4 p = VIEW_MATRIX*vec4(MODEL_MATRIX[3].xyz,1.0); p.xyz += vec3(VERTEX.xy*s,0.06); POSITION = PROJECTION_MATRIX*p;
}
void fragment(){
	vec2 p = UV*2.0-1.0; float r = length(p); float an = atan(p.y,p.x);
	float ray = pow(max(0.0,1.0-r*(1.6-0.7*pow(abs(sin(an*2.5+1.0)),12.0))),2.5);
	float a = (pow(max(0.0,1.0-r),3.0) + ray*0.6)*(1.0-age);
	ALBEDO = color*power*a; ALPHA = clamp(a,0.0,1.0);
}
