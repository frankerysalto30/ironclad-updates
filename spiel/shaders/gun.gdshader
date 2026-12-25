shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// Waffen-Shader: Kantenabrieb (COLOR.r), gebackene AO (COLOR.g), prozedurale Oberflächen, Tarnmuster
uniform vec3 base : source_color = vec3(0.05);
uniform float metal = 0.0;
uniform float rough = 0.5;
uniform vec3 edge_col : source_color = vec3(0.45);
uniform float wear = 0.6;
uniform int kind = 0; // 0 Polymer, 1 Metall, 2 Holz, 3 Glas
uniform int camo = 0;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform sampler2D detail_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform bool fp = false;
uniform float fov = 55.0;
varying vec3 lp;
varying vec3 ln;
void vertex(){
	lp = VERTEX; ln = NORMAL;
	if (fp) {
		float f = 1.0 / tan(radians(fov) * 0.5);
		float asp = PROJECTION_MATRIX[1][1] / PROJECTION_MATRIX[0][0];
		PROJECTION_MATRIX[1][1] = sign(PROJECTION_MATRIX[1][1]) * f;
		PROJECTION_MATRIX[0][0] = f / abs(asp);
		Z_CLIP_SCALE = 0.15;
	}
}
vec4 tri(sampler2D t, vec3 p, vec3 w){ return texture(t,p.zy)*w.x + texture(t,p.xz)*w.y + texture(t,p.xy)*w.z; }
void fragment(){
	vec3 w = pow(abs(normalize(ln)), vec3(4.0)); w /= (w.x+w.y+w.z);
	vec4 n1 = tri(noise_tex, lp*3.0, w);
	vec4 n2 = tri(noise_tex, lp*14.0, w);
	float scratch = texture(noise_tex, vec2(lp.z*1.2+lp.y*2.0, lp.y*26.0+lp.x*22.0+lp.z*4.0)).r;
	vec3 c = base * (fp ? vec3(1.40, 1.10, 0.66) : vec3(1.08, 1.0, 0.92)); float r = rough; float m = metal;
	if (camo > 0 && kind != 3) {
		float a = tri(noise_tex, lp*vec3(2.2,2.2,1.3)+0.13, w).r;
		float b = tri(noise_tex, lp*vec3(3.4,3.4,2.0)+0.57, w).r;
		vec3 c1 = vec3(0.1); vec3 c2 = c1; vec3 c3 = c1; vec3 k; float cm = m * 0.15; float cr = max(r, 0.55);
		if (camo==1){ c1=vec3(0.30,0.22,0.13); c2=vec3(0.17,0.115,0.065); c3=vec3(0.42,0.33,0.21);}
		else if (camo==2){ c1=vec3(0.055,0.075,0.032); c2=vec3(0.022,0.022,0.016); c3=vec3(0.12,0.10,0.052);}
		else if (camo==3){ c1=vec3(0.12,0.13,0.14); c2=vec3(0.03,0.032,0.036); c3=vec3(0.32,0.33,0.34);}
		else if (camo==4){ c1=vec3(0.30,0.012,0.01); c2=vec3(0.012); c3=vec3(0.09,0.004,0.004);}
		else if (camo==5){ c1=vec3(0.95,0.60,0.18); c2=vec3(0.80,0.46,0.11); c3=vec3(1.0,0.72,0.30);}
		else if (camo==6){ c1=vec3(0.62,0.66,0.70); c2=vec3(0.36,0.41,0.46); c3=vec3(0.80,0.83,0.86);}
		k = mix(c1, c2, smoothstep(0.49,0.515,a)); k = mix(k, c3, smoothstep(0.56,0.58,b));
		if (camo==5){ cm = 1.0; cr = 0.24; }
		// Projektion von der Seite, oben und unten schließt sie an
		vec2 p = vec2(lp.z, abs(ln.y) > 0.75 ? lp.x + 0.31 : lp.y);
		if (camo==7 || camo==8){ // digital
			vec2 q = floor(p * 260.0) / 260.0; float d1 = texture(noise_tex, q*vec2(2.6,3.4)+0.21).r; float d2 = texture(noise_tex, q*vec2(4.2,5.0)+0.63).r;
			vec3 e0 = camo==7 ? vec3(0.13,0.15,0.09) : vec3(0.10,0.13,0.19); vec3 e1 = camo==7 ? vec3(0.045,0.055,0.03) : vec3(0.025,0.035,0.06); vec3 e2 = camo==7 ? vec3(0.27,0.26,0.17) : vec3(0.28,0.34,0.42);
			k = mix(e0, e1, step(0.505, d1)); k = mix(k, e2, step(0.565, d2));
		} else if (camo==9){ // Tiger
			float wv = sin(p.x*105.0 + p.y*38.0 + (texture(noise_tex, p*2.4).r-0.5)*26.0); float tp = 0.25 + texture(noise_tex, p*1.3+0.4).r*0.6;
			k = mix(vec3(0.72,0.27,0.03), vec3(0.012), smoothstep(tp-0.08, tp+0.02, wv)); cr = 0.42;
		} else if (camo==10){ // Karbon
			vec2 q = p * 190.0; vec2 id = floor(q); vec2 f = fract(q)-0.5; bool h = mod(id.x+id.y,2.0) < 1.0; float t = h ? f.x : f.y;
			k = vec3(0.018,0.019,0.021) * (h ? 1.0 : 2.4) * (1.0 - 1.4*t*t); cr = h ? 0.22 : 0.36; cm = 0.4;
		} else if (camo==11){ // Waben
			vec2 q = p * 62.0; vec2 s = vec2(1.0,1.732); vec2 h1 = mod(q, s) - s*0.5; vec2 h2 = mod(q + s*0.5, s) - s*0.5; vec2 g = dot(h1,h1) < dot(h2,h2) ? h1 : h2; vec2 cid = q - g; g = abs(g);
			float ed = max(dot(g, vec2(0.5,0.866)), g.x); float rn = fract(sin(dot(floor(cid*3.0), vec2(12.98,78.23)))*43758.5);
			k = mix(mix(vec3(0.03,0.034,0.04), vec3(0.09,0.10,0.115), rn), vec3(0.0,0.28,0.40), smoothstep(0.44,0.475,ed)); cr = mix(0.30,0.55,rn); cm = 0.5; EMISSION = vec3(0.0,0.55,0.9) * smoothstep(0.455,0.48,ed) * 0.9;
		} else if (camo==12){ // Damaststahl
			float v = texture(noise_tex, p*vec2(0.8,1.3)).r*9.0 + texture(noise_tex, p*3.0).r*1.0; float l = 0.5 + 0.5*sin(v*8.0);
			k = mix(vec3(0.07,0.075,0.085), vec3(0.52,0.53,0.56), smoothstep(0.25,0.75,l)); cm = 1.0; cr = mix(0.42,0.22,l);
		} else if (camo==13){ // Magma
			float v = abs(texture(noise_tex, p*3.2 + vec2(TIME*0.004,0.0)).r - 0.5) + abs(texture(noise_tex, p*6.4 - vec2(0.0,TIME*0.006)).r - 0.5)*0.45; float g = 1.0 - smoothstep(0.0,0.045,v);
			k = mix(vec3(0.018,0.013,0.012), vec3(0.6,0.10,0.01), g); cr = 0.75; EMISSION = mix(vec3(1.0,0.10,0.01), vec3(1.0,0.55,0.12), g*g) * g * (2.6 + 0.8*sin(TIME*1.6));
		} else if (camo==14){ // Galaxie
			float n0 = texture(noise_tex, p*1.7+vec2(TIME*0.003,0.0)).r; float n3 = texture(noise_tex, p*3.1-vec2(0.0,TIME*0.002)).r;
			k = mix(vec3(0.008,0.006,0.03), vec3(0.13,0.015,0.24), smoothstep(0.42,0.68,n0)); k = mix(k, vec3(0.01,0.08,0.26), smoothstep(0.52,0.72,n3)*0.8);
			vec2 sc = p*330.0; vec2 si = floor(sc); float h = fract(sin(dot(si, vec2(127.1,311.7)))*43758.5); float st = step(0.975,h) * (1.0 - smoothstep(0.05,0.4,length(fract(sc)-0.5))) * (0.6+0.4*sin(TIME*2.0+h*90.0));
			cr = 0.20; cm = 0.3; EMISSION = k*0.7 + vec3(0.8,0.88,1.0)*st*3.0;
		} else if (camo==15){ // Rost
			float v = n1.r*0.6 + n2.r*0.5; k = mix(vec3(0.30,0.105,0.03), vec3(0.13,0.042,0.016), smoothstep(0.45,0.62,v)); k = mix(k, vec3(0.20,0.20,0.19), smoothstep(0.62,0.70,a)); cr = 0.88;
		} else if (camo==16){ // Drachenhaut
			vec2 q = p*vec2(84.0,96.0); q.x += mod(floor(q.y),2.0)*0.5; vec2 f = fract(q)-vec2(0.5,0.0); float d = length(f*vec2(1.0,0.86));
			k = mix(vec3(0.02,0.19,0.075), vec3(0.004,0.03,0.014), smoothstep(0.15,0.72,d)); k = mix(k, vec3(0.42,0.34,0.05), smoothstep(0.60,0.66,d)*(1.0-smoothstep(0.68,0.74,d))); cr = mix(0.2,0.5,d); cm = 0.6;
		} else if (camo==17){ // Höhenlinien
			float v = textureLod(noise_tex, p*0.55, 3.0).r*26.0; float f = abs(fract(v)-0.5); k = mix(vec3(0.05,0.075,0.085), vec3(0.85,0.50,0.12), 1.0 - smoothstep(0.05,0.10,f)); cr = 0.5;
		} else if (camo==18){ // Neon
			float v = sin(p.x*120.0 - p.y*120.0); float w2 = smoothstep(0.86,0.95,v); k = mix(vec3(0.016,0.014,0.022), vec3(0.75,0.02,0.42), w2); cr = 0.35; EMISSION = vec3(1.0,0.04,0.55)*w2*2.0;
		} else if (camo==19){ // Diamant
			vec2 q = p*105.0; q = vec2(q.x+q.y, q.x-q.y); vec2 id = floor(q); float h = fract(sin(dot(id, vec2(41.3,289.1)))*43758.5); float tw = 0.5+0.5*sin(TIME*1.3+h*40.0+dot(VIEW,ln)*9.0);
			k = mix(vec3(0.34,0.52,0.64), vec3(0.88,0.95,1.0), h); cr = 0.06 + 0.12*h; cm = 1.0; EMISSION = vec3(0.6,0.85,1.0)*pow(tw,8.0)*0.35;
		}
		if (cm > 0.9 || camo >= 9) { c = k; m = cm; r = cr; } else { c = mix(c, k, 0.94); m = cm; r = cr; }
	}
	if (kind==2 && camo==0) {
		float g = texture(noise_tex, vec2(lp.z*0.7, lp.y*9.0+lp.x*7.0)).r;
		float g2 = texture(noise_tex, vec2(lp.z*1.8, lp.y*34.0+lp.x*30.0)).r;
		c *= mix(0.45, 1.35, smoothstep(0.3,0.7,g)) * mix(0.75,1.12,g2); r = mix(0.32,0.55,g2);
	}
	// Gebürstetes, brüniertes Metall mit Griffspuren; Polymer mit feiner Narbung
	float brush = texture(noise_tex, vec2(lp.z*2.2, (lp.y+lp.x)*150.0)).r;
	float smudge = smoothstep(0.50, 0.66, tri(noise_tex, lp*6.5+0.7, w).r);
	if (kind==1) { r = clamp(r + (brush-0.5)*0.22 + (n2.r-0.5)*0.10 - smudge*0.07, 0.14, 0.9); c *= mix(0.88, 1.10, brush); }
	if (kind==0) { r = clamp(r + 0.10 + (n2.r-0.5)*0.12 - smudge*0.12, 0.28, 0.95); c *= mix(0.92, 1.12, n2.r); }
	// Genarbter Kunststoff: feines Punktraster, das mit der Entfernung ausblendet
	float grip = 0.0;
	if (kind==0 && fp) {
		vec2 q = vec2(lp.z, abs(ln.y) > 0.75 ? lp.x : lp.y) * 430.0; q.x += mod(floor(q.y), 2.0) * 0.5;
		float px = max(length(fwidth(q)), 0.001); grip = (1.0 - smoothstep(0.16, 0.40, length(fract(q) - 0.5))) * (1.0 - smoothstep(0.35, 0.8, px)) * smoothstep(0.46, 0.52, tri(noise_tex, lp*1.7+0.2, w).r + 0.03);
		c *= 1.0 + grip * 0.55; r = clamp(r + 0.10 - grip * 0.22, 0.25, 0.95);
	}
	// Große, weiche Tonunterschiede: Griffspuren und matte Stellen
	c *= mix(0.80, 1.28, smoothstep(0.38, 0.64, n1.r));
	// Abrieb an Kanten + feine Kratzer
	vec4 n3 = tri(noise_tex, lp*42.0+0.3, w);
	float e = smoothstep(0.45, 0.95, COLOR.r) * smoothstep(0.50, 0.66, n2.r*0.55+n3.r*0.25+n1.r*0.25) * wear * 0.75;
	float s = smoothstep(0.70,0.80, scratch) * smoothstep(0.54,0.7,n1.r) * 0.16 * wear;
	float ww = clamp(e + s, 0.0, 1.0);
	c = mix(c, edge_col, ww); m = mix(m, kind==1 ? 1.0 : 0.25*float(camo==0)+0.35, ww*0.9); r = mix(r, 0.33, ww*0.8);
	// Staub in Vertiefungen
	float ao = COLOR.g;
	float dust = (1.0-ao) * smoothstep(0.35,0.7,n2.r) * 0.22;
	c = mix(c, vec3(0.16,0.14,0.115), dust); r = mix(r, 0.9, dust);
	ALBEDO = c * mix(0.45,1.0,ao);
	METALLIC = fp ? m * 0.72 : m; ROUGHNESS = r; SPECULAR = fp ? 0.24 : 0.5;
	// In der Ego-Ansicht weniger blaues Himmelslicht, dafür das eigene neutrale Fülllicht
	AO = fp ? ao * 0.55 : ao; AO_LIGHT_AFFECT = 0.5;
	// Mikrostruktur
	float amp = kind==0 ? 0.30 : (kind==1 ? 0.05 : 0.08);
	float near = 1.0 - smoothstep(0.8, 2.5, length(VERTEX));
	vec3 dn = tri(noise_tex, lp*95.0, w).rgb - tri(noise_tex, lp*95.0+vec3(0.006), w).rgb;
	NORMAL = normalize(NORMAL + dn * amp * 2.0 * near);
	// Dünner Ölfilm auf Metall: klare, weiche Glanzkante
	if (kind==1) { CLEARCOAT = (fp ? 0.16 : 0.35) * (1.0 - ww); CLEARCOAT_ROUGHNESS = 0.32; }
}
