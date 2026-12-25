shader_type canvas_item;
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform float amt = 0.0;
void fragment(){
	vec2 c = (UV - 0.5) * vec2(1.0, 0.92); float r = length(c) * 1.42;
	float n = texture(noise_tex, UV * vec2(3.2, 1.8)).r * 0.6 + texture(noise_tex, UV * vec2(9.0, 5.0)).r * 0.4;
	float a = smoothstep(1.02 - amt * 0.36, 1.18 - amt * 0.2, r + (n - 0.5) * 0.75);
	float veins = smoothstep(0.52, 0.68, n) * smoothstep(0.75 - amt * 0.25, 1.05, r) * amt * 0.6;
	COLOR = vec4(mix(vec3(0.36, 0.01, 0.005), vec3(0.10, 0.0, 0.0), a), clamp(a * 0.85 + veins, 0.0, 0.92) * smoothstep(0.0, 0.35, amt));
}
