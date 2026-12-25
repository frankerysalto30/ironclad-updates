shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// Welt-Material: projiziert PBR-Texturen über die dominante Achse, mit Makrovariation, Nässe, Schmutz und Kantenabrieb
uniform sampler2D tex_d : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tex_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tex_arm : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform float scale = 0.5;
uniform vec3 tint : source_color = vec3(1.0);
uniform float tint_mix = 0.0; // 1 = Farbe ersetzt Textur-Farbton
uniform float wet = 0.0;      // Pfützen auf Böden
uniform float damp = 0.0;     // Feuchte am Wandfuß
uniform float grime = 0.4;
uniform float rough_mul = 1.0;
uniform float metal_mul = 1.0;
uniform float normal_k = 1.0;
uniform float edge = 0.4;
uniform float ground_y = 0.0;
uniform vec2 panel = vec2(0.0);   // Schalungsfugen in Metern
uniform float ties = 0.0;         // Ankerlöcher im Beton
uniform float yard = 0.0;         // Reifenspuren und Ölflecken
uniform float snow = 0.0;         // Auflage auf waagerechten Flächen: Schnee oder Sand
uniform vec3 snow_c : source_color = vec3(0.86, 0.90, 0.96);
uniform vec4 inner[8];             // überdachte Bereiche ohne Auflage: x0, z0, x1, z1
uniform float inner_h[8];
uniform int inner_n = 0;
uniform float rain = 0.0;          // Regen: alles nass, Ringe in den Pfützen
varying vec3 wp; varying vec3 wn;
void vertex(){ wp = (MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; wn = normalize(mat3(MODEL_MATRIX)*NORMAL); }
vec2 ripple(vec2 p, float t) {
	vec2 id = floor(p); vec2 f = fract(p) - 0.5; float h = fract(sin(dot(id, vec2(41.3, 289.1))) * 43758.5); float q = fract(t * (0.8 + h * 0.5) + h * 9.0);
	f -= (vec2(fract(h * 17.3), fract(h * 71.9)) - 0.5) * 0.5; float d = length(f); float r = q * 0.42; float w = sin((d - r) * 60.0) * exp(-abs(d - r) * 26.0) * (1.0 - q);
	return f / max(d, 0.01) * w;
}
void fragment(){
	vec3 n = normalize(wn); vec3 an = abs(n);
	vec2 uv; vec3 T; vec3 B;
	if (an.y > an.x && an.y > an.z) { uv = wp.xz; T = vec3(1,0,0); B = vec3(0,0,1); }
	else if (an.x > an.z) { uv = vec2(wp.z*sign(n.x)*-1.0, -wp.y); T = vec3(0,0,-sign(n.x)); B = vec3(0,-1,0); }
	else { uv = vec2(wp.x*sign(n.z), -wp.y); T = vec3(sign(n.z),0,0); B = vec3(0,-1,0); }
	vec2 u = uv*scale; float dist = length(VERTEX);
	vec4 m1 = texture(noise_tex, uv*0.021);
	vec4 m2 = texture(noise_tex, uv*0.13+0.37);
	vec3 c = texture(tex_d, u).rgb;
	vec3 arm = texture(tex_arm, u).rgb; float l0 = clamp(dot(c, vec3(0.8)), 0.0, 1.0);
	vec3 nt = texture(tex_n, u).xyz*2.0-1.0; nt.z = sqrt(max(0.0,1.0-dot(nt.xy,nt.xy)));
	// Feinstruktur aus der Nähe
	float near = 1.0 - smoothstep(1.5, 7.0, dist);
	if (near > 0.0) { vec2 ud = u * 5.3 + 0.17; nt.xy += (texture(tex_n, ud).xy * 2.0 - 1.0) * 0.55 * near; float ld = dot(texture(tex_d, ud).rgb, vec3(0.333)); c *= 1.0 + clamp((ld / max(l0 * 0.42, 0.04) - 1.0), -0.6, 0.6) * 0.38 * near; }
	// Kachelung brechen
	vec3 c2 = texture(tex_d, u*0.37+0.31).rgb; c = mix(c, c2, smoothstep(0.42,0.62,m1.r)*0.45);
	if (tint_mix > 0.0) { float l = dot(c, vec3(0.3,0.59,0.11)); c = mix(c, tint*l*3.0, tint_mix); } else c *= tint;
	c *= mix(0.72,1.22, m1.r) * mix(0.88,1.10,m2.r);
	float r = clamp(arm.g*rough_mul, 0.04, 1.0); float me = arm.b*metal_mul; float ao = arm.r;
	// Schmutzläufer
	float streak = texture(noise_tex, vec2(uv.x*0.55, uv.y*0.035)).r;
	float g = grime * smoothstep(0.45,0.68,streak) * step(an.y,0.6) * 0.55 + grime*0.6*(1.0-smoothstep(0.0,0.7,wp.y-ground_y+m2.r*0.4))*step(an.y,0.6);
	c = mix(c, c*vec3(0.42,0.37,0.32), clamp(g,0.0,0.85)); r = mix(r, 0.85, g*0.5);
	// Kanten
	float e = COLOR.r * edge * smoothstep(0.38,0.6,m2.r*0.5+texture(noise_tex,uv*0.9).r*0.5);
	c = mix(c, c*1.4+0.02, e);
	float nk = normal_k;
	if (panel.x > 0.0) {
		vec2 q = uv / panel; vec2 d = (0.5 - abs(fract(q) - 0.5)) * panel; float px = length(fwidth(uv)); float fd = min(d.x, d.y);
		float j = (1.0 - smoothstep(0.006, 0.012 + px, fd)) * (1.0 - smoothstep(0.02, 0.06, px)); float soft = 1.0 - smoothstep(0.0, 0.10, fd);
		float tone = fract(sin(dot(floor(q), vec2(12.9, 78.2))) * 43758.5); c *= mix(0.93, 1.05, tone) * (1.0 - soft * 0.12) * (1.0 - j * 0.6); r = mix(r, 0.95, j); ao *= 1.0 - j * 0.6;
		if (ties > 0.0 && an.y < 0.6) { vec2 t = (abs(fract(q) - 0.5) * panel) - (panel * 0.5 - vec2(0.45, 0.35)); float h = 1.0 - smoothstep(0.016, 0.022 + px, length(t)); c *= 1.0 - h * 0.65; ao *= 1.0 - h * 0.5; }
	}
	if (yard > 0.0 && an.y > 0.6) {
		float lane = uv.x + (texture(noise_tex, vec2(0.3, uv.y * 0.012)).r - 0.5) * 9.0; float tr = abs(abs(mod(lane + 2.2, 7.4) - 3.7) - 0.85);
		float mark = (1.0 - smoothstep(0.08, 0.20, tr)) * smoothstep(0.44, 0.60, texture(noise_tex, uv * vec2(0.09, 0.03) + 0.2).r); c *= 1.0 - mark * 0.38; r = mix(r, r * 0.86, mark);
		float oil = smoothstep(0.63, 0.70, texture(noise_tex, uv * 0.071 + 0.81).r * 0.75 + m2.r * 0.25); c *= 1.0 - oil * 0.55; r = mix(r, 0.30, oil * 0.8);
	}
	if (damp > 0.0) { float d = damp*(1.0-smoothstep(0.1,1.1,wp.y-ground_y+(m2.r-0.5)*1.4)); c *= mix(1.0,0.55,d); r = mix(r, r*0.45, d); }
	if (wet > 0.0 && an.y > 0.6) {
		// Feuchte Zone mit weichem Rand, Wasser nur in den Senken
		float pn = m1.r*0.66 + m2.r*0.34 + (texture(noise_tex, uv*0.9).r-0.5)*0.05 + (0.5-l0)*0.10;
		float lim = 0.70 - wet*0.075;
		float dm = smoothstep(lim-0.13, lim, pn);
		float pd = smoothstep(lim, lim+0.035, pn);
		c *= mix(1.0,0.46,dm); r = mix(r, r*0.55, dm);
		c = mix(c, c*0.62+vec3(0.004,0.0045,0.004), pd); r = mix(r, 0.045, pd); nk *= 1.0-pd*0.96; ao = mix(ao,1.0,pd); me *= 1.0-pd;
	}
	if (rain > 0.0) {
		float up = smoothstep(0.5, 0.9, n.y); c *= mix(1.0, 0.62, rain * (0.45 + 0.55 * up)); r = mix(r, r * 0.42, rain * (0.55 + 0.45 * up));
		if (up > 0.0 && dist < 16.0) { float fade = (1.0 - smoothstep(6.0, 16.0, dist)) * rain * up; vec2 rp = ripple(wp.xz * 3.1, TIME) + ripple(wp.xz * 4.7 + 5.3, TIME * 1.13) + ripple(wp.xz * 7.3 + 2.1, TIME * 0.9) * 0.7; nt.xy += rp * fade * (r < 0.12 ? 0.55 : 0.30); nk = max(nk, 0.55 * fade); }
	}
	float sk = snow; for (int i = 0; i < inner_n; i++) { if (wp.x > inner[i].x && wp.x < inner[i].z && wp.z > inner[i].y && wp.z < inner[i].w && wp.y < inner_h[i]) sk = 0.0; }
	if (sk > 0.0) {
		float up = n.y + (nt.y + nt.x) * 0.10; float cover = smoothstep(0.30, 0.62, up * 0.72 + (m2.r - 0.5) * 0.9 + (m1.r - 0.5) * 0.7 + (sk - 0.6) * 0.9) * smoothstep(0.12, 0.45, n.y);
		vec3 sc = snow_c * mix(0.86, 1.06, m2.r) * mix(0.93, 1.05, l0); c = mix(c, sc, cover); r = mix(r, 0.72, cover); me *= 1.0 - cover; ao = mix(ao, 1.0, cover * 0.7); nk *= mix(1.0, 0.55, cover);
	}
	ALBEDO = c; ROUGHNESS = r; METALLIC = me; AO = ao; AO_LIGHT_AFFECT = 0.3; SPECULAR = 0.5;
	vec3 wnn = normalize(n + (T*nt.x + -B*nt.y)*nk);
	NORMAL = normalize((VIEW_MATRIX*vec4(wnn,0.0)).xyz);
}
