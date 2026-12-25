shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform sampler2D tex_d : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D tex_n : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D tex_r : filter_linear_mipmap_anisotropic;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform vec3 tint : source_color = vec3(1.0);
uniform bool fp = false;
uniform float fov = 55.0;
uniform int suit = 0;
uniform float suit_k = 1.0;   // Ausrüstung nimmt die Farbe schwächer an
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
	vec3 c = texture(tex_d, UV).rgb * tint;
	float r = texture(tex_r, UV).r;
	if (suit > 0) {
		vec3 a0; vec3 a1; vec3 a2; float sz = fp ? 1.6 : 2.6; vec2 q = UV * sz; bool dig = suit==4 || suit==7;
		if (suit==1){ a0=vec3(0.020,0.022,0.026); a1=vec3(0.012); a2=vec3(0.034,0.036,0.042);}
		else if (suit==2){ a0=vec3(0.36,0.26,0.15); a1=vec3(0.22,0.15,0.085); a2=vec3(0.48,0.38,0.25);}
		else if (suit==3){ a0=vec3(0.62,0.66,0.70); a1=vec3(0.36,0.41,0.46); a2=vec3(0.78,0.81,0.84);}
		else if (suit==4){ a0=vec3(0.10,0.13,0.055); a1=vec3(0.03,0.045,0.018); a2=vec3(0.20,0.20,0.10);}
		else if (suit==5){ a0=vec3(0.13,0.14,0.15); a1=vec3(0.045,0.048,0.052); a2=vec3(0.28,0.29,0.30);}
		else if (suit==6){ a0=vec3(0.24,0.012,0.010); a1=vec3(0.02,0.008,0.008); a2=vec3(0.09,0.006,0.006);}
		else if (suit==7){ a0=vec3(0.07,0.10,0.17); a1=vec3(0.02,0.03,0.06); a2=vec3(0.22,0.28,0.36);}
		else if (suit==8){ a0=vec3(0.045,0.040,0.034); a1=vec3(0.02,0.018,0.016); a2=vec3(0.62,0.38,0.10);}
		else { a0=vec3(0.58,0.21,0.02); a1=vec3(0.014); a2=a0;}
		if (dig) q = floor(q * 70.0) / 70.0;
		float n1 = texture(noise_tex, q).r; float n2 = texture(noise_tex, q*1.5+0.37).r; float e = dig ? 0.002 : 0.012;
		vec3 pt;
		if (suit==9) pt = mix(a0, a1, smoothstep(-0.1, 0.05, sin(q.y*95.0 + (n1-0.5)*30.0)));
		else { pt = mix(a0, a1, smoothstep(0.50-e,0.50+e,n1)); pt = mix(pt, a2, smoothstep(0.575-e,0.575+e,n2)); }
		float l = dot(c, vec3(0.3,0.59,0.11)); c = mix(c, pt * clamp(l * 3.8, 0.30, 1.35), suit_k);
	}
	vec3 n = texture(tex_n, UV).rgb;
	if (fp) { // feine Gewebestruktur aus nächster Nähe
		vec2 w = UV * 420.0;
		float wv = sin(w.x*6.283)*sin(w.y*6.283);
		c *= 0.93 + 0.09*wv + 0.10*(texture(noise_tex, UV*9.0).r-0.5);
		n.xy += vec2(cos(w.x*6.283), cos(w.y*6.283))*0.035;
	}
	else { // Stoffgewebe, Staub an den Beinen und Falten auch bei anderen Figuren
		float near = 1.0 - smoothstep(2.0, 7.0, -VERTEX.z); vec2 w = UV * 300.0;
		float cl = 1.0 - smoothstep(0.10, 0.22, abs(c.r - c.b) / max(c.r, 0.02) - 0.42); // Haut bleibt glatt
		if (near > 0.0) { n.xy += vec2(cos(w.x*6.283), cos(w.y*6.283))*0.03*near*cl; c *= 1.0 + 0.10*near*cl*(texture(noise_tex, UV*11.0).r-0.5)*2.0; }
		float cav = clamp(1.0 - length(n.xy*2.0-1.0)*0.55, 0.0, 1.0); c *= mix(0.72, 1.06, cav);
		r = clamp(mix(r, r*0.92+0.06, cl), 0.32, 1.0);
	}
	ALBEDO = c; ROUGHNESS = r; SPECULAR = 0.42;
	NORMAL_MAP = n; NORMAL_MAP_DEPTH = 1.35;
	RIM = 0.20; RIM_TINT = 0.6;
}
