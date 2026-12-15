shader_type canvas_item;
render_mode unshaded;
uniform sampler2D elevations : filter_linear, repeat_disable;
uniform sampler2D stands : filter_linear, repeat_disable;
uniform sampler2D fibers : filter_linear, repeat_enable;
uniform vec2 center;
uniform float span = 512.;
float height(vec2 p) {
	return texture(elevations, (p+vec2(257.))/514.).r;
}
void fragment() {
	vec2 p=center+(UV-.5)*span;
	float h=height(p);
	float east=height(p+vec2(1.,0.))-height(p-vec2(1.,0.));
	float south=height(p+vec2(0.,1.))-height(p-vec2(0.,1.));
	float sun=dot(normalize(vec3(east,south,2.)),normalize(vec3(.8,.61,.86)));
	float trees=texture(stands,(p+257.)/514.).r;
	float grain=texture(fibers,UV*2.35).r;
	float ink=texture(fibers,p*.073).r;
	vec3 paper=vec3(.861,.803,.659);
	vec3 c=mix(vec3(.73,.763,.535),paper,smoothstep(0.,29.,h));
	c=mix(c,vec3(.687,.562,.424),smoothstep(24.,58.,h));
	c=mix(c,vec3(.947,.921,.843),smoothstep(54.,93.,h));
	c=mix(c,vec3(.249,.443,.332),clamp(trees*.62+ink*.37-.116,0.,.89));
	c*=.74+.32*sun;
	float interval=span<175. ? 4. : 8.;
	float grad=max(.015,fwidth(h));
	float d=abs(fract(h/interval+.5)-.5)*interval;
	float major=abs(fract(h/(interval*4.)+.5)-.5)*interval*4.;
	float contour=(1.-smoothstep(.0,grad*.88,d))*.39;
	contour+=.37*(1.-smoothstep(0.,grad*1.27,major));
	c=mix(c,vec3(.307,.207,.139),contour);
	c=mix(vec3(.176,.374,.374),c,smoothstep(.0,.31,h));
	if(h<.0) {
		c=mix(vec3(.153,.413,.502),vec3(.403,.663,.699),smoothstep(-1.61,-.1,h));
		c+=vec3(.046)*cos(p.y*3.+.5*sin(p.x*.7));
	}
	vec2 grid=abs(fract(p/64.+.5)-.5)*64.;
	c*=.974+.087*grain+.09*(ink-.5);
	c*=.833+.167*smoothstep(.0,span/572.,min(grid.x,grid.y));
	c*=1.-.058*dot(UV-.5,UV-.5);
	COLOR=vec4(c,1.);
}
