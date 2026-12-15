shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never, shadows_disabled;
global uniform vec4 pamir_weather;
uniform sampler2D mineral : filter_linear_mipmap, repeat_enable;
varying vec2 noise_uv;
varying float fade;
void vertex(){
	float seed=fract(float(INSTANCE_ID)*.618);
	vec3 p=MODELVIEW_MATRIX[3].xyz;
	float age=COLOR.a;
	float size=(.5+seed*.5)*(2.22-1.68*age);
	vec3 plume=vec3(.17+.39*pamir_weather.y,.0,.067*sin(TIME+seed*6.))*(1.-age)*(1.-age)*4.1;
	p+=mat3(VIEW_MATRIX)*plume;
	POSITION=PROJECTION_MATRIX*vec4(p+VERTEX*size,1.);
	noise_uv=UV*.19+vec2(seed+TIME*.017,seed*2.3-TIME*.042);
	fade=sin(age*3.14159)*smoothstep(.45,1.7,length(p));
}
void fragment(){
	vec2 q=UV-.5;
	float fog=texture(mineral,noise_uv).r;
	float alpha=(1.-smoothstep(.06,.48,length(q)+.23*(fog-.45)));
	ALBEDO=mix(vec3(.089,.081,.083),vec3(.32,.31,.28),pamir_weather.w);
	ALPHA=alpha*fade*.135*(.51+.73*fog);
}
