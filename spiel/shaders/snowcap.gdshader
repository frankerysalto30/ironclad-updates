shader_type spatial;
render_mode blend_mix, depth_draw_never, diffuse_burley;
// Schneehaube auf Requisiten: deckt alles, was nach oben zeigt
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform vec3 snow_c : source_color = vec3(0.86, 0.90, 0.96);
varying vec3 wp; varying vec3 wn;
void vertex(){ wp = (MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; wn = normalize(mat3(MODEL_MATRIX)*NORMAL); VERTEX += NORMAL * 0.004; }
void fragment(){
	float a = texture(noise_tex, wp.xz*0.35).r; float b = texture(noise_tex, wp.xz*1.7+wp.y*0.3).r;
	float k = smoothstep(0.42, 0.72, normalize(wn).y*0.85 + (a-0.5)*0.6 + (b-0.5)*0.5);
	ALBEDO = snow_c*mix(0.88,1.05,b); ROUGHNESS = 0.72; ALPHA = k;
}
