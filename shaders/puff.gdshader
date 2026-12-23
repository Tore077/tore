shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled;
// Дауыл бұлты: камераға қараған жұмсақ түйіндер.
uniform sampler2D pic : source_color, repeat_disable, filter_linear_mipmap;
uniform vec3 dark : source_color = vec3(0.05, 0.06, 0.08);
uniform vec3 lit : source_color = vec3(0.34, 0.38, 0.43);
uniform vec3 haze : source_color = vec3(0.12, 0.14, 0.17);
uniform float reach = 330.0;
uniform float flash = 0.0;
uniform float thick = 1.0;
uniform vec3 bolt = vec3(0.0);
varying float seed;
varying float dist;
varying vec3 mid;
varying vec2 flatv;

void vertex() {
	mid = MODEL_MATRIX[3].xyz;
	seed = fract(sin(dot(mid.xz, vec2(12.98, 78.23))) * 43758.5);
	float k = length(MODEL_MATRIX[0].xyz);
	float a = seed * 6.28 + TIME * (seed - 0.5) * 0.12;
	vec2 v = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * VERTEX.xy * k;
	flatv = v / k;
	vec4 c = VIEW_MATRIX * vec4(mid, 1.0);
	dist = -c.z;
	POSITION = PROJECTION_MATRIX * (c + vec4(v, 0.0, 0.0));
}

void fragment() {
	vec4 t = texture(pic, UV);
	float up = clamp(0.5 + flatv.y * 0.55 + (t.r - 0.6) * 0.9, 0.0, 1.0);
	vec3 c = mix(dark, lit, up * up * (0.6 + 0.5 * seed));
	float near = exp(-distance(mid, bolt) * 0.018);
	c += vec3(0.62, 0.72, 1.0) * flash * near * t.r * 1.6;
	c = mix(c, haze, smoothstep(reach * 0.2, reach, dist));
	ALBEDO = c;
	ALPHA = t.a * thick * smoothstep(8.0, 30.0, dist) * smoothstep(reach, reach * 0.75, dist);
}
