shader_type spatial;
render_mode unshaded, cull_back, depth_prepass_alpha;
uniform vec3 tint : source_color;
varying float up;
void vertex() {
	up = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
}
void fragment() {
	float edge = pow(1.0 - abs(dot(NORMAL, VIEW)), 3.);
	float stripe = smoothstep(.91,.99,cos(31.416*up));
	ALBEDO = tint * (.48 + .4*max(0., dot(NORMAL,vec3(.34,.75,.55))) + edge + stripe*.26);
	ALPHA = .40 + .37*edge + .09*stripe;
}
