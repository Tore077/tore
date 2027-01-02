shader_type spatial;
render_mode cull_disabled;
#include "res://world/common.gdshaderinc"
// Пырақтың жалы, кекілі, құйрығы, тұяғының шашағы (tools/world/at.py). COLOR: r талдың бойы (0 түбі, 1 ұшы), g кездейсоқ, b ұзындығы метрмен, a қабатының жарығы
uniform sampler2D pic : source_color, filter_linear_mipmap_anisotropic, repeat_disable; uniform vec3 root : source_color = vec3(.3); uniform vec3 tint : source_color = vec3(.8); uniform vec3 ash : source_color = vec3(.3); uniform float some = 0.; uniform float gloss = 1.;          // ash: арасындағы ағарған талдар, some: олардың үлесі
instance uniform float gust : instance_index(1) = 0.;          // 0 тұр, 1 шауып барады: желге қарсы артқа ұшады
varying vec3 dir; varying float q;
void vertex() {
	q = COLOR.r; float t = wind.w, ph = COLOR.g * 6.28, k = q * q * COLOR.b; vec3 v = VERTEX;
	float a = sin(t * mix(1.4, 9., gust) + ph - q * 3.) * mix(.05, .10, gust), b = sin(t * mix(1.9, 12., gust) + ph * 2. - q * 5.) * mix(.03, .07, gust);
	VERTEX = v + vec3(a, gust * .34 + b * .6, gust * .62 + b) * k;
}
void fragment() {
	vec4 c = texture(pic, UV); vec2 sz = vec2(textureSize(pic, 0)), dx = dFdx(UV) * sz, dy = dFdy(UV) * sz; float lod = max(0., .5 * log2(max(dot(dx, dx), dot(dy, dy))));
	ALPHA = clamp(c.a * (1.15 + lod * .80), 0., 1.); ALPHA_SCISSOR_THRESHOLD = .42;
	float s = COLOR.a, g = c.r * 1.7; vec3 h = mix(root, tint, smoothstep(.05, .75, q + (COLOR.g - .5) * .35)) * g * mix(.35, 1., s); h = mix(h, ash * g * mix(.5, 1., s), some * mix(.45, 2.2 * step(.80, hash12(vec2(floor(UV.x * 150.), floor(COLOR.g * 91.)))), clamp(1.4 - fwidth(UV.x * 150.) * 1.4, 0., 1.)) * smoothstep(0., .35, q));
	vec3 n = normalize(NORMAL); if (!FRONT_FACING) n = -n; ALBEDO = h; NORMAL = normalize(n + VIEW * .20); ROUGHNESS = .74; SPECULAR = .03; BACKLIGHT = h * .15; AO = mix(.45, 1., s) * mix(.6, 1., smoothstep(0., .25, q));
	vec3 q1 = dFdx(VERTEX), q2 = dFdy(VERTEX); vec2 d1 = dFdx(UV), d2 = dFdy(UV); vec3 b = cross(q2, n) * d1.y + cross(n, q1) * d2.y; dir = b / max(length(b), 1e-9); dir = normalize(dir + n * (c.r - .36) * .7);
}
void light() {          // жылтыры талды көлденең кеседі
	float nl = dot(NORMAL, LIGHT); DIFFUSE_LIGHT += ATTENUATION * LIGHT_COLOR * clamp((nl + .25) / 1.25, 0., 1.) / PI;
	vec3 h = normalize(LIGHT + VIEW), a = normalize(dir - NORMAL * .10), b = normalize(dir + NORMAL * .14); float x = dot(a, h), y = dot(b, h), k = smoothstep(-.1, .5, nl);
	SPECULAR_LIGHT += LIGHT_COLOR * ATTENUATION * k * (pow(max(1. - x * x, 0.), 60.) * .0035 + pow(max(1. - y * y, 0.), 14.) * .14 * ALBEDO + pow(max(1. - y * y, 0.), 22.) * gloss * .004 * vec3(.82, .84, .92)) * mix(1., .25, smoothstep(.35, .85, q));
}
