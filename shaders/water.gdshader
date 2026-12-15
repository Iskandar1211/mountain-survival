shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled;
global uniform vec4 pamir_weather;
global uniform vec4 pamir_sun;
uniform sampler2D mineral : filter_linear_mipmap, repeat_enable;
uniform sampler2D loam : filter_linear_mipmap, repeat_enable;
uniform sampler2D mirror_image : filter_linear, repeat_disable;
uniform float reflectance=0.0;
uniform vec4 wake0;
uniform vec4 wake1;
uniform vec4 wake2;
varying vec3 pos;
vec2 rings(vec2 p,vec4 wake) {
	if(wake.w<.5) return vec2(0.);
	vec2 offset=p-wake.xy;
	float radius=length(offset);
	float edge=radius-.09-wake.z*1.39;
	float fade=(1.-smoothstep(.0,.29,abs(edge)))*(1.-smoothstep(.15,1.92,wake.z));
	return offset/max(radius,.01)*sin(edge*37.)*fade*.13;
}
void vertex(){
	float chop = sin(VERTEX.x*1.18+VERTEX.z*.62+TIME*1.7)+.68*sin(VERTEX.z*1.23-TIME*.96);
	VERTEX.y += .009*chop*smoothstep(.02,.31,UV.x)*(1.+pamir_weather.y);
	pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment(){
	vec2 p=pos.xz;
	vec3 v=normalize(CAMERA_POSITION_WORLD-pos);
	float daylight=pamir_weather.w;
	float time=TIME*(1.+.47*pamir_weather.y);
	float river=smoothstep(20.,31.,length(p+vec2(4.,68.)));
	vec2 flow=normalize(vec2(UV.y,1.))*time*(.071+.19*river);
	vec2 a=p+flow;
	vec4 waves=texture(mineral,a*.054+vec2(.0,.007)*time);
	vec4 chop=texture(mineral,(p-flow*.61)*vec2(.13,.28)+waves.r*.03);
	vec2 wrinkle=vec2(waves.r+chop.g,waves.a+chop.r)-1.;
	float distance_fade=1.-smoothstep(14.,89.,length(CAMERA_POSITION_WORLD-pos));
	vec2 slope=wrinkle*(.052+.031*pamir_weather.y)*(.36+.64*distance_fade);
	slope+=rings(p,wake0)+rings(p,wake1)+rings(p,wake2);
	vec3 n=normalize(vec3(slope.x,1.,slope.y));
	float depth=max(0.,UV.x+pos.y);
	float rim=pow(1.-max(dot(v,n),0.),3.2);
	float sunward=max(dot(reflect(-v,n),pamir_sun.xyz),0.);
	if (pamir_weather.x>0.02){
		vec2 zones=p*3.8;
		float id=fract(dot(floor(zones),vec2(.3739,.8161)));
		float phase=fract(id+time*1.87);
		vec2 center=fract(zones)-.5;
		float ripple=exp(-abs(length(center)-phase*.49)*53.)*(1.-phase);
		slope+=center*ripple*pamir_weather.x*.54*distance_fade;
	}
	// The mirrored image is painted vertically reversed by the second camera.
	vec2 reflection_uv=vec2(SCREEN_UV.x,1.-SCREEN_UV.y)+slope*vec2(.63,1.52);
	vec3 reflected=texture(mirror_image,clamp(reflection_uv,vec2(.004),vec2(.996))).rgb*vec3(.67,.86,.96);
	vec3 fallback=mix(vec3(.036,.066,.126),vec3(.27,.55,.71),daylight);
	float body=smoothstep(.03,1.02,depth);
	vec4 sand=texture(loam,(p+slope*.61)*.44);
	vec3 floor_tint=vec3(.31,.304,.196)*(.13+1.49*sand.g);
	float caustic=pow(1.-smoothstep(.004,.14,abs(waves.b-chop.b)),3.);
	floor_tint+=vec3(.054,.139,.116)*caustic;
	vec3 deep=mix(vec3(.007,.274,.235),vec3(.004,.128,.158),smoothstep(.32,1.61,depth));
	vec3 bed=mix(floor_tint,deep*(.78+.47*waves.r),body);
	float fresnel=clamp(.073+rim*.69,.07,.86)*smoothstep(.0,.31,depth);
	float edge=1.-smoothstep(.014,.056,depth+.047*(chop.r-.5));
	float foam=edge*smoothstep(.29,.72,waves.g+.11*chop.a);
	ALBEDO=bed*(1.-fresnel)+foam*vec3(.31,.45,.44);
	ROUGHNESS=.28;
	SPECULAR=0.;
	EMISSION=mix(fallback,reflected,reflectance)*fresnel*mix(.21,.91,daylight)+
		vec3(1.,.82,.54)*smoothstep(.05,.24,pamir_sun.y)*(pow(sunward,132.)*.35+pow(sunward,1460.)*3.8);
	NORMAL=normalize(mat3(VIEW_MATRIX)*n);
}
