shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, diffuse_lambert_wrap, specular_disabled, shadows_disabled;
// Rauch/Staub/Feuer: Rauschen wird über die Lebenszeit aufgelöst
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;
uniform vec4 color : source_color = vec4(0.5,0.48,0.45,1.0);
uniform float fire = 0.0;
uniform float alpha_mul = 1.0;
varying float age; varying float rnd; varying vec3 vp;
void vertex(){
	age = INSTANCE_CUSTOM.y; rnd = fract(float(INSTANCE_ID)*0.61803);
	float s = length(MODEL_MATRIX[0].xyz);
	float a = rnd*6.283 + age*(rnd-0.5)*1.4;
	mat2 r = mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)));
	vec3 v = vec3(r*VERTEX.xy*s, 0.0);
	vec4 p = VIEW_MATRIX*vec4(MODEL_MATRIX[3].xyz,1.0);
	p.xyz += v; vp = p.xyz;
	POSITION = PROJECTION_MATRIX*p; VERTEX = p.xyz;
	NORMAL = vec3(0,0,1);
}
void fragment(){
	vec2 p = UV*2.0-1.0; float d = length(p);
	float n = texture(noise_tex, UV*0.32+rnd*7.0+vec2(0.0,age*0.05)).r*0.65 + texture(noise_tex, UV*0.9+rnd*3.0).r*0.35;
	float body = smoothstep(1.0,0.15,d + (n-0.5)*1.5);
	float a = body * smoothstep(0.0,0.06,age) * pow(1.0-age, 1.4) * color.a * alpha_mul;
	float z = texture(depth_tex, SCREEN_UV).r; vec4 q = INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.0-1.0,z,1.0); float sd = -q.z/q.w;
	a *= clamp((sd + vp.z)*2.2, 0.0, 1.0) * smoothstep(0.15,0.8,-vp.z);
	vec3 c = color.rgb*COLOR.rgb*mix(0.65,1.15,n);
	ALBEDO = c; 
	if (fire > 0.0) {
		float h = clamp((1.0-age*2.6) + (n-0.5)*1.8 - d*0.4, 0.0, 1.0)*step(age,0.6);
		EMISSION = (vec3(1.0,0.25,0.03)*h*6.0 + vec3(1.0,0.75,0.35)*pow(h,3.0)*16.0)*fire;
		ALBEDO = mix(c*0.35, c, age);
	}
	NORMAL = normalize(vec3(p*0.7 + (n-0.5), 0.8));
	ALPHA = clamp(a,0.0,1.0);
}
