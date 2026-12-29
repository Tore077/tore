shader_type spatial;
render_mode unshaded, blend_add, cull_back, depth_draw_never, shadows_disabled, fog_disabled;
// Найзағай (world/tale.gd, _bolt). kind: 0 ескерту бағаны, 1 ирек діңі, 2 айналасындағы жарық. k: күші
uniform int kind = 0;
uniform float k = 0.;
varying vec3 lp;
float h1(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float ns(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3. - 2. * f); return mix(mix(h1(i), h1(i + vec2(1., 0.)), f.x), mix(h1(i + vec2(0., 1.)), h1(i + vec2(1., 1.)), f.x), f.y); }
void vertex() { lp = VERTEX; }
void fragment() {
	float f = clamp(abs(dot(normalize(NORMAL), VIEW)), 0., 1.);
	if (kind == 0) {          // ауа электрленген: жиегі жұмсақ, ішінде жоғары қарай жүгірген ұшқын
		vec2 d = normalize(lp.xz); float a = ns(vec2(d.x * 3.1 + 7., d.y * 3.1 + lp.y * .16 - TIME * 3.2)), b = ns(vec2(d.x * 9. + 3., d.y * 9. + lp.y * .55 - TIME * 9.));
		ALBEDO = vec3(.34, .52, 1.) * (.30 + 1.5 * smoothstep(.55, .92, a) + 2.4 * smoothstep(.78, .97, b)); ALPHA = pow(f, 2.4) * k * exp(-abs(lp.y) * .016);
	} else if (kind == 1) { ALBEDO = vec3(.80, .89, 1.) * 9.; ALPHA = k; }
	else { ALBEDO = vec3(.30, .50, 1.) * 1.7; ALPHA = pow(f, 2.6) * k * .55; }
}
