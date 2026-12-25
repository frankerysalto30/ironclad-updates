shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// Lackierter Stahl: Farbe + Rost + Kantenabrieb, Koordinaten im Objektraum
uniform sampler2D tex_d : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tex_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tex_arm : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rust_d : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rust_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform vec3 paint : source_color = vec3(0.4,0.08,0.05);
uniform float seed = 0.0;
uniform float rust = 0.5;
uniform float height = 2.6;
uniform float snow = 0.0;
uniform vec3 snow_c : source_color = vec3(0.86, 0.90, 0.96);
varying vec3 lp; varying vec3 ln; varying float up;
void vertex(){ lp = VERTEX; ln = NORMAL; up = normalize(mat3(MODEL_MATRIX) * NORMAL).y; }
void fragment(){
	vec3 an = abs(normalize(ln));
	vec2 uv = (an.y>an.x && an.y>an.z) ? lp.xz : (an.x>an.z ? lp.zy : lp.xy);
	uv.y = -uv.y;
	vec2 u = uv*0.45+seed;
	vec3 base = texture(tex_d,u).rgb; float l = dot(base,vec3(0.33));
	vec3 arm = texture(tex_arm,u).rgb;
	float n1 = texture(noise_tex, uv*0.05+seed).r; float n2 = texture(noise_tex, uv*0.31+seed*1.7).r; float n3 = texture(noise_tex, uv*1.3+seed).r;
	float st = texture(noise_tex, vec2(uv.x*0.8+seed, uv.y*0.03)).r;
	vec3 c = paint * mix(0.62,1.28,n1) * mix(0.8,1.15,clamp(l*4.0,0.0,1.0));
	c = mix(c, vec3(dot(c,vec3(0.33)))*1.15, 0.22*n2);
	float h = clamp(lp.y/height,0.0,1.0);
	float rs = n2*0.5+n3*0.3+st*0.35 + COLOR.r*0.13 + (1.0-smoothstep(0.0,0.16,h))*0.16 + smoothstep(0.92,1.0,h)*0.08 + step(0.6,an.y)*0.05;
	float t = mix(0.93,0.78,rust);
	float rr = smoothstep(t, t+0.055, rs);
	float stain = smoothstep(t-0.12, t, rs);
	vec3 rc = texture(rust_d,u*1.4).rgb; rc = mix(vec3(dot(rc,vec3(0.33))),rc,0.6)*vec3(0.55,0.36,0.25);
	c = mix(c, c*vec3(0.62,0.45,0.34), stain*0.75);
	c = mix(c, rc, rr);
	float sc = COLOR.r*smoothstep(0.55,0.70,n3*0.7+n2*0.3)*(1.0-rr)*0.6; c = mix(c, vec3(0.20,0.185,0.17), sc*0.7);
	// Schmutz in den Sicken, ausgebleichte Oberkante, Spritzwasser unten
	c *= 1.0 - (1.0-smoothstep(0.0,0.22,h))*0.35*(0.6+n2*0.6); c = mix(c, c*1.18+0.012, smoothstep(0.55,1.0,h)*0.35);
	ALBEDO = c; METALLIC = mix(0.0, 0.35, rr)+sc*0.6; ROUGHNESS = clamp(mix(mix(0.36,0.58,n2), 0.9, rr), 0.05, 1.0);
	NORMAL_MAP = mix(texture(tex_n,u).rgb, texture(rust_n,u*1.4).rgb, rr); NORMAL_MAP_DEPTH = mix(0.5,1.1,rr);
	if (snow > 0.0) { float cv = snow * smoothstep(0.25, 0.6, up * 0.8 + (n2 - 0.5) * 0.7); ALBEDO = mix(ALBEDO, snow_c * mix(0.88, 1.05, n3), cv); ROUGHNESS = mix(ROUGHNESS, 0.75, cv); METALLIC *= 1.0 - cv; NORMAL_MAP_DEPTH *= 1.0 - cv * 0.5; }
	AO = mix(1.0,arm.r,0.5);
}
