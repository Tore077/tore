shader_type spatial;
render_mode blend_add, unshaded, depth_draw_never, cull_disabled, shadows_disabled;
#include "res://world/common.gdshaderinc"
varying float life; varying float rnd;
void vertex() { life = INSTANCE_CUSTOM.y; rnd = float(INSTANCE_ID % 97) / 97.; mat4 m = mat4(normalize(INV_VIEW_MATRIX[0]), normalize(INV_VIEW_MATRIX[1]), normalize(INV_VIEW_MATRIX[2]), MODEL_MATRIX[3]); float a = INSTANCE_CUSTOM.x; m = m * mat4(vec4(cos(a), -sin(a), 0., 0.), vec4(sin(a), cos(a), 0., 0.), vec4(0., 0., 1., 0.), vec4(0., 0., 0., 1.)); float s = length(MODEL_MATRIX[0].xyz); MODELVIEW_MATRIX = VIEW_MATRIX * m * mat4(vec4(s, 0., 0., 0.), vec4(0., s, 0., 0.), vec4(0., 0., s, 0.), vec4(0., 0., 0., 1.)); }
void fragment() { vec2 p = UV * 2. - 1.; float r = length(p); float n = vnoise(p * 2.6 + rnd * 40. + vec2(0., life * 5.)) * .6 + vnoise(p * 6. + rnd * 90.) * .4; float d = smoothstep(1., .15, r + (n - .5) * .9) * smoothstep(1., .55, life) * smoothstep(0., .04, life); vec3 c = mix(vec3(1., .85, .45), vec3(1., .30, .05), smoothstep(.05, .5, life + (1. - n) * .25)); c = mix(c, vec3(.25, .05, .02), smoothstep(.5, 1., life)); ALBEDO = c * d * 2.6; ALPHA = d; }
