shader_type spatial;
render_mode cull_disabled;
#include "res://world/common.gdshaderinc"
#include "res://world/face.gdshaderinc"
// Адамның шашы, сақалы, қасы, кірпігі, жүн жағасы мен ұзын бұрымы (tools/world/people.py, sew.py)
uniform sampler2D pic : source_color, filter_linear_mipmap_anisotropic, repeat_enable; uniform float rough = .6; uniform vec3 tint = vec3(1.); uniform float hide = 0.; uniform float shine = 0.;          // shine: талды бойлаған жылтыр (суреті тал бойымен жатқан шашқа ғана); 2: тұтас мүсінделген тұтам (shash.solid), жылтыры айқынырақ
uniform float sway = 0.; uniform float gust = 0.; uniform float top = 1.46;          // sway: бұрым шапанмен бірге қозғалады
varying vec3 lock_;          // талдың бағыты
void vertex() { if (shine > 1.5 && PROJECTION_MATRIX[3][3] > .5) VERTEX -= NORMAL * .005;          // күннің көлеңкесіне тұтам жіңішкерек түседі: әйтпесе өзіне өзі көлеңке салып, шашта қара нүктелер шығады
	if (sway > .5) VERTEX = drape(VERTEX, COLOR.r, gust, top); if (!still()) VERTEX += mimic(COLOR.rgb, CUSTOM0, CUSTOM1, CUSTOM2, CUSTOM3); }          // кірпік, қас, сақал бетпен бірге қозғалады
void fragment() {
	float one = min(shine, 1.); vec4 c = texture(pic, UV); vec2 sz = vec2(textureSize(pic, 0)); vec2 dx = dFdx(UV) * sz, dy = dFdy(UV) * sz; float lod = max(0., .5 * log2(max(dot(dx, dx), dot(dy, dy))));
	if (hide > .5) discard;
	c.rgb *= COLOR.a * (.70 + .30 * COLOR.a);          // астыңғы тұтамдар күңгірт
	ALPHA = clamp(c.a * (1. + lod * mix(.30, .70, one)), 0., 1.); ALPHA_SCISSOR_THRESHOLD = .45;          // алыста шаш сиреп кетпесін
	vec3 n = normalize(NORMAL); if (!FRONT_FACING) n = -n; ALBEDO = c.rgb * tint * mix(.55, 1., clamp(dot(n, VIEW) * 1.4, 0., 1.)); NORMAL = normalize(n + VIEW * .25); ROUGHNESS = mix(rough, .78, one); SPECULAR = mix(.25, .10, one); BACKLIGHT = c.rgb * tint * .2;
	vec3 q1 = dFdx(VERTEX), q2 = dFdy(VERTEX); vec2 d1 = dFdx(UV), d2 = dFdy(UV); vec3 b = cross(q2, n) * d1.y + cross(n, q1) * d2.y; lock_ = b / max(length(b), 1e-9); float l = dot(c.rgb, vec3(.33)); lock_ = normalize(lock_ + n * (l / max(dot(texture(pic, UV, 5.).rgb, vec3(.33)), .02) - 1.) * mix(.12, .24 + .21 * max(shine - 1., 0.), one));
}
// Шаштың жылтыры талды көлденең кеседі (Каджия мен Кэй): дөңгелек дақ емес, жолақ болып жүреді
void light() {
	float nl = dot(NORMAL, LIGHT); DIFFUSE_LIGHT += ATTENUATION * LIGHT_COLOR * clamp((nl + .25) / 1.25, 0., 1.) / PI;
	vec3 h = normalize(LIGHT + VIEW), a = normalize(lock_ - NORMAL * .10), b = normalize(lock_ + NORMAL * .14); float x = dot(a, h), y = dot(b, h), k = smoothstep(-.1, .5, nl); vec3 sh = LIGHT_COLOR * ATTENUATION * k * (1. - rough * .6);
	if (shine < .5) SPECULAR_LIGHT += sh * pow(max(dot(NORMAL, h), 0.), 22.) * .016;
	else SPECULAR_LIGHT += sh * (pow(max(1. - x * x, 0.), 46.) * mix(.010 + .030 * dot(ALBEDO, vec3(.33)), .016 + .075 * dot(ALBEDO, vec3(.33)), clamp(shine - 1., 0., 1.)) + pow(max(1. - y * y, 0.), 12.) * .20 * ALBEDO);
}
