shader_type spatial;
render_mode cull_disabled,diffuse_lambert,specular_disabled;
void vertex() {
	float t=TIME+MODEL_MATRIX[3].y*2.336;
	float d=UV.x;
	float beat=sin(7.79*t)*smoothstep(.21,.9,sin(.85*t));
	VERTEX.y+=d*(.077+beat*.294)-d*d*.086+max(d-.43,0.)*cos(7.79*t)*.119*abs(beat);
	VERTEX.x*=1.-beat*beat*.05;
}
void fragment() {
	ALBEDO=COLOR.rgb*COLOR.rgb*.66;
	ROUGHNESS=1.;
}
