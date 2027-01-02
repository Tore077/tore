shader_type spatial;
render_mode blend_add, unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// Төбедегі тесіктен түскен жарық бағаны: ауадағы шаңнан көрінеді. UV.y: 0 жоғарыда, 1 еденде
uniform vec3 tint : source_color = vec3(1.); uniform float power = 0.;
uniform sampler2D dep : hint_depth_texture, filter_nearest;
float h(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5); }
float n(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3. - 2. * f); return mix(mix(h(i), h(i + vec2(1., 0.)), f.x), mix(h(i + vec2(0., 1.)), h(i + vec2(1.)), f.x), f.y); }
void fragment() {
	float e = abs(dot(normalize(NORMAL), VIEW)); e = pow(e, 2.6);          // шеті жұмсақ: әйтпесе шыны түтік болып көрінеді
	float y = UV.y * 2.;          // цилиндрдің бүйірі суреттің жоғарғы жартысын ғана алады
	float a = UV.x * 6.2832; vec2 q = vec2(cos(a), sin(a)) * 1.6;
	float s = smoothstep(.25, .8, n(q * 2.3 + vec2(TIME * .04, 3.))) * .75 + n(vec2(q.x * 2.1 + q.y, y * 4. - TIME * .06)) * .45;
	float d = texture(dep, SCREEN_UV).r; vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2. - 1., d, 1.); float gap = clamp((v.z / v.w - VERTEX.z) * -.45, 0., 1.);
	float near = smoothstep(.6, 5., -VERTEX.z);
	ALBEDO = tint; ALPHA = clamp(e * (.12 + s) * smoothstep(0., .22, y) * smoothstep(1., .55, y) * gap * near * power, 0., 1.);
}
