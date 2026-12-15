shader_type spatial;
render_mode unshaded, cull_disabled;
varying float height;
varying float pulse;
void vertex(){
	height=clamp(VERTEX.y+.5,0.,1.);
	float t=TIME*7.1+MODEL_MATRIX[3].x*32.+MODEL_MATRIX[3].z*14.;
	pulse=sin(t)*.5+.5;
	VERTEX.y+=height*(.18*sin(t)+.104*cos(2.75*t));
	float flicker=sin(t-3.8*height);
	VERTEX.xz*=.87+.3*sin(height*4.2);
	VERTEX.x+=height*(.57*flicker+.26*cos(1.8*t+height));
	VERTEX.z+=height*.29*cos(t-4.7*height);
}
void fragment(){
	ALBEDO=mix(vec3(3.8,2.15,.37),vec3(1.55,.044,.001),smoothstep(.09,.87,height+.1*pulse));
}
