shader_type spatial;
render_mode depth_draw_opaque;
#include "res://world/common.gdshaderinc"
// Кракеннің қармалауышы (kind 0) мен теңіз жыланы (kind 1): иілуі толығымен осында есептеледі.
uniform sampler2DArray skins : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float kind = 0.; uniform vec3 tone : source_color = vec3(.2, .08, .07); uniform vec3 under : source_color = vec3(.5, .33, .3);
varying float belly; varying vec2 u;
vec3 spine(float y, float sd, float t, float h) {
	if (kind < .5) { float k = y * y; float a = sin(t * .55 + sd * 6.28 + y * 2.6) * .9 + sin(t * .31 + sd * 11.) * .5; float b = cos(t * .47 + sd * 9. + y * 3.1) * .8; float rise = smoothstep(-.35, .5, sin(t * .11 + sd * 2.)) * h * .55 - h * .42; return vec3((a * k * .34 + k * k * sin(t * .4 + sd * 5. + y * 5.) * .16) * h, y * h * (1. - k * .28 * abs(a)) + rise, b * k * .30 * h); }
	float s = y * 190.; float w = s * .098 + t * .85; return vec3(sin(s * .031 + t * .3) * 13., sin(w) * 8.5 * smoothstep(0., .12, y) * (1. - y * .5) - 1.5 + 11. * smoothstep(.10, .0, y), s - 60. + sin(t * .1) * 20.);
}
void vertex() {
	float t = wind.w, sd = hash12(MODEL_MATRIX[3].xz * .13); float h = kind < .5 ? length(MODEL_MATRIX[1].xyz) : 1.; float y = UV.y; vec3 p = spine(y, sd, t, h), q = spine(y + .012, sd, t, h); vec3 d = normalize(q - p); vec3 r = normalize(cross(d, vec3(.02, .3, 1.) + (kind > .5 ? vec3(0., 1., -1.) : vec3(0.)))), f = cross(r, d); float rad = UV2.x * (kind < .5 ? 3.1 : 3.6); float a = UV.x * 6.2832; vec3 n = r * cos(a) + f * sin(a); if (kind > .5) { float fin = pow(max(0., sin(a) * (f.y > 0. ? 1. : -1.)), 14.); rad *= 1. + fin * (.55 + .35 * sin(y * 420.)); } vec3 v = p + n * rad;
	belly = kind < .5 ? smoothstep(.2, .8, cos(a)) : smoothstep(.1, -.6, n.y); mat3 R = mat3(normalize(MODEL_MATRIX[0].xyz), normalize(MODEL_MATRIX[1].xyz), normalize(MODEL_MATRIX[2].xyz)); vec3 w = MODEL_MATRIX[3].xyz + R * v; VERTEX = (inverse(MODEL_MATRIX) * vec4(w, 1.)).xyz; vec3 wn = R * n; NORMAL = normalize(transpose(mat3(MODEL_MATRIX)) * wn); u = vec2(UV.x * 3., y * (kind < .5 ? 16. : 34.));
}
void fragment() { vec4 a = texture(skins, vec3(u, 3.)), b = texture(skins, vec3(u * 3.7, 0.)); vec3 c = mix(tone, under, belly) * (.5 + a.w) * (.7 + b.w * .6); float r = .28; if (kind < .5) { vec2 q = fract(vec2((UV.x - .5) * 6. + .5, UV.y * 34.)) - .5; float s = length(q * vec2(1., .9)); float on = belly * smoothstep(.95, .6, UV.y); c = mix(c, under * 1.35, smoothstep(.40, .34, s) * on); c = mix(c, tone * .3, smoothstep(.20, .14, s) * on); } ALBEDO = c * mix(.55, 1.1, a.z); ROUGHNESS = r + a.w * .2; SPECULAR = .6; vec2 dn = (a.xy - .5) * .7; NORMAL = normalize(NORMAL + vec3(dn, 0.)); AO = mix(.6, 1., a.z); }
