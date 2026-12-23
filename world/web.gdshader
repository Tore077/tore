shader_type spatial;
render_mode cull_disabled, depth_draw_opaque;
#include "res://world/common.gdshaderinc"
// Қанат жарғағы: жұқа, тамырлы, күнге қарсы қарағанда жарық өтеді.
uniform sampler2DArray skins : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 tone : source_color = vec3(.20, .055, .04); uniform vec3 thru : source_color = vec3(1., .26, .10); uniform float flutter = 0.;
varying vec2 u;
void vertex() { u = UV; float t = wind.w; VERTEX.y += sin(t * 17. + UV.x * 40. + UV.y * 9.) * flutter * UV.y * (1. - COLOR.r) * .05; TANGENT = normalize(vec3(1., 0., .001) - NORMAL * NORMAL.x); BINORMAL = cross(NORMAL, TANGENT); }
void fragment() { vec4 a = texture(skins, vec3(u * vec2(3.2, 1.25), 4.)), b = texture(skins, vec3(u * vec2(11., 4.3) + .3, 3.)); float edge = smoothstep(.93, 1., u.y); ALBEDO = tone * (.35 + a.w * 1.1) * (.7 + b.w * .6) * (1. - edge * .5); vec3 n = NORMAL; if (!FRONT_FACING) n = -n; NORMAL = n; NORMAL_MAP = vec3(.5 + (a.xy - .5) * 1.4 + (b.xy - .5) * .5, 1.); ROUGHNESS = .62; SPECULAR = .4; BACKLIGHT = thru * (.12 + a.w * .55) * (1. - edge * .4); AO = mix(.6, 1., a.z); }
