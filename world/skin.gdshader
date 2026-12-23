shader_type spatial;
render_mode depth_draw_opaque;
#include "res://world/common.gdshaderinc"
// Тері, жүн, мата: сүйекке байланған дененің бастапқы орны бойынша үш жақтан түсіріледі, тігісі көрінбейді.
uniform sampler2DArray skins : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 tone : source_color = vec3(.10, .09, .085); uniform vec3 under : source_color = vec3(.32, .20, .13); uniform vec3 accent : source_color = vec3(.35, .10, .06);
uniform float layer = 3.; uniform float size_a = 1.1; uniform float size_b = .32; uniform float bump = 1.; uniform float rough = .55; uniform float gloss = .5; uniform float glow = 0.; uniform vec3 eye = vec3(0., -99., 0.); uniform float eye_r = .02; uniform float shade_on = 1.; uniform float belly_uv = 0.;
varying vec3 rp; varying vec3 rn; varying vec3 wp; varying float sun_ok;
void vertex() { rp = (COLOR.rgb - .5) * 24.; if (belly_uv > .5) rp = VERTEX; rn = NORMAL; wp = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz; TANGENT = normalize(cross(vec3(0., 1., .001), NORMAL)); BINORMAL = cross(NORMAL, TANGENT); }
vec4 tri(vec3 p, vec3 k, float l, out vec2 d) { vec4 x = texture(skins, vec3(p.zy * vec2(1., -1.), l)), y = texture(skins, vec3(p.xz, l)), z = texture(skins, vec3(p.xy * vec2(1., -1.), l)); vec4 t = x * k.x + y * k.y + z * k.z; d = t.xy - .5; return t; }
void fragment() {
	vec3 k = pow(abs(rn), vec3(5.)); k /= k.x + k.y + k.z + 1e-5; vec2 d1, d2; vec4 a = tri(rp / size_a, k, layer, d1), b = tri(rp / size_b, k, layer, d2); float be = COLOR.a; float far = smoothstep(10., 70., length(VERTEX));
	vec3 c = mix(tone, under, smoothstep(.15, .8, be)); float m = vnoise(rp.xz * 1.7 + rp.y) * .6 + vnoise(rp.yz * 4.3) * .4; c = mix(c, accent, smoothstep(.52, .80, m) * .55 * (1. - be)); c *= (.42 + a.w * 1.15) * mix(.6 + b.w * .8, 1., far); c *= mix(.45, 1.1, a.z);
	ALBEDO = c; NORMAL_MAP = vec3(.5 + (d1 * 1.3 + d2 * .8 * (1. - far)) * bump, 1.); NORMAL_MAP_DEPTH = 1.; ROUGHNESS = clamp(rough + (.5 - a.z) * .35, .1, 1.); SPECULAR = gloss; AO = mix(.5, 1., a.z); EMISSION = accent * glow * pow(max(0., .5 - a.z) * 2., 2.);
	vec3 e = vec3(abs(rp.x), rp.yz) - eye; float ed = length(e); if (ed < eye_r) { ALBEDO = mix(vec3(.01), vec3(.35, .18, .03), smoothstep(eye_r * .45, eye_r * .8, ed)); ROUGHNESS = .08; NORMAL_MAP = vec3(.5, .5, 1.); }
}
