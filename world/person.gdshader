shader_type spatial;
render_mode cull_disabled;
#include "res://world/face.gdshaderinc"
// Адам: терісі, киімі, шашы, көзі (tools/world/people.py). kind: 0 тері, 1 киім, 2 шаш (hair.gdshader), 3 көз, 4 тіс пен тіл, 5 сауыт (tools/world/sauyt.py: COLOR.r жиегінің қажалғаны, g көлеңкесі, b жиектен қашықтық). COLOR.a: ауыздың іші күңгірт
uniform sampler2D pic : source_color, filter_linear_mipmap_anisotropic; uniform sampler2D relief : hint_normal, filter_linear_mipmap_anisotropic; uniform sampler2DArray skins : filter_linear_mipmap;
uniform int kind = 1; uniform float bump = 0.; uniform float rough = .8; uniform vec3 tint = vec3(1.); uniform float hide = 0.; uniform vec2 look = vec2(0.); uniform float metal = 0.; uniform float vivid = 0.; uniform float etched = 0.; uniform sampler2D etch : repeat_enable, filter_linear_mipmap_anisotropic;          // vivid: көзінің түсі ашық, etched: болаттың ойылған өрнегі (Гүлімай)

void vertex() { if (!still()) VERTEX += mimic(COLOR.rgb, CUSTOM0, CUSTOM1, CUSTOM2, CUSTOM3); }          // тек people.dat ішіндегі сюжет адамдарында бар
void fragment() {
	if (hide > .5) discard;
	if (kind == 5) {          // болат, жез, қызыл бояулы тақта
		vec3 g = texture(pic, UV * 3.1).rgb, g2 = texture(pic, UV.yx * 11.).rgb; vec3 nn = normalize(NORMAL); float d = COLOR.b * .05, nr = 1. - smoothstep(1.5, 9., length(VERTEX)), w = fwidth(d) + .0004, worn = smoothstep(.35, .75, COLOR.r + (g.r - .5) * .9);
		float cut = nr * COLOR.b * 1. * (smoothstep(.0011 + w, .0004, abs(d - .0105)) + smoothstep(.0011 + w, .0004, abs(d - .0145)));          // жиегін бойлай ойылған екі сызық
		float oi = 0.; if (etched > 0.) { float e = texture(etch, UV * 8.5).r; oi = etched * smoothstep(.0160, .0175, d) * (1. - smoothstep(.0395, .0410, d)) * smoothstep(.35, .65, e); cut = max(cut, nr * .8 * smoothstep(.0011 + w, .0004, abs(d - .0415))); }          // қышқылмен ойылған өрнек: жиегінен 16-41 мм жолақта қара сызық болып жатады
		vec3 a = tint * (.80 + .40 * g.r) * (1. - .12 * g2.b), steel = vec3(.34, .35, .37); float m = metal, ro = rough + (g.r - .5) * .34 + (g2.b - .5) * .20 - worn * .08 + g.g * .10 * nr * (1. - .8 * etched);
		if (metal < .5) { a = mix(a, steel, worn * .85); m = worn * .85; ro += worn * .15; } else a *= 1. + worn * (.30 + .9 * etched) + g.g * .18 * nr * (1. - .8 * etched);
		a *= 1. - .78 * oi; ro += .30 * oi;
		vec3 q1 = dFdx(VERTEX), q2 = dFdy(VERTEX); float h = (g.r * mix(.0016, .0006, etched) + g2.b * .00035) * nr; vec3 r1 = cross(q2, nn), r2 = cross(nn, q1); float dt = dot(q1, r1); vec3 gr = sign(dt) * (dFdx(h) * r1 + dFdy(h) * r2); nn = normalize(abs(dt) * nn - gr);          // қолмен соғылғаны білінеді
		ALBEDO = a * (1. - .72 * clamp(cut, 0., 1.)) * mix(.35, 1., COLOR.g); METALLIC = m; vec3 v1 = dFdx(NORMAL), v2 = dFdy(NORMAL); ro = clamp(ro + cut * .3, .14, .9); ROUGHNESS = sqrt(ro * ro + min(.30, dot(v1, v1) + dot(v2, v2)));          // алыста жиегі жыпылықтап, ақ нүктеге айналмасын
		 SPECULAR = .5; NORMAL = nn; AO = COLOR.g; AO_LIGHT_AFFECT = .4;
	} else {
	vec4 c = texture(pic, kind == 3 ? UV + look * 20. : UV); vec3 n = normalize(NORMAL); vec3 a = c.rgb; float l = dot(a, vec3(.3, .59, .11)), near = 1. - smoothstep(3., 14., length(VERTEX)), pore = 0., flush = 0.;
	if (bump > 0. || kind == 1) {          // бедері: тангенссіз, туындымен
		vec3 dp1 = dFdx(VERTEX), dp2 = dFdy(VERTEX); vec2 d1 = dFdx(UV), d2 = dFdy(UV); vec3 q1 = cross(dp2, n), q2 = cross(n, dp1); vec3 T = q1 * d1.x + q2 * d2.x, B = q1 * d1.y + q2 * d2.y; float k = inversesqrt(max(max(dot(T, T), dot(B, B)), 1e-12));
		vec2 m = (texture(relief, UV).xy * 2. - 1.) * bump; if (kind == 1) { vec4 w = texture(skins, vec3(UV * 9., 2.)), w2 = texture(skins, vec3(UV.yx * 27., 2.)); m += ((w.xy - .5) * .26 + (w2.xy - .5) * .34) * near; a *= mix(1., .80 + w.w * .16 + w2.w * .24, near); } else { float by = 1. - smoothstep(.8, 3.2, length(VERTEX)); vec4 w = texture(skins, vec3(UV * 34., 3.)), w2 = texture(skins, vec3(UV.yx * 79., 3.)); m += (w.xy - .5) * .30 * near + (w2.xy - .5) * .30 * by; pore = (w.w * .5 + w2.w * .5 - .5) * by; flush = texture(skins, vec3(UV * 2.3, 3.)).w - .5; }
		n = normalize(n + (T * m.x - B * m.y) * k);
	}
	ALBEDO = a * tint; NORMAL = n; ROUGHNESS = rough; SPECULAR = .35; AO = 1.;
	if (kind == 0 || kind == 4) { ALBEDO *= COLOR.a; AO = mix(.12, 1., COLOR.a); AO_LIGHT_AFFECT = 1.; }          // ауыздың ішіне шам тікелей түспейді
	if (kind == 0) { ROUGHNESS = clamp(rough + (.35 - l) * .35 - pore * .5, .3, .85); SPECULAR = .42; ALBEDO = mix(vec3(dot(ALBEDO, vec3(.3, .59, .11))), ALBEDO, 1.06) * (1. + pore * .22) * (1. + flush * vec3(.05, -.10, -.08)); SSS_STRENGTH = .22; BACKLIGHT = vec3(.040, .015, .010) * tint; }
	else if (kind == 1) { METALLIC = metal; ROUGHNESS = clamp(rough + (.18 - l) * .5, .30, 1.); BACKLIGHT = a * .06; }
	else if (kind == 4) { SPECULAR = .5 * COLOR.a; ROUGHNESS = .42; NORMAL = normalize(n * .5 + VIEW); }          // тіске жарық тек ауыздың алдынан түседі: әйтпесе бастың артындағы шам оны алтын қылып жібереді
	else { ALBEDO = mix(vec3(l), a, mix(.62, 1.15, vivid)) * mix(.62, .80, vivid); SPECULAR = .6; ROUGHNESS = .12; }
	}
}
