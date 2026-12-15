shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled;
global uniform vec4 pamir_weather;
uniform sampler2D heights : filter_linear, repeat_disable;
uniform sampler2D mineral : filter_linear_mipmap, repeat_enable;
uniform sampler2D contact : filter_linear, repeat_disable;
uniform vec2 patch_corner;
uniform float patch_size;
uniform vec2 fade;
uniform float richness = 1.0;
varying vec3 leaf_tint;
void vertex(){
	// A root, stem and flower all follow the same point on the terrain.
	vec3 p = (MODEL_MATRIX*vec4(UV2.x,0.,UV2.y,1.)).xyz;
	vec2 foot = textureLod(contact,(p.xz-patch_corner)/patch_size,0.).rg;
	vec4 field = textureLod(mineral,p.xz*.014,0.);
	float dist = distance(p,CAMERA_POSITION_WORLD);
	float fade_out = 1.-smoothstep(fade.x,fade.y,dist);
	float h = textureLod(heights,(p.xz+257.)/514.,0.).r;
	float room = 1.-smoothstep(.10,.61,foot.g);
	float size = (.57+smoothstep(.26,.75,field.r)*.84)*room*fade_out*richness;
	float wave = sin(dot(p.xz,vec2(.64,.33))+TIME*1.98)+.37*sin(p.z*1.7+TIME*3.7);
	// Keep height in metres even on instanced seed heads of different sizes.
	VERTEX.y = (h-MODEL_MATRIX[3].y-.018)/length(MODEL_MATRIX[1].xyz)+VERTEX.y*size;
	vec3 gust = vec3(.066,.0,.026)*wave*pamir_weather.y*UV.y*size;
	VERTEX += transpose(mat3(MODEL_MATRIX))*gust;
	float dry = smoothstep(.33,.74,field.r*.62+field.a*.38+h*.008);
	vec3 warm = vec3(1.01,.96,.69);
	vec3 cold = vec3(.41,.79,1.09);
	vec3 base = pow(COLOR.rgb,vec3(2.2));
	leaf_tint = base*mix(mix(cold,warm,dry),vec3(1.),UV.x);
	leaf_tint *= (1.-foot.r*.61)*(1.-pamir_weather.x*.29);
	leaf_tint = mix(leaf_tint,vec3(.67,.74,.82),pamir_weather.z*(.52+.48*UV.y));
	NORMAL=normalize(NORMAL+vec3(0.,1.9,0.));
}
void fragment(){
	if (!FRONT_FACING) NORMAL=-NORMAL;
	ALBEDO=leaf_tint;
	ROUGHNESS=1.;
}
