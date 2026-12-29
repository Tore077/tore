shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, shadows_disabled, unshaded, fog_disabled;
#include "res://world/common.gdshaderinc"
// Түстегі Жоқ қаланың мұнаралары: көк шыныдай қабырға, жылы терезе. Судағы көшірмесі де осымен салынады.
uniform float base = 0.; uniform float power = 1.; uniform float solid = 0.;          // solid: қайық сияқты тұтас шыны зат
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz; }
void fragment() {
	float t = wind.w, h = abs(wp.y - base); float f = pow(clamp(1. - abs(dot(normalize(NORMAL), VIEW)), 0., 1.), 1.5), d = length(VERTEX);
	float n = vnoise(vec2(wp.x + wp.z, h) * vec2(.16, .10) + vec2(0., -t * .10)) * .6 + vnoise(vec2(h * .33 - t * .25, wp.x * .12)) * .4;
	float warm = smoothstep(1.7, 2.3, COLOR.r / max(COLOR.b, .02)) * (1. - solid); float wink = .82 + .18 * sin(t * (.8 + hash12(floor(wp.xz * .7)) * 1.7) + hash12(floor(wp.xy)) * 30.);
	vec3 c = mix(mix(vec3(.10, .30, .46), vec3(.45, .85, 1.), f) * (.75 + n * .8), vec3(1., .62, .26) * 2.6 * wink, warm);
	c = mix(c, mix(vec3(.10, .26, .44), vec3(.75, .95, 1.1), f) * (.8 + n * .5), solid); float a = mix(mix(.10 + f * .62 * smoothstep(.12, .75, n + .18), .30 + f * .6, solid), .85, warm) * smoothstep(8., 34., d) * mix(1., .35, smoothstep(90., 260., d));
	ALBEDO = c * power; ALPHA = clamp(a * power, 0., .92);
}
