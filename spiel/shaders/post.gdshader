shader_type canvas_item;
uniform sampler2D scr : hint_screen_texture, filter_linear, repeat_disable;
uniform float hurt = 0.0;   // Verletzung 0..1
uniform float dead = 0.0;
uniform float ca = 1.0;
uniform float gam = 1.0;
uniform float grain = 0.008;
uniform float sharp = 1.0;
uniform vec2 sun_uv = vec2(0.5);
uniform float sun_k = 0.0;   // Sonne im Bild
uniform float sun_vis = 0.0; // Sonne unverdeckt
uniform vec3 sun_col = vec3(1.0, 0.85, 0.65);
uniform float drops = 0.0;   // Regen auf der Linse
uniform int look = 0;        // Bildstil

float h1(vec2 p){ return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
// Tropfen: Versatz in xy, Deckung in z
vec3 drop_layer(vec2 uv, float n, float asp, float t){
	vec2 g = uv * vec2(n * asp, n); vec2 id = floor(g); float a = h1(id); float life = fract(t * (0.05 + a * 0.06) + a * 7.0);
	vec2 o = vec2(h1(id + 3.1), h1(id + 7.7)) * 0.6 + 0.2; o.y += life * life * 0.12; vec2 d = (fract(g) - o); d.x *= 1.15;
	float r = (0.05 + 0.13 * h1(id + 1.7)) * smoothstep(0.0, 0.06, life) * (1.0 - smoothstep(0.7, 1.0, life)); float on = step(h1(id + floor(t * (0.05 + a * 0.06) + a * 7.0)), 0.45 * drops);
	float m = on * smoothstep(r, r * 0.55, length(d)); return vec3(d / max(r, 0.01) * m, m);
}
void fragment(){
	vec2 uv = SCREEN_UV; vec2 c = uv - 0.5; float asp = SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x;
	if (look == 4) { vec2 q = c * vec2(1.0, 1.0 / asp); uv = 0.5 + c * (0.90 + dot(q, q) * 0.36); c = uv - 0.5; }
	float r2 = dot(c, c); float glint = 0.0;
	if (drops > 0.01) { vec3 d = drop_layer(uv, 7.0, asp, TIME) + drop_layer(uv + 0.37, 15.0, asp, TIME * 1.3); uv -= d.xy * 0.022; glint = d.z * clamp(-d.y - d.x * 0.4, 0.0, 1.0); }
	vec2 off = c * r2 * (0.0006 + hurt * 0.012 + (look == 4 ? 0.012 : 0.0)) * ca;
	vec3 col = vec3(texture(scr, uv + off).r, texture(scr, uv).g, texture(scr, uv - off).b);
	// leichte Nachschärfung
	vec2 p = SCREEN_PIXEL_SIZE;
	vec3 n = texture(scr, uv + vec2(p.x, 0)).rgb + texture(scr, uv - vec2(p.x, 0)).rgb + texture(scr, uv + vec2(0, p.y)).rgb + texture(scr, uv - vec2(0, p.y)).rgb;
	col += clamp((col - n * 0.25) * 0.26 * sharp, -0.03 * sharp, 0.03 * sharp); col += glint * 0.10;
	if (sun_k > 0.01) {
		// Lichtstrahlen: helle Stellen vom Sonnenstand aus nach außen ziehen
		vec2 st = (sun_uv - uv) / 14.0 * 0.85; float jit = h1(floor(FRAGCOORD.xy) + fract(TIME)); vec2 q = uv + st * jit; float s = 0.0; float w = 1.0;
		for (int i = 0; i < 14; i++) { vec3 t = texture(scr, clamp(q, vec2(0.001), vec2(0.999))).rgb; s += smoothstep(0.62, 1.0, dot(t, vec3(0.299, 0.587, 0.114))) * w; w *= 0.93; q += st; }
		vec2 a = (uv - sun_uv) * vec2(asp, 1.0); float d = length(a); vec3 sc = mix(vec3(1.0), sun_col, 0.75);
		vec3 ray = sc * s / 14.0 * 0.30 * (1.0 - smoothstep(0.1, 1.1, d));
		// Sonnenhof, waagerechter Streif und Linsenflecken
		vec3 fl = sc * (0.30 * exp(-d * 5.5) + 0.35 * exp(-d * 26.0) + 0.10 * exp(-abs(a.y) * 70.0) * exp(-abs(a.x) * 2.6));
		vec2 v = 0.5 - sun_uv;
		for (int i = 0; i < 4; i++) { float k = float(i); vec2 g = (uv - (sun_uv + v * (0.75 + k * 0.42))) * vec2(asp, 1.0); float rr = 0.028 + 0.030 * fract(k * 0.61 + 0.2); fl += mix(vec3(0.9, 0.5, 0.25), vec3(0.3, 0.6, 0.9), fract(k * 0.37)) * 0.035 * smoothstep(rr, rr * 0.82, length(g)); }
		ray = ray * sun_k * (0.35 + 0.65 * sun_vis) + fl * sun_k * sun_vis; col = 1.0 - (1.0 - min(col, vec3(1.0))) * (1.0 - min(ray, vec3(0.9)));
	}
	float l = dot(col, vec3(0.299, 0.587, 0.114));
	// kühle Schatten, warme Lichter
	if (look != 1) col = mix(col, col * mix(vec3(0.93, 1.0, 1.08), vec3(1.05, 1.0, 0.94), smoothstep(0.05, 0.75, l)), 0.7);
	float vig = 0.24;
	if (look == 2) { col = mix(vec3(l), col, 0.92); col = mix(col, col * mix(vec3(0.70, 1.02, 1.16), vec3(1.14, 1.0, 0.82), smoothstep(0.08, 0.60, l)), 0.85); col = mix(col, smoothstep(0.0, 1.0, col), 0.45); vig = 0.40; }
	else if (look == 3) { col = mix(vec3(l), col, 1.28); col = mix(col, smoothstep(0.0, 1.0, col), 0.30); }
	else if (look == 4) { col = mix(vec3(l), col, 0.62) * vec3(0.97, 1.02, 1.0); col = mix(col, smoothstep(-0.03, 0.97, col), 0.5); vig = 0.85; }
	else if (look == 5) { col = vec3(l) * vec3(1.02, 1.0, 0.96); col = mix(col, smoothstep(0.02, 0.92, col), 0.7); vig = 0.45; }
	col = mix(col, vec3(l), clamp(hurt * 0.55 + dead * 0.8, 0.0, 1.0));
	float v = 1.0 - smoothstep(0.18, 0.78, sqrt(r2)) * (vig + hurt * 0.4); col *= v;
	float g = h1(floor(FRAGCOORD.xy) + fract(TIME) * 91.7) - 0.5;
	col = pow(max(col, vec3(0.0)), vec3(1.0 / gam)); col += g * grain * (look == 4 || look == 5 ? 3.0 : 1.0);
	COLOR = vec4(col, 1.0);
}
