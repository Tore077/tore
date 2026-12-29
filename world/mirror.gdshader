shader_type spatial;
render_mode unshaded, depth_draw_never, cull_back, shadows_disabled, fog_disabled;
#include "res://world/common.gdshaderinc"
// Жоқ қаланың едені: айнадай су. Адамдар мен үйлердің төңкерілген көшірмесі астында тұрады, бұл қабат соларды толқынмен шайқайды.
uniform sampler2D scr : hint_screen_texture, repeat_disable, filter_linear;
uniform vec4 rings[12];                       // іздің толқыны: xy орны, z басталған уақыты, w күші
uniform vec4 toll = vec4(0., 0., -99., 0.);   // қоңыраудың толқыны
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz; }
void fragment() {
	float t = wind.w, d = length(VERTEX), near = smoothstep(70., 5., d); vec2 p = wp.xz;
	vec2 n = (vec2(vnoise(p * 1.7 + vec2(t * .31, 0.)), vnoise(p * 1.7 + vec2(40., t * .27))) - .5) * .55 + (vec2(vnoise(p * .38 - t * .11), vnoise(p * .38 + 20. + t * .09)) - .5) * .8;
	float g = 0.;
	for (int i = 0; i < 12; i++) {
		float a = t - rings[i].z; if (a < 0. || a > 3.2) continue;
		vec2 q = p - rings[i].xy; float r = length(q); if (r > 6.5) continue;
		float w = (exp(-pow((r - a * 1.6) / (.05 + a * .07), 2.)) + .5 * exp(-pow((r - a * 1.05) / (.04 + a * .06), 2.))) * exp(-a * 1.35) * smoothstep(0., .12, a) * rings[i].w; n += q / max(r, .05) * w * 2.4; g += w;
	}
	{ float a = t - toll.z; if (a > 0. && a < 9.) { vec2 q = p - toll.xy; float r = length(q), w = 0.; for (int k = 0; k < 4; k++) w += exp(-pow((r - (a - float(k) * .55) * 21.) / (.5 + a * .5), 2.)) * step(float(k) * .55, a) * (1. - float(k) * .2); w *= exp(-a * .30) * toll.w; n += q / max(r, .05) * w * 1.6; g += w * 1.6; } }
	vec3 V = normalize(CAMERA_POSITION_WORLD - wp); float fr = pow(1. - clamp(V.y, 0., 1.), 4.);
	vec3 c = textureLod(scr, SCREEN_UV + n * vec2(.012, .022) * (near * .8 + .2) * clamp(6. / d, .25, 1.4), 0.).rgb;
	c *= mix(vec3(.36, .48, .56), vec3(.86, .92, .95), clamp(fr + .22, 0., 1.));
	c += vec3(.010, .030, .040) * (1. - fr) + mix(vec3(.24, .46, .58), vec3(1., .78, .44), clamp(toll.w * step(0., t - toll.z), 0., 1.)) * g * .42;
	ALBEDO = c; ALPHA = 1.;
}
