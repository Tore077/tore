shader_type spatial;
render_mode cull_disabled;
// Тас, сүйек, мұз, үлбір: әлем кеңістігіндегі шудан бедер мен түс алады.
uniform vec4 tint : source_color = vec4(1.0);
uniform vec4 deep : source_color = vec4(0.2, 0.2, 0.25, 1.0);
uniform sampler2D grain : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D relief : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform float size = 0.22;
uniform float bump = 0.5;
uniform float snow = 0.0;
uniform float glow = 0.0;
uniform float rough = 0.85;
varying vec3 wp;
varying vec3 wn;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

float tri(vec3 p, vec3 w) {
	return texture(grain, p.yz).r * w.x + texture(grain, p.xz).r * w.y + texture(grain, p.xy).r * w.z;
}
vec3 lean(vec3 p, vec3 w) {
	vec2 a = texture(relief, p.yz).xy * 2.0 - 1.0;
	vec2 b = texture(relief, p.xz).xy * 2.0 - 1.0;
	vec2 c = texture(relief, p.xy).xy * 2.0 - 1.0;
	return vec3(0.0, a) * w.x + vec3(b.x, 0.0, b.y) * w.y + vec3(c, 0.0) * w.z;
}

void fragment() {
	vec3 n = normalize(wn);
	if (!FRONT_FACING) { n = -n; }
	vec3 w = pow(abs(n), vec3(4.0));
	w /= w.x + w.y + w.z;
	float h = tri(wp * size, w) * 0.65 + tri(wp * size * 3.7 + 0.3, w) * 0.35;
	n = normalize(n + (lean(wp * size, w) + lean(wp * size * 3.7 + 0.3, w) * 0.5) * bump);
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	vec3 c = mix(deep.rgb, tint.rgb, smoothstep(0.28, 0.68, h)) * COLOR.rgb;
	float s = smoothstep(0.45, 0.62, n.y + (h - 0.5) * 0.5) * snow;
	ALBEDO = mix(c, vec3(0.66, 0.74, 0.88), s);
	ROUGHNESS = mix(rough, 0.8, s);
	EMISSION = c * glow;
}
