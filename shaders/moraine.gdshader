shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_never,shadows_disabled;
global uniform vec4 pamir_sun;
global uniform vec4 pamir_air;
global uniform vec4 pamir_weather;
uniform sampler2D clouds : repeat_enable, filter_linear_mipmap;
varying vec2 offset;
varying float feather;
void vertex() {
	vec3 p=MODEL_MATRIX[3].xyz;
	vec3 axis=INV_VIEW_MATRIX[0].xyz;
	axis.y=0.;
	vec3 world=p+normalize(axis)*VERTEX.x*length(MODEL_MATRIX[0].xyz)+vec3(0.,VERTEX.y*length(MODEL_MATRIX[1].xyz),0.);
	POSITION=PROJECTION_MATRIX*VIEW_MATRIX*vec4(world,1.);
	offset=p.xz*.045;
	feather=smoothstep(19.,36.,length(CAMERA_POSITION_WORLD-p))*(1.-smoothstep(187.,235.,length(CAMERA_POSITION_WORLD-p)));
}
void fragment() {
	float t=TIME*.0049*(.68+pamir_weather.y);
	vec4 n=texture(clouds,UV*vec2(.7,.286)+offset+vec2(t,.0));
	float layer=texture(clouds,UV*vec2(1.87,.53)-offset+n.aa*.07+vec2(t*1.96,.0)).r;
	float d=length((UV-.5)*vec2(1.9,1.92));
	float vapor=smoothstep(.29,.677,n.r*.64+layer*.36)*(1.-smoothstep(.05,.93,d));
	vec3 light=mix(vec3(.242,.412,.61),vec3(.779,.712,.491),pamir_sun.w);
	ALBEDO=mix(light,pamir_air.rgb,.28)*(.1+.94*pamir_weather.w);
	ALPHA=vapor*feather*(.119+.27*pamir_sun.w+.273*pamir_air.w+.136*pamir_weather.x);
}
