shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform float fov = 55.0;
uniform int style = 0;
uniform vec4 col : source_color = vec4(1.0,0.12,0.06,1.0);
uniform float power = 3.0;
varying vec3 fw; varying vec3 rt; varying vec3 up; varying vec3 vp;
void vertex(){
	float f = 1.0 / tan(radians(fov) * 0.5);
	float asp = PROJECTION_MATRIX[1][1] / PROJECTION_MATRIX[0][0];
	PROJECTION_MATRIX[1][1] = sign(PROJECTION_MATRIX[1][1]) * f;
	PROJECTION_MATRIX[0][0] = f / abs(asp);
	Z_CLIP_SCALE = 0.15;
	mat3 m = mat3(MODELVIEW_MATRIX);
	fw = normalize(m * vec3(0,0,-1)); rt = normalize(m * vec3(1,0,0)); up = normalize(m * vec3(0,1,0));
	vp = (MODELVIEW_MATRIX * vec4(VERTEX,1.0)).xyz;
}
void fragment(){
	vec3 v = normalize(vp);
	vec2 p = vec2(dot(v,rt), dot(v,up)) / max(dot(v,fw), 0.001);
	float d = length(p); float w = fwidth(d) * 0.8 + 0.0003;
	float a = 0.0;
	if (style==0) a = 1.0 - smoothstep(0.0040-w, 0.0040+w, d);
	else if (style==1) {
		a = 1.0 - smoothstep(0.0022-w, 0.0022+w, d);
		a = max(a, 1.0 - smoothstep(0.0011, 0.0011+w, abs(d-0.026)));
		vec2 q = abs(p); 
		float tick = step(0.022, max(q.x,q.y)) * step(max(q.x,q.y), 0.032) * (1.0 - smoothstep(0.0008, 0.0008+w, min(q.x,q.y)));
		a = max(a, tick);
	} else {
		a = 1.0 - smoothstep(0.0018-w, 0.0018+w, d);
		vec2 q = vec2(abs(p.x), p.y);
		a = max(a, (1.0-smoothstep(0.0007,0.0007+w, abs(q.y + q.x*0.75))) * step(q.x,0.014) * step(0.003,q.x));
		a = max(a, (1.0-smoothstep(0.0006,0.0006+w, abs(p.x))) * step(p.y,-0.008) * step(-0.045,p.y));
	}
	float lens = 1.0 - smoothstep(0.42, 0.5, length(UV-0.5));
	ALBEDO = col.rgb * power; ALPHA = a * lens;
}
