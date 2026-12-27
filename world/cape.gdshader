shader_type spatial;
render_mode cull_disabled, depth_draw_opaque;
#include "res://world/common.gdshaderinc"
// Шапан: жылдамдыққа қарай артқа ұшады (gust: 0 тыныш, 1 айдаһар үстінде).
uniform sampler2DArray skins : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 tone : source_color = vec3(.075, .08, .09); uniform vec3 lining : source_color = vec3(.12, .05, .04); uniform float gust = 0.; uniform float hood = 1.;
void vertex() { float t = COLOR.r; if (COLOR.b < .5) { float tm = wind.w; float a = gust * 1.32 * smoothstep(.02, .35, t) + (sin(tm * 1.3) * .03 + .02) * t; vec2 q = vec2(VERTEX.y - 1.46, VERTEX.z - .10); float c = cos(a), s = sin(a); q = vec2(q.x * c + max(q.y, 0.) * s * .3, q.y - q.x * s); float wv = sin(tm * mix(3., 15., gust) - t * mix(5., 9., gust) + VERTEX.x * 6.) * (.012 + gust * .085) * t; float w2 = sin(tm * mix(2.1, 9.7, gust) - t * 6. + VERTEX.x * 13.) * (.008 + gust * .05) * t; VERTEX = vec3(VERTEX.x * (1. + gust * t * .12) + w2, 1.46 + q.x + wv, .10 + q.y + w2); } }
void fragment() { if (COLOR.b > .5 && abs(UV.x - 6.) > mix(-1., .70 + .10 * smoothstep(.35, .0, UV.y), hood)) discard;          // капюшонның алды ашық: беті жанынан да көрінеді
	vec4 a = texture(skins, vec3(UV * vec2(1.6, 1.9), 2.)); vec3 n = NORMAL; vec3 c = tone; if (!FRONT_FACING) { n = -n; c = lining; } NORMAL = n; ALBEDO = c * (.55 + a.w * .9) * mix(1., .7, smoothstep(.8, 1., COLOR.r) * a.w); ROUGHNESS = .92; SPECULAR = .15; AO = .5 + .5 * a.z; BACKLIGHT = c * .25; }
