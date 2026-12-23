shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, fog_disabled, shadows_disabled;
// Жел ағынының денесі: іші бос, ағып жатқан мөлдір дәліз. UV.y: жолдың метрі, UV.x: айналасы.
uniform sampler2D clouds : repeat_enable, filter_linear_mipmap;
uniform float strong = 1.0;
varying float dist;

void vertex() {
	dist = length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz);
}

void fragment() {
	float a = texture(clouds, vec2(UV.x * 2.0, UV.y * 0.006 - TIME * 0.22)).g;
	float b = texture(clouds, vec2(UV.x * 5.0 + 0.4, UV.y * 0.011 - TIME * 0.36)).g;
	float line = smoothstep(0.50, 0.78, a * 0.55 + b * 0.45);
	ALBEDO = mix(vec3(0.42, 0.70, 0.90), vec3(0.92, 0.97, 1.0), line);
	ALPHA = (0.035 + line * 0.42) * strong * COLOR.a * smoothstep(6.0, 26.0, dist) * smoothstep(300.0, 120.0, dist);
}
