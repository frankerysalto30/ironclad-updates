shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform vec4 col : source_color = vec4(1.0,0.62,0.25,1.0);
instance uniform vec4 tint = vec4(0.0);
void vertex(){
	// Quad entlang Z, dreht sich um die Längsachse zur Kamera
	vec3 o = MODEL_MATRIX[3].xyz; vec3 z = MODEL_MATRIX[2].xyz;
	vec3 side = normalize(cross(z, CAMERA_POSITION_WORLD - o));
	float w = 0.012 + 0.0009*distance(CAMERA_POSITION_WORLD,o);
	vec3 p = o + z*VERTEX.z + side*VERTEX.x*w;
	POSITION = PROJECTION_MATRIX*VIEW_MATRIX*vec4(p,1.0);
}
void fragment(){ float a = (1.0-abs(UV.x*2.0-1.0))*UV.y; ALBEDO = mix(col.rgb, tint.rgb, step(0.01, tint.a))*a*mix(10.0, 4.0, step(0.01, tint.a)); ALPHA = a; }
