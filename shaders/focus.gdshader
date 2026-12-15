shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, shadows_disabled;
void fragment(){
	float edge=pow(1.-max(dot(normalize(NORMAL),normalize(VIEW)),0.),3.);
	ALBEDO=vec3(1.,.77,.34);
	ALPHA=.032+edge*.39;
}
