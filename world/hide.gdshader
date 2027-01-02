shader_type spatial;
render_mode depth_draw_opaque;
#include "res://world/common.gdshaderinc"
// Айдаһардың терісі (денесін tools/world/qabyr.py мүсіндейді). Қабыршағы артқа, аяғында төмен қарайды.
// UV.x: 0 қатпардың түбі, 1 ашық жер. UV.y: 0 дене, 1 аяқ-қол, 2..3 нағыз қабыршақ (түбінен ұшына). COLOR.a: бауыры.
uniform sampler2DArray skins : filter_linear_mipmap_anisotropic, repeat_enable; uniform sampler2D pic : filter_linear_mipmap_anisotropic, repeat_enable;          // тері әжімі; ұсақ қабыршақ (qabyr.py: tile)
uniform vec3 tone : source_color = vec3(.10, .09, .085); uniform vec3 under : source_color = vec3(.32, .20, .13); uniform vec3 accent : source_color = vec3(.35, .10, .06);
uniform vec3 worn : source_color = vec3(.55, .56, .52); uniform vec3 deep : source_color = vec3(.02, .025, .02);          // мүжілген жиегі, қатпардың түбі
uniform float grain = .62; uniform float fold = .95; uniform float bump = 1.; uniform float rough = .5; uniform float gloss = .5; uniform float wear = .6; uniform float sheen = .0; uniform float fine = 3.;          // fine: әжімнің суреті (3 былғары, 5 ағаш)
uniform vec3 hot = vec3(0.);          // қызған жарық: қабыршақтың астынан, қатпардан, тамағынан көрінеді
uniform vec3 dust : source_color = vec3(.8, .88, .95); uniform float dusty = 0.;          // үстіне қонған қырау не мүк
varying vec3 rp; varying vec3 rn;
void vertex() { rp = CUSTOM0.xyz; rn = COLOR.rgb * 2. - 1.; }
vec4 tex(vec2 u, float l) { return l < .5 ? texture(pic, u) : texture(skins, vec3(u, l)); }
// flow 0: ұшы артқа (+z), 1: ұшы төмен (-y)
vec4 tri(vec3 p, vec3 k, float l, float flow, out vec3 g) {
	vec4 x = mix(tex(p.yz + .13, l), tex(p.zy * vec2(1., -1.), l), flow), y = tex(p.xz, l), z = tex(p.xy * vec2(1., -1.) + .37, l); vec2 a = x.xy * 2. - 1., b = y.xy * 2. - 1., c = z.xy * 2. - 1.;
	g = mix(vec3(0., a.x, a.y), vec3(0., -a.y, a.x), flow) * k.x + vec3(b.x, 0., b.y) * k.y + vec3(c.x, -c.y, 0.) * k.z; return x * k.x + y * k.y + z * k.z;
}
vec3 to_view(vec3 g, vec3 r, vec3 p) { vec3 rx = dFdx(r), ry = dFdy(r), px = dFdx(p), py = dFdy(p); float a = dot(rx, rx), b = dot(rx, ry), c = dot(ry, ry); vec2 q = vec2(dot(g, rx), dot(g, ry)); vec2 w = vec2(c * q.x - b * q.y, a * q.y - b * q.x) / max(a * c - b * b, 1e-14); return w.x * px + w.y * py; }
void fragment() {
	vec3 n0 = normalize(rn), k = pow(abs(n0), vec3(6.)); k /= k.x + k.y + k.z + 1e-5; float pl = step(1.5, UV.y), t = clamp(UV.y - 2., 0., 1.), flow = (1. - pl) * clamp(UV.y, 0., 1.), be = COLOR.a, cv = UV.x, far = smoothstep(14., 75., length(VERTEX));
	vec3 g1, g2; vec4 a = tri(rp / grain, k, 0., flow, g1), b = tri(rp / fold, k, fine, flow, g2);          // ұсақ қабыршақ, тері әжімі
	float m = vnoise(rp.xz * 1.1 + rp.y * .7) * .6 + vnoise(rp.yz * 3.1 + 5.) * .4, top = smoothstep(-.1, .85, n0.y) * (1. - be);
	vec3 c = mix(tone, under, smoothstep(.12, .85, be)); c = mix(c, accent, smoothstep(.40, .78, m) * .60 * (1. - be)); c *= mix(1., .62, top * .8);
	float one = mix(a.w, 1., pl * .55), hi = mix(a.z, 1., pl * .6); c *= mix(.66 + one * .62, 1., far) * mix(.82 + b.w * .36, 1., far * .5);
	c = mix(c, worn, wear * (1. - .5 * far) * (pl * smoothstep(.55, 1., t) * (.45 + .55 * b.w) * .75 + (1. - pl) * smoothstep(.70, 1., a.z) * .28 * cv));          // қабыршақтың ұшы мүжіліп, ағарған
	c = mix(c, deep, (1. - smoothstep(.02, .60, cv)) * .80); c = mix(c, deep, pl * (1. - smoothstep(0., .42, t)) * .72); c *= mix(.34, 1.05, smoothstep(0., .55, mix(hi, 1., far * .6)));
	float du = 0.; if (dusty > 0.) { float q = vnoise(rp.xz * 5.3 + rp.y * 2.) * .55 + vnoise(rp.zx * 17. + rp.y * 5.) * .45; du = dusty * smoothstep(.40, .75, q + top * .28 - .18 + (1. - a.z) * .10 * (1. - pl)) * smoothstep(-.15, .45, n0.y) * (1. - be); c = mix(c, dust * (.7 + .5 * b.w), du); }
	ALBEDO = c; vec3 v = to_view((g1 * 1.1 * (1. - pl * .80) + g2 * mix(.32, .55, pl)) * bump * (1. - far * .7), rp, VERTEX); float vl = length(v); NORMAL = normalize(NORMAL + v * min(1., 1.5 / max(vl, .001)));
	ROUGHNESS = clamp(rough + (.5 - hi) * .30 - pl * smoothstep(.5, 1., t) * .10, .12, 1.); SPECULAR = gloss; AO = mix(.35, 1., cv) * mix(.55, 1., hi) * mix(1., mix(.45, 1., smoothstep(0., .5, t)), pl); AO_LIGHT_AFFECT = .35; RIM = sheen; RIM_TINT = .6;
	if (hot.r > 0.) {          // жарықтан көрінген от: демімен бірге күшейіп, әлсірейді
		float n = vnoise(rp.xz * 1.3 + rp.y * .9) * .6 + vnoise(rp.yz * 3.7 + 9.) * .4, zone = clamp(be * 1.1 + smoothstep(.46, .72, n) * .9 + smoothstep(-4.6, -5.4, rp.z) * .15, 0., 1.4), br = .72 + .28 * sin(wind.w * 1.15 - rp.z * .8);
		float gap = (1. - pl) * pow(1. - smoothstep(.0, .42, a.z), 1.6) + pl * pow(1. - smoothstep(.0, .34, t), 2.) * 1.2 + pow(1. - smoothstep(.0, .30, cv), 2.) * .35; EMISSION = hot * (gap * zone * mix(1., .35, far) + far * zone * .05) * br; ALBEDO = mix(ALBEDO, vec3(.01), clamp(gap * zone, 0., 1.) * .8);
	}
	ROUGHNESS = mix(ROUGHNESS, .85, du);
}
