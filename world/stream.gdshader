shader_type spatial;
render_mode blend_add, unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
#include "res://world/common.gdshaderinc"
// Дауылдағы жарық жел ағыны: осының ішімен ұшу керек
varying float d_;
void vertex() { d_ = distance(CAMERA_POSITION_WORLD, (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz); }
void fragment() { float e = 1. - abs(UV.y * 2. - 1.); float n = vnoise(vec2(UV.x * 7. - wind.w * 5., UV.y * 3.)) * .6 + vnoise(vec2(UV.x * 23. - wind.w * 9., UV.y * 7.)) * .4; float a = pow(e, 1.4) * smoothstep(.35, .85, n) * smoothstep(5., 16., d_) * smoothstep(260., 60., d_); ALBEDO = mix(vec3(.45, .72, 1.), vec3(1., .93, .72), n) * a * 1.5; }
