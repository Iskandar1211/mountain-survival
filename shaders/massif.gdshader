shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;
global uniform vec4 pamir_weather;
global uniform vec4 pamir_sun;
global uniform vec4 pamir_air;
uniform sampler2D mineral : filter_linear_mipmap, repeat_enable;
uniform float range_index;
varying vec3 world;
varying vec3 axis;
void vertex(){
	world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	axis=MODEL_NORMAL_MATRIX*NORMAL;
}
void fragment(){
	vec3 n=normalize(axis);
	float day=pamir_weather.w;
	float edge=pamir_sun.w;
	vec3 ray=pamir_sun.xyz;
	float elevation=world.y-range_index*78.;
	vec2 uv=world.xz;
	vec4 runnels=texture(mineral,(uv+.067*world.y)*.014);
	vec2 flank=vec2(world.x*1.17-world.z*.81,world.y+world.z*.42);
	vec4 crags=texture(mineral,flank*vec2(.024,.013)+runnels.ra*.072);
	vec4 stratum=texture(mineral,flank*vec2(.032,.075)+runnels.aa*.042);
	float spine=smoothstep(.008,.132,crags.b+.035*stratum.g);
	float snow_level=elevation-109.+n.y*54.+(runnels.r-.5)*99.+(crags.g-.5)*32.+(stratum.a-.5)*22.;
	snow_level+=pamir_weather.z*39.;
	float snow=smoothstep(-1.9,3.4,snow_level);
	snow*=mix(smoothstep(.24,.66,n.y+crags.r*.45-.04),1.,.51*smoothstep(64.,165.,elevation));
	float detail=(.63+.54*stratum.r+.31*crags.r)*(.71+.29*spine);
	vec3 rock=vec3(.157,.149,.172)*detail;
	vec3 ice=vec3(.81,.88,.96)*(.85+.29*crags.a);
	float lambert=smoothstep(-.23,.63,dot(n,ray));
	vec3 cool=mix(vec3(.069,.122,.233),vec3(.3,.49,.81),day);
	vec3 warm=mix(vec3(1.,.88,.72),vec3(1.26,.47,.23),edge);
	vec3 lit=mix(rock,ice,snow)*(cool*.47+warm*lambert*day*1.24);
	// High summits keep the last red light after the valley enters shade.
	float alpen=edge*smoothstep(-.17,.3,ray.y+elevation*.0011);
	lit+=vec3(.54,.125,.049)*snow*alpen*lambert;
	float range=length(world-CAMERA_POSITION_WORLD);
	float haze=clamp(.157+range*.00032+.115*range_index-.262*smoothstep(12.,165.,elevation),.097,.74);
	float glare=pow(max(dot(normalize(world-CAMERA_POSITION_WORLD),ray),0.),6.);
	vec3 air=mix(vec3(.019,.034,.081),vec3(.209,.367,.58),day);
	air=mix(air,vec3(.67,.298,.176),edge*.72);
	air+=vec3(.42,.31,.15)*glare*day;
	float foothill=1.-smoothstep(4.,65.,elevation);
	vec3 color=mix(lit,air,haze+.13*foothill);
	color=mix(color,vec3(.34,.405,.476)*(.12+day),pamir_weather.x*.59);
	ALBEDO=mix(color,pamir_air.rgb,pamir_air.w);
}
