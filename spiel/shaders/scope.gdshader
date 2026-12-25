shader_type canvas_item;
uniform sampler2D scr : hint_screen_texture, filter_linear, repeat_disable;
uniform float amt = 0.0;
uniform float hold = 0.0;
uniform vec2 sway = vec2(0.0);
void fragment(){
	vec2 asp = vec2(SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x, 1.0);
	vec2 p = (SCREEN_UV - 0.5) * asp + sway * 0.4; vec2 q = (SCREEN_UV - 0.5) * asp;
	float r = length(p); float px = SCREEN_PIXEL_SIZE.y;
	float R = 0.455;
	// Randverzerrung und Farbsaum des Glases
	vec2 d = q * smoothstep(0.25, R, r) * 0.03;
	vec3 col = vec3(texture(scr, SCREEN_UV + d * 1.25 / asp).r, texture(scr, SCREEN_UV + d / asp).g, texture(scr, SCREEN_UV + d * 0.8 / asp).b);
	col *= mix(1.06, 0.25, smoothstep(0.34, R, r)); col = mix(col, col * vec3(0.93, 1.02, 0.98), 0.6);
	// Fadenkreuz mit Mildots
	float w = px * 0.75; float ax = abs(q.x); float ay = abs(q.y);
	float line = max(step(ay, w) * step(0.006, ax), step(ax, w) * step(0.006, ay));
	float thick = max(step(ay, px * 2.6) * step(0.17, ax), step(ax, px * 2.6) * step(0.17, ay));
	float dots = 0.0;
	for (int i = 1; i < 7; i++){ float k = float(i) * 0.026; float h = (i % 2 == 0) ? 0.007 : 0.004;
		dots = max(dots, step(abs(q.y - k), w) * step(ax, h)); dots = max(dots, step(abs(ax - k), w) * step(ay, h)); }
	float ret = max(max(line, thick), dots) * step(r, R);
	col = mix(col, vec3(0.01), ret * 0.95);
	float dot_ = 1.0 - smoothstep(0.0016, 0.0016 + px, length(q)); col = mix(col, vec3(1.0, 0.12, 0.05) * 1.3, dot_);
	float ring = smoothstep(R - 0.012, R, r); col = mix(col, vec3(0.0), ring);
	col += vec3(0.05, 0.06, 0.07) * smoothstep(0.004, 0.0, abs(r - R - 0.012)) * max(0.0, p.y * -2.0 + 0.3);
	COLOR = vec4(mix(texture(scr, SCREEN_UV).rgb * (1.0 - amt), col, smoothstep(0.35, 1.0, amt)), 1.0);
}
