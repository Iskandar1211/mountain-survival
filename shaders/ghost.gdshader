shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_always;
uniform vec3 tint : source_color;
uniform sampler2D scene : hint_screen_texture, filter_nearest, repeat_disable;
varying float up;
void vertex() {
	up = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
}
void fragment() {
	float edge = pow(1.0 - abs(dot(NORMAL, VIEW)), 3.);
	float stripe = smoothstep(.95,.993,cos(23.0*up));
	vec3 color = tint * (.48 + .42 * max(0., dot(NORMAL,vec3(.34,.75,.55))) + edge + stripe*.27);
	// Reuse the opaque background so overlapping roof tiles never compound opacity.
	ALBEDO = mix(texture(scene,SCREEN_UV).rgb,color,.38+.38*edge+.09*stripe);
}
