shader_type spatial;
#include "res://world/common.gdshaderinc"
// Айдаһардың көзі: тік қарашық, талшықты қасаң, шетінде қою жиек, үстіне қабақтың көлеңкесі түседі.
uniform vec3 iris : source_color = vec3(.35, 1., .75); uniform vec3 rim_col : source_color = vec3(.02, .10, .08); uniform float glow = .45; uniform float slit = .16; uniform float size = 1.15;
void fragment() {
	vec2 q = (UV - .5) * 2. * size; q.y *= 1.; float r = length(q), a = atan(q.x, q.y);          // UV.x биіктігі, UV.y ұзындығы
	float fib = vnoise(vec2(a * 9., r * 2.)) * .6 + vnoise(vec2(a * 23., r * 5.)) * .4, open = sqrt(max(0., 1. - pow(abs(q.x) / .80, 2.))), pu = 1. - smoothstep(slit * open, slit * open + .07, abs(q.y)); pu *= step(abs(q.x), .80);
	vec3 c = mix(iris * vec3(.95, .85, .55), iris * vec3(.16, .34, .36), smoothstep(.12, .80, r)) * (.35 + 1.0 * fib); c = mix(c, iris * vec3(1.3, 1.25, .9), (1. - smoothstep(.0, .13, abs(abs(q.y) - slit * open - .09))) * .45); c = mix(c, rim_col, smoothstep(.70, .95, r)); c = mix(c, vec3(.003), pu);
	float lid = mix(.22, 1., smoothstep(.55, .0, q.x)); ALBEDO = c * lid; EMISSION = c * glow * lid * (1. - pu); ROUGHNESS = .04; SPECULAR = .75; CLEARCOAT = 1.; CLEARCOAT_ROUGHNESS = .03;
}
