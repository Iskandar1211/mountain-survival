shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx;
global uniform vec4 pamir_weather;
uniform sampler2D mineral : filter_linear_mipmap, repeat_enable;
uniform sampler2D loam : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D contact : filter_linear, repeat_disable;
uniform vec2 patch_corner;
uniform float patch_size;
varying vec3 place;
varying vec3 slope;
void vertex(){
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	slope = MODEL_NORMAL_MATRIX * NORMAL;
}
void fragment(){
	vec2 uv = place.xz;
	vec3 n = normalize(slope);
	vec2 imprint = texture(contact,(uv-patch_corner)/patch_size).rg;
	vec4 broad = texture(mineral, uv*.0081);
	vec4 mid = texture(mineral, uv*.044+0.07*broad.ra);
	vec4 fine = texture(mineral, (uv+place.y*vec2(.3,.6))*.176);
	vec4 debris = texture(loam, uv*.39);
	float height = place.y;
	float incline = clamp(1.-n.y,0.,1.);
	float blotch = broad.r*.51 + mid.r*.36 + fine.g*.13;
	float dry = smoothstep(.33,.68,blotch+height*.006);
	vec3 turf = mix(vec3(.038,.107,.034),vec3(.238,.26,.077),dry);
	turf = mix(turf,vec3(.32,.235,.098),smoothstep(.52,.68,mid.a*.62+fine.r*.38)*.62);
	imprint *= clamp(.44+.67*fine.r+.43*debris.g,.52,1.0);
	float soil = smoothstep(.59,.75,mid.r*.46+fine.r*.41+debris.r*.13+.1*incline);
	turf = mix(turf,vec3(.179,.105,.048),max(soil,imprint.g*.92));
	turf *= .61+.73*debris.r+.19*fine.g;
	// The waterline is continuous across triangles. Stones appear higher up
	// in the gravel wash than the dark, wet band directly at the shoreline.
	float level = height + .62*(mid.r-.5)+.24*(fine.r-.5);
	float shore = 1.-smoothstep(.54,1.47,level+(.5-debris.g)*.38);
	float wet = 1.-smoothstep(.025,.48,height+(.5-fine.g)*.19);
	vec3 gravel = mix(vec3(.197,.154,.105), vec3(.495,.406,.254),mid.a);
	gravel *= .18 + debris.g*1.44 + mid.g*.14;
	gravel = mix(gravel,gravel*vec3(.41,.51,.55),wet);
	vec3 ground = mix(turf,gravel,shore);
	// Project stone grain onto a slant to retain strata on near-vertical faces.
	vec2 rock_uv = uv + height*vec2(.42,.87);
	vec4 fissure = texture(mineral,rock_uv*vec2(.058,.112)+broad.rr*.026);
	float crags = smoothstep(.13,.46,incline+height*.005+(mid.r-.5)*.33);
	float groove = smoothstep(.01,.135,fissure.b+fine.g*.064);
	vec3 rock = mix(vec3(.072,.07,.083),vec3(.301,.262,.218),broad.a);
	rock *= (.66+.34*groove)*(.18+fissure.r*.92+debris.g*.38+fine.g*.31);
	ground = mix(ground,rock,crags);
	float drift = height-64.-incline*34.+(broad.r-.5)*29.+(fine.r-.5)*5.;
	float accumulation = smoothstep(.05,.64,pamir_weather.z+blotch*.55-.31-imprint.r*.24);
	float snow = max(smoothstep(-2.4,3.6,drift),accumulation*smoothstep(.25,.9,n.y));
	wet=max(wet,pamir_weather.x*.85);
	ground = mix(ground,vec3(.75,.84,.94)*(.89+.18*fine.r),snow);
	ALBEDO = ground*(1.-pamir_weather.x*.31)*(1.-imprint.r*.86)*(.95+.12*mid.g);
	ROUGHNESS = mix(.96,.45,wet);
	SPECULAR = .17;
	float detail = mix(debris.r,debris.b,max(shore,crags));
	vec2 gradient = vec2(dFdx(detail),dFdy(detail));
	NORMAL = normalize(NORMAL+vec3(-gradient*.6,0.));
}
