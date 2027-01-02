shader_type spatial;
render_mode depth_draw_opaque;
#include "res://world/common.gdshaderinc"
// Аттың жүні. Бедері мен түсі бүйірінен түсірілген екі суретте (tools/world/at_teri.py): form ny, nz, көлеңке, тереңдік; dye түсі. COLOR.rgb бастапқы нормаль, CUSTOM0 бастапқы орны
uniform sampler2D form : filter_linear_mipmap_anisotropic, repeat_disable; uniform sampler2D dye : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec3 eye = vec3(0.); uniform float eye_r = .03; uniform vec3 iris : source_color = vec3(.085, .036, .016); uniform float sheen = 1.; uniform float gain = 3.1;          // gain: түсі ойынның жарығында қап-қара дақ болып қалмасын
varying vec3 rp; varying vec3 rn; varying vec3 dir; varying float wet;
void vertex() { rp = CUSTOM0.xyz; rn = COLOR.rgb * 2. - 1.; }
void fragment() {
	vec3 r0 = normalize(rn); float sx = rp.x < 0. ? -1. : 1., side = r0.x * sx; vec2 uv = vec2(rp.z + 1.75, 2.95 - rp.y) / 3.10; vec4 q = texture(form, uv);
	float deep = 1. - smoothstep(.025, .07, abs(abs(rp.x) - q.a * .5)), k = smoothstep(.30, .66, side) * deep; vec3 t = vec3(0., q.rg * 2. - 1.); t.x = sqrt(max(0., 1. - dot(t.yz, t.yz))) * sx;
	vec3 d = (t - r0) * k; d -= r0 * dot(d, r0);
	// жүннің жатысы: денесінде артқа, аяғында төмен, басында тұмсыққа қарай
	float head = smoothstep(2.02, 2.25, rp.y - .5 * (rp.z + 1.1)); vec3 f = mix(vec3(0., -.34, 1.), vec3(0., -1., .35), max(smoothstep(-.25, -.60, rp.z), smoothstep(1.25, 1.02, rp.y))); f = mix(f, vec3(0., -.81, -.59), head); f -= r0 * dot(f, r0);
	// бастапқы кеңістіктегі бағытты сүйекпен бұрылған бетке көшіру
	vec3 p1 = dFdx(rp), p2 = dFdy(rp), v1 = dFdx(VERTEX), v2 = dFdy(VERTEX); p1 -= r0 * dot(p1, r0); p2 -= r0 * dot(p2, r0); v1 -= NORMAL * dot(v1, NORMAL); v2 -= NORMAL * dot(v2, NORMAL);          // ұсақ үшбұрыштың қисайғаны торға айналып көрінбесін
	 float a = dot(p1, p1), b = dot(p1, p2), c = dot(p2, p2), det = max(a * c - b * b, 1e-16);
	vec2 e1 = vec2(dot(d, p1), dot(d, p2)), e2 = vec2(dot(f, p1), dot(f, p2)); vec3 dv = (v1 * (e1.x * c - e1.y * b) + v2 * (e1.y * a - e1.x * b)) / det, fv = (v1 * (e2.x * c - e2.y * b) + v2 * (e2.y * a - e2.x * b)) / det;
	float l = length(dv); dv *= min(l, 1.2) / max(l, 1e-5); NORMAL = normalize(NORMAL + dv); dir = normalize(fv + NORMAL * .0001); dir = normalize(dir - NORMAL * dot(dir, NORMAL));
	float flat_ = smoothstep(.22, .62, abs(r0.x)); vec3 col = texture(dye, uv, mix(4.5, 0., flat_)).rgb; float ao = mix(mix(.35, 1., smoothstep(-.9, .5, r0.y)), q.b, smoothstep(-.1, .3, side) * deep);
	ALBEDO = mix(vec3(dot(col, vec3(.3, .59, .11))), col, .45) * gain; AO = ao; AO_LIGHT_AFFECT = .35; ROUGHNESS = .58; SPECULAR = .20; wet = 0.;
	if (rp.y < .145) { ROUGHNESS = .42; ALBEDO *= .40; }          // тұяғы
	// көзі: домалақ алманың үстін екі қабағы жауып тұр, саңылауы бадам пішінді, алдыңғы бұрышы тұмсыққа қарай төмен
	vec3 w = (vec3(abs(rp.x), rp.yz) - eye) / eye_r; float ed = length(w); ALBEDO *= mix(.55, 1., smoothstep(1., 1.6, ed));
	if (ed < 1.15) {
		float u = dot(w.yz, vec2(-.45, -.89)), v = dot(w.yz, vec2(.89, -.45)), up = .60 * (1. - u * u * .95) + u * .05, lo = -.50 * (1. - u * u * .95), d = min(up - v, v - lo), o = smoothstep(-.03, .03, d), crease = exp(-pow((d + .26) / .05, 2.)) * step(0., v), far = smoothstep(6., 40., length(VERTEX));
		float pu = length(vec2(u * .80, v * 1.75)); vec3 ball = mix(vec3(.002), iris * mix(.6, 1.3, vnoise(w.yz * 9.)), smoothstep(.34, .58, pu)) * mix(.25, 1., smoothstep(.0, .30, up - v)); ball = mix(ball, vec3(.10, .045, .035), smoothstep(.72, .95, u) * .6);
		vec3 lid = ALBEDO * mix(.35, .9, smoothstep(.0, .40, -d)) * (1. - .45 * crease); ALBEDO = mix(lid, ball, o); ROUGHNESS = mix(mix(.30, .55, smoothstep(.0, .12, -d)), .04, o); SPECULAR = mix(SPECULAR, .7, o); AO = mix(AO, 1., o); wet = mix(smoothstep(.10, .0, -d) * .35, 1., o) * (1. - far * .5);
	}
}
void light() {          // қысқа жүннің жылтыры: талға көлденең созылған жолақ
	float at = LIGHT_IS_DIRECTIONAL ? smoothstep(.28, .74, ATTENUATION) : ATTENUATION;          // өз көлеңкесінің ұсақ торы тері бетінде нүкте болып шықпасын
	float nl = dot(NORMAL, LIGHT), nv = max(dot(NORMAL, VIEW), 0.); vec3 h = normalize(LIGHT + VIEW); DIFFUSE_LIGHT += at * LIGHT_COLOR * max(nl, 0.) * smoothstep(-.02, .28, nl) / PI;          // жанап өткен жарықта көлеңкенің ұсақ торы білінбесін
	float x = dot(normalize(dir + NORMAL * .12), h), s = sqrt(max(1. - x * x, 0.)), nh = max(dot(NORMAL, h), 0.), k = smoothstep(.02, .45, nl);
	float fur = (pow(s, 44.) * pow(nh, 5.) * .020 + pow(s, 10.) * pow(nh, 3.) * .0085) * sheen + pow(1. - nv, 4.) * .010; SPECULAR_LIGHT += at * LIGHT_COLOR * k * mix(fur, pow(nh, 420.) * .9 + pow(nh, 60.) * .008, wet);
}
