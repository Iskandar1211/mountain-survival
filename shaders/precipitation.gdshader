shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never, shadows_disabled, fog_disabled;
global uniform vec4 pamir_weather;
uniform bool snow = false;
uniform float dry_radius = 0.;
varying float fade;
varying float id;
void vertex(){
	id=fract(float(INSTANCE_ID)*.618033);
	vec3 p=MODELVIEW_MATRIX[3].xyz;
	float dist=length(p);
	float wet=smoothstep(max(.7,dry_radius),max(.7,dry_radius)+1.25,dist);
	fade=wet*(1.-smoothstep(7.,14.,dist));
	vec2 quad=VERTEX.xy;
	float crosswind=VIEW_MATRIX[0].x*pamir_weather.y;
	if(snow){
		quad*=mix(.022,.075,id);
		p.x+=.22*sin(TIME*2.+id*19.);
		p.y+=.11*cos(TIME*2.7+id*14.);
	} else {
		quad*=vec2(.005+.008*id,.21+.19*id);
		quad.x-=quad.y*.17*crosswind;
	}
	POSITION=PROJECTION_MATRIX*vec4(p+vec3(quad,0.),1.);
}
void fragment(){
	vec2 d=UV*2.-1.;
	float edge=1.-smoothstep(.17,1.,dot(d,d));
	vec3 tint=mix(vec3(.14,.224,.38),vec3(.85,.93,1.),pamir_weather.w);
	ALBEDO=tint;
	ALPHA=fade*edge*(snow?.86:.35)*(.61+.39*id);
}
