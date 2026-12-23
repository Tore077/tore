shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
// Саңылаудан түскен жарық бағаны.
uniform vec3 tint : source_color = vec3(0.8, 0.86, 0.92);
uniform float strong = 0.3;
uniform sampler2D clouds : repeat_enable, filter_linear_mipmap;
varying vec3 wp;
varying float down;

void vertex() {
	down = 0.5 - VERTEX.y / 10.0;
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float rim = pow(abs(dot(normalize(NORMAL), VIEW)), 3.4);
	float dust = texture(clouds, vec2(wp.x + wp.z, wp.y * 0.6 - TIME * 0.06) * 0.11).g;
	ALBEDO = tint;
	ALPHA = rim * strong * (0.55 + 0.9 * dust) * smoothstep(0.0, 0.18, down) * smoothstep(1.0, 0.35, down) * smoothstep(0.5, 3.0, length(VERTEX));
}
