shader_type spatial;
render_mode depth_draw_opaque;
#include "res://world/common.gdshaderinc"
// Аттың жүні. Бедері мен түсі бүйірінен түсірілген екі суретте (tools/world/at_teri.py): form ny, nz, көлеңке, тереңдік; dye түсі. COLOR.rgb бастапқы нормаль, CUSTOM0 бастапқы орны
uniform sampler2D form : filter_linear_mipmap_anisotropic, repeat_disable; uniform sampler2D dye : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec3 eye = vec3(0.); uniform float eye_r = .03; uniform vec3 iris : source_color = vec3(.075, .036, .018); uniform float sheen = 1.2; uniform float gain = 1.15; uniform vec3 gloss : source_color = vec3(.76, .77, .81);          // қара жүннің пішінін бояу емес, жылтыр көрсетеді. gloss: жылтырдың реңкі
varying vec3 rp; varying vec3 rn; varying vec3 dir; varying float wet; varying float comb; varying float horn;          // comb: тарам-тарам жүн, horn: тұяқ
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
	horn = 1. - smoothstep(.135, .15, rp.y); float flat_ = smoothstep(.22, .62, abs(r0.x)); vec3 col = texture(dye, uv, mix(4.5, 0., flat_)).rgb; float ao = mix(mix(.35, 1., smoothstep(-.9, .5, r0.y)), q.b, smoothstep(-.1, .3, side) * deep);
	// жылтырды жүннің бойымен тарамдайды: бояудағы тараған талдың өзі (at_teri.py), жергілікті ортасынан ауытқуы
	float l0 = dot(col, vec3(.3, .59, .11)), l1 = dot(textureLod(dye, uv, 4.5).rgb, vec3(.3, .59, .11)); comb = mix(clamp(.5 + (l0 / max(l1, 1e-4) - 1.) * .8, 0., 1.), .5, 1. - flat_);
	ALBEDO = col * gain; AO = ao; AO_LIGHT_AFFECT = .35; ROUGHNESS = .50; SPECULAR = .13; wet = 0.;
	float muz = 1. - smoothstep(.08, .16, length(rp.yz - vec2(1.91, -1.52))); ROUGHNESS = mix(ROUGHNESS, .48, muz);          // тұмсығы: тегіс тері
	if (rp.y < .145) { ROUGHNESS = .55; ALBEDO *= .70; SPECULAR = .08; }          // тұяғы
	vec2 hq = vec2(dot(rp.yz - vec2(2.49, -1.10), vec2(-.809, -.588)), dot(rp.yz - vec2(2.49, -1.10), vec2(.588, -.809))) / 1.06;          // бастың өз осінде: u, v
	vec2 na = vec2(.694, -.002), nb = vec2(.660, .031) - na; float nt = clamp(dot(hq - na, nb) / dot(nb, nb), 0., 1.), nose = (1. - smoothstep(.006 - .003 * nt, .017 - .007 * nt, length(hq - na - nb * nt))) * step(.03, abs(rp.x)) * step(1.7, rp.y);
	ALBEDO *= 1. - .85 * nose; SPECULAR *= 1. - nose; AO *= 1. - .8 * nose; horn = max(horn, nose);
	// көзі: домалақ алманың үстін екі қабағы жауып тұр, саңылауы бадам пішінді, алдыңғы бұрышы тұмсыққа қарай төмен
	vec3 w = (vec3(abs(rp.x), rp.yz) - eye) / eye_r; float ed = length(w); ALBEDO *= mix(.6, 1., smoothstep(1., 1.5, ed));
	if (ed < 1.15) {
		float u = dot(w.yz, vec2(-.62, -.78)), v = dot(w.yz, vec2(.78, -.62)), k_ = max(1. - u * u / 1.25, 0.), up = .60 * k_ + u * .05, lo = -.55 * k_, d = min(up - v, v - lo), o = smoothstep(-.03, .03, d), crease = exp(-pow((v - .94) / .09, 2.)) * exp(-pow(u, 4.)), far = smoothstep(6., 40., length(VERTEX));
		float pu = length(vec2(u * .80, v * 1.75)); vec3 ball = mix(vec3(.002), iris * mix(.6, 1.3, vnoise(w.yz * 9.)), smoothstep(.34, .58, pu)) * mix(.2, 1., smoothstep(.0, .35, up - v)); ball = mix(ball, vec3(.035, .016, .012), smoothstep(.75, .95, u) * .6);
		vec3 lid = ALBEDO * mix(.35, .9, smoothstep(.0, .40, -d)) * (1. - .45 * crease); ALBEDO = mix(lid, ball, o); ROUGHNESS = mix(.55, .04, o); SPECULAR = mix(.08, .5, o); AO = mix(AO, 1., o); wet = mix(smoothstep(.10, .0, -d) * .35, 1., o) * (1. - far * .5);
	}
}
void light() {          // қысқа жүннің жылтыры: талға көлденең созылған жолақ
	float at = LIGHT_IS_DIRECTIONAL ? smoothstep(.28, .74, ATTENUATION) : ATTENUATION;          // өз көлеңкесінің ұсақ торы тері бетінде нүкте болып шықпасын
	float nl = dot(NORMAL, LIGHT), nv = max(dot(NORMAL, VIEW), 0.); vec3 h = normalize(LIGHT + VIEW); DIFFUSE_LIGHT += at * LIGHT_COLOR * max(nl, 0.) * smoothstep(-.02, .28, nl) / PI;          // жанап өткен жарықта көлеңкенің ұсақ торы білінбесін
	float x = dot(normalize(dir + NORMAL * (.12 + (comb - .5) * .18)), h), s = sqrt(max(1. - x * x, 0.)), nh = max(dot(NORMAL, h), 0.), k = smoothstep(.02, .45, nl);
	float fur = (pow(s, 50.) * pow(nh, 12.) * .018 + pow(s, 14.) * pow(nh, 9.) * .013 + pow(nh, 4.) * .0022) * sheen * mix(.65, 1.35, comb) + pow(1. - nv, 4.) * .030 * clamp(NORMAL.y * .5 + .7, 0., 1.); fur *= 1. - .9 * horn;          // тар жылтыр: тек бұлшық еттің жотасында, талдап түседі
	SPECULAR_LIGHT += at * LIGHT_COLOR * k * mix(fur * gloss, vec3(pow(nh, 420.) * .9 + pow(nh, 60.) * .012), wet);
	if (LIGHT_IS_DIRECTIONAL) SPECULAR_LIGHT += LIGHT_COLOR * smoothstep(.982, .995, dot(reflect(-VIEW, NORMAL), normalize(vec3(-.30, .52, .80)))) * .30 * smoothstep(.9, 1., wet);          // көздегі бір ұшқын
}
