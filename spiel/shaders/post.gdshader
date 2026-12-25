shader_type canvas_item;
uniform sampler2D scr : hint_screen_texture, filter_linear, repeat_disable;
uniform float hurt = 0.0;   // Verletzung 0..1
uniform float dead = 0.0;
uniform float ca = 1.0;
uniform float gam = 1.0;
uniform float grain = 0.008;
uniform float sharp = 1.0;
void fragment(){
	vec2 uv = SCREEN_UV; vec2 c = uv - 0.5; float r2 = dot(c, c);
	vec2 off = c * r2 * (0.0006 + hurt * 0.012) * ca;
	vec3 col = vec3(texture(scr, uv + off).r, texture(scr, uv).g, texture(scr, uv - off).b);
	// leichte Nachschärfung
	vec2 p = SCREEN_PIXEL_SIZE;
	vec3 n = texture(scr, uv + vec2(p.x, 0)).rgb + texture(scr, uv - vec2(p.x, 0)).rgb + texture(scr, uv + vec2(0, p.y)).rgb + texture(scr, uv - vec2(0, p.y)).rgb;
	col += clamp((col - n * 0.25) * 0.26 * sharp, -0.03 * sharp, 0.03 * sharp);
	float l = dot(col, vec3(0.299, 0.587, 0.114));
	// kühle Schatten, warme Lichter
	col = mix(col, col * mix(vec3(0.93, 1.0, 1.08), vec3(1.05, 1.0, 0.94), smoothstep(0.05, 0.75, l)), 0.7);
	col = mix(col, vec3(l), clamp(hurt * 0.55 + dead * 0.8, 0.0, 1.0));
	float v = 1.0 - smoothstep(0.18, 0.78, sqrt(r2)) * (0.24 + hurt * 0.4); col *= v;
	float g = fract(sin(dot(floor(FRAGCOORD.xy) + fract(TIME) * 91.7, vec2(12.9898, 78.233))) * 43758.5453) - 0.5;
	col = pow(max(col, vec3(0.0)), vec3(1.0 / gam)); col += g * grain;
	COLOR = vec4(col, 1.0);
}
