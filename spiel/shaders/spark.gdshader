shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// Funken: dünner Glutfaden entlang der Flugrichtung, kühlt über die Lebenszeit ab
uniform float width = 0.005;
uniform float len = 0.16;
uniform float power = 1.0;
uniform vec4 tint = vec4(0.0);
varying float age; varying float dim; varying float rnd;
void vertex(){
	age = INSTANCE_CUSTOM.y; rnd = fract(float(INSTANCE_ID)*0.61803);
	vec3 o = MODEL_MATRIX[3].xyz; vec3 ax = normalize(MODEL_MATRIX[1].xyz + vec3(0.0,0.00001,0.0)); vec3 cd = CAMERA_POSITION_WORLD - o; float dist = length(cd);
	vec3 side = normalize(cross(ax, cd) + vec3(0.00001,0.0,0.0));
	float w = max(width*mix(0.5,1.0,rnd), dist*0.0011); dim = clamp(width*mix(0.5,1.0,rnd)/w, 0.25, 1.0);
	float l = len*mix(0.35,1.0,fract(rnd*7.3))*pow(1.0-age,0.7);
	vec3 p = o + ax*VERTEX.y*l + side*VERTEX.x*w;
	VERTEX = (inverse(MODEL_MATRIX)*vec4(p,1.0)).xyz;
}
void fragment(){
	float x = 1.0-abs(UV.x*2.0-1.0); float y = smoothstep(0.0,0.75,1.0-UV.y)*smoothstep(0.0,0.08,UV.y);
	float t = clamp(1.0-age*1.15 + (rnd-0.5)*0.3, 0.0, 1.0);
	vec3 c = mix(vec3(0.75,0.10,0.01), mix(vec3(1.0,0.42,0.08), vec3(1.0,0.86,0.62), smoothstep(0.55,1.0,t)), smoothstep(0.0,0.5,t));
	float a = pow(x,1.5)*y*smoothstep(0.0,0.25,1.0-age)*dim*(0.75+0.25*sin(TIME*90.0+rnd*50.0));
	c = mix(c, tint.rgb*(0.5+t), tint.a);
	ALBEDO = c*mix(1.5,6.0,t)*power; ALPHA = clamp(a,0.0,1.0);
}
