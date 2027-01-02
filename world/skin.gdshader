shader_type spatial;
render_mode depth_draw_opaque;
#include "res://world/common.gdshaderinc"
// Тері, жүн, мата: сүйекке байланған дененің бастапқы орны (CUSTOM0) бойынша үш жақтан түсіріледі, тігісі көрінбейді.
uniform sampler2DArray skins : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 tone : source_color = vec3(.10, .09, .085); uniform vec3 under : source_color = vec3(.32, .20, .13); uniform vec3 accent : source_color = vec3(.35, .10, .06);
uniform float shave = 0.; uniform float layer = 3.; uniform float size_a = 1.1; uniform float size_b = .32; uniform float bump = 1.; uniform float rough = .55; uniform float gloss = .5; uniform float glow = 0.; uniform vec3 hot = vec3(0.); uniform vec3 eye = vec3(0., -99., 0.); uniform float eye_r = .02; uniform vec3 iris = vec3(.35, .18, .03); uniform float horn = 0.; uniform float ring = 0.;          // ring: мүйіздің жылдық сақинасы, нешеу
varying vec3 rp; varying vec3 rn;
void vertex() { rp = CUSTOM0.xyz; rn = horn > .5 ? NORMAL : COLOR.rgb * 2. - 1.; }
vec4 tri(vec3 p, vec3 k, float l, out vec3 g) {
	vec4 x = texture(skins, vec3(p.zy * vec2(1., -1.), l)), y = texture(skins, vec3(p.xz, l)), z = texture(skins, vec3(p.xy * vec2(1., -1.), l));
	vec2 a = x.xy * 2. - 1., b = y.xy * 2. - 1., c = z.xy * 2. - 1.; g = vec3(0., -a.y, a.x) * k.x + vec3(b.x, 0., b.y) * k.y + vec3(c.x, -c.y, 0.) * k.z; return x * k.x + y * k.y + z * k.z;
}
vec3 to_view(vec3 g, vec3 r, vec3 p) { vec3 rx = dFdx(r), ry = dFdy(r), px = dFdx(p), py = dFdy(p); float a = dot(rx, rx), b = dot(rx, ry), c = dot(ry, ry); vec2 q = vec2(dot(g, rx), dot(g, ry)); vec2 w = vec2(c * q.x - b * q.y, a * q.y - b * q.x) / max(a * c - b * b, 1e-14); return w.x * px + w.y * py; }
void fragment() {
	if (shave > .5 && rp.y < 1.70 && rp.z < -.035) discard;          // бала Ереннің сақалы жоқ
	vec3 n0 = normalize(rn), k = pow(abs(n0), vec3(5.)); k /= k.x + k.y + k.z + 1e-5; vec3 g1, g2; vec4 a = tri(rp / size_a, k, layer, g1), b = tri(rp / size_b, k, layer, g2); float be = horn > .5 ? COLOR.r : COLOR.a; float far = smoothstep(10., 70., length(VERTEX));
	vec3 c = mix(tone, under, smoothstep(.15, .8, be)); float m = vnoise(rp.xz * 1.7 + rp.y) * .6 + vnoise(rp.yz * 4.3) * .4; c = mix(c, accent, smoothstep(.52, .80, m) * .55 * (1. - be)); c *= (.42 + a.w * 1.15) * mix(.6 + b.w * .8, 1., far); c *= mix(.45, 1.1, a.z);
	ALBEDO = c; vec3 v = to_view((g1 * 1.2 + g2 * .7 * (1. - far)) * bump, rp, VERTEX); float vl = length(v); NORMAL = normalize(NORMAL + v * min(1., 1.6 / max(vl, .001))); if (ring > 0.) { float q = pow(be, 1.35) * ring + a.w * .5, fw = fwidth(q), z = fract(q), h = (smoothstep(0., .75, z) - smoothstep(.75, 1., z)) * (1. - smoothstep(.25, .6, fw)) * smoothstep(.95, .55, be); NORMAL = normalize(NORMAL + dent(dFdx(h), dFdy(h), dFdx(VERTEX), dFdy(VERTEX)) * .012); ALBEDO *= mix(1., .50, smoothstep(.70, .95, z) * (1. - smoothstep(.25, .6, fw)) * smoothstep(.95, .55, be)); } ROUGHNESS = clamp(rough + (.5 - a.z) * .35, .1, 1.); SPECULAR = gloss; AO = mix(.5, 1., a.z); EMISSION = accent * glow * pow(max(0., .5 - a.z) * 2., 2.); if (hot.r > 0.) { float w = far * be * (.02 + .10 * smoothstep(.35, .7, b.w)) + pow(smoothstep(.52, .16, a.z), 2.) * smoothstep(.35, .75, vnoise(rp.xz * .9 + rp.y * .7) * .7 + .3 * be) + be * .16 * smoothstep(.62, .30, a.z); EMISSION += hot * w * (.75 + .25 * sin(wind.w * 1.1 + rp.z * .8)); }
	vec3 e = vec3(abs(rp.x), rp.yz) - eye; float ed = length(e) / eye_r; ALBEDO *= mix(.30, 1., smoothstep(1., 1.75, ed));          // қабақтың қара жиегі
	if (ed < 1.) { ALBEDO = mix(vec3(.004), iris, smoothstep(.50, .66, ed)) * mix(1., .30, smoothstep(.0, .75, e.y / eye_r)) * mix(1., .25, smoothstep(.80, 1., ed)); ROUGHNESS = .06; SPECULAR = .7; NORMAL = normalize(NORMAL); AO = 1.; }
}
