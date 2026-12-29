shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, shadows_disabled, unshaded;
#include "res://world/common.gdshaderinc"
// Жоқ қала: күндіз тұманның ішіндегі елес, түнде жарқырап көрінеді. Жақындасаң еріп кетеді.
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz; }
void fragment() { float night = 1. - clamp(sun_dir.y * 6. + .5, 0., 1.); float f = pow(clamp(1. - abs(dot(normalize(NORMAL), VIEW)), 0., 1.), 1.8); float n = vnoise(wp.xz * .11 + wind.w * .05) * .5 + vnoise(vec2(wp.y * .23 - wind.w * .22, wp.x * .09)) * .5; float d = length(VERTEX); float near = smoothstep(9., 60., d); float bands = .7 + .3 * sin(wp.y * 1.7 - wind.w * .8); float a = (.05 + f * .55) * smoothstep(.2, .7, n) * near * mix(.20, 1., night) * bands; ALBEDO = mix(vec3(.62, .72, .82), COLOR.rgb * 2. * vec3(.45, .70, 1.), night) * mix(.7, 1.6, night); ALPHA = clamp(a, 0., .85) * smoothstep(-2., 6., wp.y + n * 4.); }
