shader_type spatial;
render_mode cull_disabled;
#include "res://world/common.gdshaderinc"
// Қала тұрғыны (tools/world/crowd.py, WFolk). Қимылы bones суретінде: бағаны 17 сүйек x 3 жол, қатары бір қалып.
// CUSTOM: x реңкі, y айналымның қай жері (0..1), z қай қимыл (бірінші қатары), w теріс болса: айдаһарға иілуі
uniform sampler2D pic : source_color, filter_linear_mipmap_anisotropic, repeat_disable; uniform sampler2D relief : hint_normal, filter_linear_mipmap, repeat_disable; uniform sampler2D bones : filter_linear, repeat_disable;
uniform sampler2DArray skins : filter_linear_mipmap, repeat_enable; uniform sampler2D light_map : filter_linear, repeat_disable; uniform int race = 0; uniform vec3 lid = vec3(.35, .22, .16);          // lid: ұйықтағанда көздің орнына қабақ
const float LIE = 102.5;
 uniform float grey = 0.; uniform float rows = 1.; uniform float last = 1.;          // last: иілген екі қалыптың біріншісі
const vec3 DYE[32] = { vec3(.55, .20, .15), vec3(.31, .36, .41), vec3(.62, .48, .24), vec3(.32, .42, .20), vec3(.68, .61, .48), vec3(.38, .26, .17), vec3(.58, .33, .17), vec3(.40, .41, .42),
	vec3(.20, .38, .24), vec3(.60, .65, .64), vec3(.20, .36, .37), vec3(.64, .52, .27), vec3(.76, .74, .66), vec3(.36, .31, .42), vec3(.38, .45, .24), vec3(.45, .54, .60),
	vec3(.24, .28, .35), vec3(.50, .21, .13), vec3(.24, .22, .22), vec3(.57, .35, .18), vec3(.20, .31, .22), vec3(.42, .28, .17), vec3(.36, .20, .26), vec3(.55, .41, .18),
	vec3(.44, .37, .26), vec3(.32, .24, .16), vec3(.30, .33, .18), vec3(.44, .21, .17), vec3(.34, .33, .31), vec3(.48, .36, .18), vec3(.24, .21, .19), vec3(.26, .32, .35) };
const vec3 HAIR[32] = { vec3(.24, .16, .11), vec3(.33, .23, .15), vec3(.42, .30, .19), vec3(.16, .13, .11), vec3(.52, .38, .22), vec3(.46, .24, .13), vec3(.28, .19, .13), vec3(.62, .50, .32),
	vec3(.78, .72, .56), vec3(.70, .70, .70), vec3(.66, .52, .30), vec3(.20, .17, .16), vec3(.80, .76, .64), vec3(.50, .36, .22), vec3(.58, .60, .64), vec3(.36, .22, .14),
	vec3(.52, .24, .11), vec3(.38, .22, .13), vec3(.24, .17, .13), vec3(.62, .36, .16), vec3(.44, .32, .20), vec3(.17, .14, .12), vec3(.56, .42, .24), vec3(.46, .19, .10),
	vec3(.14, .12, .11), vec3(.20, .17, .14), vec3(.12, .11, .10), vec3(.30, .26, .22), vec3(.17, .15, .11), vec3(.24, .19, .14), vec3(.13, .12, .12), vec3(.36, .33, .30) };
varying flat vec4 cu; varying float hi; varying vec2 lu; varying float sh_;
void grab(vec2 uv2, float row, float k, inout vec4 a, inout vec4 b, inout vec4 c) {
	int e = int(uv2.x + .5), f = int(uv2.y + .5); float y = (row + .5) / rows;
	for (int i = 0; i < 4; i++) { float w = float((f >> (i * 6)) & 63) / 63. * k; if (w <= 0.) continue; float x = float((e >> (i * 5)) & 31) * 3. + .5; a += textureLod(bones, vec2(x / 51., y), 0.) * w; b += textureLod(bones, vec2((x + 1.) / 51., y), 0.) * w; c += textureLod(bones, vec2((x + 2.) / 51., y), 0.) * w; }
}
void vertex() {
	cu = INSTANCE_CUSTOM; hi = VERTEX.y; float bow = clamp(-cu.w, 0., 1.); vec4 a = vec4(0.), b = vec4(0.), c = vec4(0.);
	if (bow < 1.) grab(UV2, cu.z + (cu.z > LIE ? 0. : fract(cu.y) * (cu.z < 49.5 ? 24. : 16.)), 1. - bow, a, b, c);
	if (bow > 0.) grab(UV2, last + step(.62, fract(cu.x * 13.7)), bow, a, b, c);
	vec4 p = vec4(VERTEX, 1.); VERTEX = vec3(dot(a, p), dot(b, p), dot(c, p)); NORMAL = normalize(vec3(dot(a.xyz, NORMAL), dot(b.xyz, NORMAL), dot(c.xyz, NORMAL))); vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz; lu = world_uv(w.xz); sh_ = cloud_shade(w.xz);
}
void fragment() {
	int m = int(COLOR.r * 8. + .5); vec4 t = texture(pic, UV); float far = length(VERTEX), near = 1. - smoothstep(4., 16., far); if (m == 4) { vec2 d = fwidth(UV) * 1024.; if (t.a * (1. + max(0., log2(max(d.x, d.y))) * .3) < .42) discard; }
	float h = fract(cu.x * 7.31), h2 = fract(cu.x * 23.7), h3 = fract(cu.x * 41.3); vec3 c = t.rgb, n = normalize(NORMAL); if (!FRONT_FACING) n = -n; float dust = mix(.62, 1., smoothstep(.02, .42, hi)); ROUGHNESS = .92; SPECULAR = .3; AO = mix(.72, 1., smoothstep(0., .5, hi));
	if (m < 2) { vec3 d = pow(m == 0 ? DYE[race * 8 + int(h * 7.99)] : mix(DYE[race * 8 + int(h2 * 7.99)], vec3(.25, .20, .16), .62), vec3(2.2)); c = c / .22 * mix(vec3(dot(d, vec3(.3, .59, .11))), d, .66) * dust * .85; }
	else if (m == 2) c *= mix(.7, 1.35, h2) * mix(.75, 1., dust);
	else if (m == 3) { c *= mix(.72, 1.04, h3); ROUGHNESS = .62; SPECULAR = .4; BACKLIGHT = vec3(.09, .035, .022) * t.rgb * 2.; }
	else if (m == 4) { vec3 d = pow(mix(HAIR[race * 8 + int(h2 * 7.99)], vec3(.60, .58, .55), step(1. - grey, h3)), vec3(2.2)); c = min(c / .22, vec3(1.7)) * mix(vec3(dot(d, vec3(.3, .59, .11))), d, .75) * .8; ROUGHNESS = .62; n = normalize(n + VIEW * .25); BACKLIGHT = c * .2; }
	else if (cu.z > LIE) { c = lid * mix(.62, .90, h3); ROUGHNESS = .6; }
	else { c = mix(vec3(dot(c, vec3(.3, .59, .11))), c, .62) * .62; ROUGHNESS = .12; SPECULAR = .6; }
	if (near > 0. && m < 4) {          // бедері: тангенссіз, туындымен
		vec3 dp1 = dFdx(VERTEX), dp2 = dFdy(VERTEX); vec2 d1 = dFdx(UV), d2 = dFdy(UV); vec3 q1 = cross(dp2, n), q2 = cross(n, dp1); vec3 T = q1 * d1.x + q2 * d2.x, B = q1 * d1.y + q2 * d2.y; float k = inversesqrt(max(max(dot(T, T), dot(B, B)), 1e-12)); vec2 g = texture(relief, UV).xy * 2. - 1.;
		if (m < 2) { vec4 w = texture(skins, vec3(UV * 16., 2.)), w2 = texture(skins, vec3(UV.yx * 47., 2.)); g += (w.xy - .5) * .26 + (w2.xy - .5) * .34; c *= mix(1., .80 + w.w * .16 + w2.w * .24, near); } n = normalize(n + (T * g.x - B * g.y) * k * near);
	}
	ALBEDO = min(c, vec3(.9)); NORMAL = n;
}
void light() {
	float s = LIGHT_IS_DIRECTIONAL ? sun_open(texture(light_map, lu).rg) * sh_ : 1.; float nl = dot(NORMAL, LIGHT); vec3 h = normalize(VIEW + LIGHT);
	DIFFUSE_LIGHT += LIGHT_COLOR * ATTENUATION * s * (clamp(nl, 0., 1.) + BACKLIGHT * clamp(.45 - nl, 0., 1.)) / PI; SPECULAR_LIGHT += LIGHT_COLOR * ATTENUATION * s * .08 * SPECULAR_AMOUNT * ggx(clamp(dot(NORMAL, h), 0., 1.), max(ROUGHNESS, .2)) * clamp(nl, 0., 1.) * .25;
}
