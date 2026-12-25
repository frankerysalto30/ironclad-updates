shader_type spatial;
render_mode cull_disabled;
uniform vec4 col : source_color = vec4(0.8);
void vertex(){ float k = UV.x; VERTEX.z += sin(k*7.0 - TIME*6.0)*0.13*k; VERTEX.y += sin(k*4.0 - TIME*4.0)*0.04*k; }
void fragment(){ ALBEDO = col.rgb*(0.7+0.3*step(0.08,abs(UV.y-0.5))); ROUGHNESS = 0.8; EMISSION = col.rgb*0.12; }
