shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform float fov = 55.0;
uniform bool fp = false;
uniform float seed = 0.0;
uniform float power = 1.0;
uniform bool front = false;
uniform sampler2D noise_tex : repeat_enable;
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
	float a;
	if (front) {
		vec2 p = UV*2.0-1.0; float r = length(p); float an = atan(p.y,p.x);
		float n = texture(noise_tex, vec2(an*0.32+seed, seed*3.7)).r;
		float star = 0.35 + 0.65*smoothstep(0.42,0.62,n);
		a = pow(max(0.0, 1.0 - r/star), 1.6)*1.4 + pow(max(0.0,1.0-r*2.2),2.0)*2.0;
	} else {
		float x = UV.x; float y = abs(UV.y*2.0-1.0);
		float n = texture(noise_tex, vec2(x*0.45 - seed*2.0, UV.y*0.5+seed)).r;
		float wd = mix(0.22, 0.62, smoothstep(0.0,0.35,x)) * (1.0-smoothstep(0.45,1.0,x));
		a = smoothstep(wd, wd*0.15, y + (n-0.5)*0.7*x) * (1.0-x*0.6);
	}
	vec3 c = mix(vec3(1.0,0.32,0.06), vec3(1.0,0.85,0.55), clamp(a*0.9,0.0,1.0));
	ALBEDO = c * a * 9.0 * power; ALPHA = clamp(a,0.0,1.0)*power;
}
