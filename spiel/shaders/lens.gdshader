shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, specular_schlick_ggx;
uniform bool fp = false;
uniform float fov = 55.0;
void vertex(){
	if (fp) {
		float f = 1.0 / tan(radians(fov) * 0.5);
		float asp = PROJECTION_MATRIX[1][1] / PROJECTION_MATRIX[0][0];
		PROJECTION_MATRIX[1][1] = sign(PROJECTION_MATRIX[1][1]) * f;
		PROJECTION_MATRIX[0][0] = f / abs(asp);
		Z_CLIP_SCALE = 0.15;
	}
}
void fragment(){
	float fr = pow(1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), 3.0);
	ALBEDO = mix(vec3(0.02,0.05,0.07), vec3(0.25,0.12,0.30), fr);
	ROUGHNESS = 0.03; METALLIC = 0.2; SPECULAR = 0.9;
	ALPHA = 0.10 + fr * 0.55;
}
