shader_type spatial;
render_mode cull_disabled, diffuse_burley;
// Nadelbaum mit Schnee auf der Oberseite, leichtes Wiegen im Wind
uniform vec3 green : source_color = vec3(0.035, 0.075, 0.045);
uniform vec3 snow_c : source_color = vec3(0.86, 0.90, 0.96);
uniform float snow = 0.6;
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic;
uniform float use_tex = 0.0;
varying vec3 wp; varying vec3 wn;
float h(vec3 p){ return fract(sin(dot(floor(p), vec3(12.9, 78.2, 37.7))) * 43758.5); }
void vertex(){ vec4 w = MODEL_MATRIX*vec4(VERTEX,1.0); wn = normalize(mat3(MODEL_MATRIX)*NORMAL); w.x += sin(TIME*1.1 + w.z*0.35 + w.y*0.4)*0.012*max(w.y-1.0,0.0)*0.5; wp = w.xyz; VERTEX = (inverse(MODEL_MATRIX)*w).xyz; }
void fragment(){
	vec3 n = normalize(wn); if (n.y < 0.0) n = -n; float r = h(wp*9.0); float k = smoothstep(0.35, 0.75, n.y*0.7 + r*0.45 + snow - 0.6);
	if (!FRONT_FACING) k *= 0.25;
	vec3 gc = green*mix(0.6,1.5,r);
	if (use_tex > 0.5) { vec4 t = texture(tex, UV); ALPHA = t.a; ALPHA_SCISSOR_THRESHOLD = 0.42; ALPHA_ANTIALIASING_EDGE = 0.3; ALPHA_TEXTURE_COORDINATE = UV * vec2(textureSize(tex, 0)); gc = t.rgb*mix(0.8,1.5,r); k = smoothstep(0.45, 0.95, k*0.75 + h(vec3(UV*90.0, 1.0))*0.35 + (0.5-abs(UV.x-0.5))*0.25); if (!FRONT_FACING) k *= 0.3; }
	ALBEDO = mix(gc, snow_c, k); ROUGHNESS = 0.8; SPECULAR = 0.3; BACKLIGHT = green*0.6*(1.0-k);
	NORMAL = normalize((VIEW_MATRIX*vec4(n,0.0)).xyz);
}
