shader_type spatial;
render_mode depth_draw_opaque;
#include "res://world/common.gdshaderinc"
// Аттың жүні: қысқа, жылтыр, бұлшық етін көрсетеді. Дақты боз: денесінде ақшыл дөңгелек дақ, аяғы мен тұмсығы қара (COLOR.a). COLOR.rgb бастапқы нормаль, CUSTOM0 бастапқы орны
uniform sampler2DArray skins : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 tone : source_color = vec3(.5); uniform vec3 net : source_color = vec3(.25); uniform vec3 point : source_color = vec3(.05); uniform float spots = 1.; uniform float sheen = .12; uniform vec3 eye = vec3(0.); uniform float eye_r = .03; uniform vec3 iris : source_color = vec3(.20, .10, .05);
varying vec3 rp; varying vec3 rn;
void vertex() { rp = CUSTOM0.xyz; rn = COLOR.rgb * 2. - 1.; }
vec3 h33(vec3 p) { p = fract(p * vec3(.1031, .1030, .0973)); p += dot(p, p.yxz + 33.33); return fract((p.xxy + p.yxx) * p.zyx); }
float cell(vec3 p) { vec3 i = floor(p), f = fract(p); float d = 1.; for (int x = -1; x <= 1; x++) for (int y = -1; y <= 1; y++) for (int z = -1; z <= 1; z++) { vec3 o = vec3(float(x), float(y), float(z)); d = min(d, length(o + .15 + h33(i + o) * .7 - f)); } return d; }
void fragment() {
	vec3 k = pow(abs(normalize(rn)), vec3(5.)); k /= k.x + k.y + k.z + 1e-5; float far = smoothstep(6., 40., length(VERTEX)), be = COLOR.a;
	vec2 ux = rp.zy * vec2(1., -1.) / .30, uy = rp.xz / .30, uz = rp.xy * vec2(1., -1.) / .30; vec4 fur = texture(skins, vec3(ux, 1.)) * k.x + texture(skins, vec3(uy, 1.)) * k.y + texture(skins, vec3(uz, 1.)) * k.z;
	float head = smoothstep(2.02, 2.30, rp.y - .25 * (rp.z + .9)), m = vnoise(rp.zy * 2.1 + 4.) * .6 + vnoise(rp.zy * 5.3) * .4; vec3 w = vec3(vnoise(rp.zy * 9.), vnoise(rp.zy * 9. + 31.), vnoise(rp.xy * 9. + 7.)) - .5;
	float d = cell((rp + w * .085) / vec3(.088, .080, .095)), dap = smoothstep(.66, .20, d); float body = smoothstep(1.05, 1.35, rp.y) * smoothstep(-.75, -.15, rp.z) * (1. - head) * spots * (.45 + .55 * smoothstep(.35, .65, vnoise(rp.zy * 3.3 + 9.)));          // дағы бөксесі мен бүйірінде ғана, біркелкі емес
	vec3 c = mix(net, tone, mix(smoothstep(.25, .75, m) * .40 + .35, dap * .60 + .40 * m, body * .75)); c = mix(c, tone, head * .55);
	c = mix(c, mix(point, vec3(.105, .088, .086), head), smoothstep(.06, .62, be)); c *= mix(.62 + fur.w * .80, 1., far); c *= mix(1., .62, head * smoothstep(-.02, -.30, rn.y) * .8);          // жақтың асты күңгірт
	float ao = mix(.55, 1., smoothstep(.0, .5, rn.y * .5 + .5)); ALBEDO = c * mix(.8, 1., ao);
	vec2 g = (fur.xy * 2. - 1.) * (1. - far); NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(0., -g.y * .10, g.x * .10, 0.)).xyz); ROUGHNESS = clamp(mix(.50, .62, be) + (.5 - fur.z) * .20, .2, 1.); SPECULAR = .42; AO = ao;
	RIM = sheen; RIM_TINT = .7; if (be > .97) { ROUGHNESS = .38; }
	vec3 e = vec3(abs(rp.x), rp.yz) - eye; float ed = length(e) / eye_r; ALBEDO *= mix(.30, 1., smoothstep(1.02, 1.55, ed));          // қабағының қара жиегі
	if (ed < 1.) { vec3 q = e / eye_r; float pu = length(q.yz * vec2(1.5, .8)); ALBEDO = mix(vec3(.003), iris, smoothstep(.34, .52, pu)) * mix(1., .30, smoothstep(.1, .7, q.y)) * mix(1., .3, smoothstep(.72, .9, pu)); ROUGHNESS = .05; SPECULAR = .8; RIM = 0.; AO = 1.; NORMAL = normalize(NORMAL); vec3 up = normalize((VIEW_MATRIX * vec4(.25, 1., .0, 0.)).xyz + VIEW * 2.4); EMISSION = vec3(.55, .60, .66) * smoothstep(.972, .992, dot(NORMAL, up)) * (1. - far); }
}
