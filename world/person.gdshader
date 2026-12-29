shader_type spatial;
render_mode cull_disabled;
#include "res://world/face.gdshaderinc"
// Адам: терісі, киімі, шашы, көзі (tools/world/people.py). kind: 0 тері, 1 киім, 2 шаш (hair.gdshader), 3 көз, 4 тіс пен тіл. COLOR.a: ауыздың іші күңгірт
uniform sampler2D pic : source_color, filter_linear_mipmap_anisotropic; uniform sampler2D relief : hint_normal, filter_linear_mipmap_anisotropic; uniform sampler2DArray skins : filter_linear_mipmap;
uniform int kind = 1; uniform float bump = 0.; uniform float rough = .8; uniform vec3 tint = vec3(1.); uniform float hide = 0.; uniform vec2 look = vec2(0.);
void vertex() { if (!still()) VERTEX += mimic(COLOR.rgb, CUSTOM0, CUSTOM1, CUSTOM2, CUSTOM3); }          // тек people.dat ішіндегі сюжет адамдарында бар
void fragment() {
	if (hide > .5) discard;
	vec4 c = texture(pic, kind == 3 ? UV + look * 20. : UV); vec3 n = normalize(NORMAL); vec3 a = c.rgb; float l = dot(a, vec3(.3, .59, .11)), near = 1. - smoothstep(3., 14., length(VERTEX));
	if (bump > 0. || kind == 1) {          // бедері: тангенссіз, туындымен
		vec3 dp1 = dFdx(VERTEX), dp2 = dFdy(VERTEX); vec2 d1 = dFdx(UV), d2 = dFdy(UV); vec3 q1 = cross(dp2, n), q2 = cross(n, dp1); vec3 T = q1 * d1.x + q2 * d2.x, B = q1 * d1.y + q2 * d2.y; float k = inversesqrt(max(max(dot(T, T), dot(B, B)), 1e-12));
		vec2 m = (texture(relief, UV).xy * 2. - 1.) * bump; if (kind == 1) { vec4 w = texture(skins, vec3(UV * 9., 2.)), w2 = texture(skins, vec3(UV.yx * 27., 2.)); m += ((w.xy - .5) * .26 + (w2.xy - .5) * .34) * near; a *= mix(1., .80 + w.w * .16 + w2.w * .24, near); } else { vec4 w = texture(skins, vec3(UV * 34., 3.)); m += (w.xy - .5) * .16 * near; }
		n = normalize(n + (T * m.x - B * m.y) * k);
	}
	ALBEDO = a * tint; NORMAL = n; ROUGHNESS = rough; SPECULAR = .35; AO = 1.;
	if (kind == 0 || kind == 4) { ALBEDO *= COLOR.a; AO = mix(.3, 1., COLOR.a); }
	if (kind == 0) { ROUGHNESS = clamp(rough + (.35 - l) * .35, .3, .85); SPECULAR = .42; SSS_STRENGTH = .22; BACKLIGHT = vec3(.09, .035, .022) * tint; }
	else if (kind == 1) { ROUGHNESS = clamp(rough + (.18 - l) * .5, .35, 1.); BACKLIGHT = a * .06; }
	else if (kind == 4) { SPECULAR = .5 * COLOR.a; ROUGHNESS = .42; }
	else { ALBEDO = mix(vec3(l), a, .62) * .62; SPECULAR = .6; ROUGHNESS = .12; }
}
