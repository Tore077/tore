shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
#include "res://world/face.gdshaderinc"
// Өткеннің елесі: алтын жарықтан жасалған адам (world/agash.gd, Сәуле). Мөлдір емес: шеті мен аяғы нүктеленіп сирейді, сондықтан киімнің астынан ештеңе көрінбейді
uniform sampler2D pic : source_color, filter_linear_mipmap_anisotropic; uniform int kind = 1; uniform vec3 tint = vec3(1.); uniform float fade = 1.; uniform float tall = 1.6;
varying float up_; varying vec3 wp;
void vertex() { up_ = VERTEX.y / tall; if (!still()) VERTEX += mimic(COLOR.rgb, CUSTOM0, CUSTOM1, CUSTOM2, CUSTOM3); wp = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz; }
void fragment() {
	vec4 c = texture(pic, UV); if (kind == 2 && c.a < .42) discard;
	vec3 n = normalize(NORMAL); if (!FRONT_FACING) n = -n;
	float f = pow(1. - clamp(dot(n, VIEW), 0., 1.), 2.6), l = dot(c.rgb * tint, vec3(.3, .59, .11));
	float run = .5 + .5 * sin(wp.y * 9. - TIME * 2.2 + sin(wp.x * 5. + wp.z * 4. + TIME) * 1.2);          // денесімен жоғары жылжыған жарық
	float keep = fade * mix(.16, 1., smoothstep(-.02, .30, up_)) * mix(1., .72, f * f);
	float thr = fract(52.9829 * fract(dot(FRAGCOORD.xy, vec2(.06711056, .00583715))));
	if (keep < thr + .001) discard;
	float s = (INV_VIEW_MATRIX * vec4(n, 0.)).y * .5 + .5; vec3 key = normalize(vec3(-.5, .55, .67)); float side = clamp(dot((INV_VIEW_MATRIX * vec4(n, 0.)).xyz, key) * .5 + .5, 0., 1.);
	vec3 a = mix(vec3(.075, .022, .003), vec3(.60, .30, .075), smoothstep(.0, .60, l)) * (.22 + .40 * s * s + .75 * side * side);
	if (kind == 1) {          // киімі терісінен бөлек көрінсін: қою қызғылт мата, айқын тоқымасы, ақшыл жиегі
		float w = sin(UV.x * 900.) * sin(UV.y * 900.), fold = smoothstep(.15, .95, side); a = mix(vec3(.085, .016, .006), vec3(.300, .085, .020), fold) * (.86 + .14 * w) * (.55 + .45 * smoothstep(.05, .45, l)) * (.45 + .75 * s); f *= .55;
	}
	if (kind == 3) a = vec3(.03, .010, .002) + a * .4;
	ALBEDO = a * (.92 + .16 * run) + f * vec3(.85, .42, .10);
}
