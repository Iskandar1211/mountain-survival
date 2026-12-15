shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled;
void vertex(){
	vec3 p = MODEL_MATRIX[3].xyz;
	float gust = sin(p.x*.72+p.z*.43+TIME*1.72)+.42*sin(p.z*1.4+TIME*3.);
	VERTEX.x += gust*VERTEX.y*.47;
}
void fragment(){
	ALBEDO=COLOR.rgb;
	ROUGHNESS=1.;
}
