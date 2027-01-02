shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, specular_schlick_ggx;
#include "res://world/common.gdshaderinc"
uniform sampler2D height_map : filter_nearest, repeat_disable;
uniform sampler2D light_map : filter_linear, repeat_disable;
uniform sampler2D misc_map : filter_linear, repeat_disable;
uniform sampler2D waves : filter_linear_mipmap_anisotropic, repeat_enable, hint_normal;
uniform int kind = 0;               // 0 теңіз, 1 көл, 2 өзен
uniform vec3 deep : source_color = vec3(.006, .072, .125);
uniform vec3 shallow : source_color = vec3(.045, .40, .38);
uniform float murk = 9.;
uniform sampler2D bog_map : filter_linear, repeat_disable; uniform vec4 bog_box = vec4(0.);          // батпақ (Тұман ойпаты): x0, z0, 1/ені, 1/ұзындығы. Мұнда толқын да, көбік те жоқ, су қара, беті балдыр
varying vec3 wp; varying float dist; varying float shine;
float texel(ivec2 p) { vec4 t = texelFetch(height_map, clamp(p, ivec2(0), ivec2(6599, 3199)), 0); return (t.r + t.a * 256.) * 255. / 32. - 256.; }
float ground(vec2 w) { vec2 q = (w + WORLD * .5) / 5. - .5; vec2 f = fract(q); ivec2 i = ivec2(floor(q)); return mix(mix(texel(i), texel(i + ivec2(1, 0)), f.x), mix(texel(i + ivec2(0, 1)), texel(i + ivec2(1, 1)), f.x), f.y); }
vec3 gerst(vec2 p, vec2 d, float l, float a, float t, inout vec3 n) { float k = 6.2832 / l, w = sqrt(9.8 * k), f = k * dot(d, p) - w * t; n -= vec3(d.x * k * a * cos(f), 0., d.y * k * a * cos(f)); return vec3(-d.x * a * sin(f) * .6, a * sin(f), -d.y * a * sin(f) * .6); }
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz; vec3 n = vec3(0., 1., 0.);
	if (kind == 0) { dist = distance(CAMERA_POSITION_WORLD, wp); float k = 1. - smoothstep(300., 1500., dist); k *= smoothstep(0., -7., ground(wp.xz)) * (.35 + wind.z); if (k > .001) { vec3 o = gerst(wp.xz, normalize(vec2(.8, .6)), 46., .55 * k, wind.w, n) + gerst(wp.xz, normalize(vec2(.3, .95)), 27., .30 * k, wind.w, n) + gerst(wp.xz, normalize(vec2(-.5, .86)), 15., .15 * k, wind.w, n); wp += o; } VERTEX = (inverse(MODEL_MATRIX) * vec4(wp, 1.)).xyz; }
	dist = distance(CAMERA_POSITION_WORLD, wp); NORMAL = normalize(n);
}
// Жағаға дейінгі қашықтық картасы 10 метрлік торда: тегіс қисықпен оқылмаса, көбік үшбұрыш-төртбұрыш болып кесіліп тұрады
float shore_at(vec2 uv) { vec2 n = vec2(textureSize(misc_map, 0)), q = uv * n - .5, f = fract(q), i = q - f; vec2 w0 = (1. - f) * (1. - f) * (1. - f) / 6., w1 = (4. - 6. * f * f + 3. * f * f * f) / 6., w3 = f * f * f / 6., w2 = 1. - w0 - w1 - w3; vec2 g0 = w0 + w1, g1 = w2 + w3, h0 = i - 1. + w1 / g0 + .5, h1 = i + 1. + w3 / g1 + .5; return (texture(misc_map, vec2(h0.x, h0.y) / n).r * g0.x + texture(misc_map, vec2(h1.x, h0.y) / n).r * g1.x) * g0.y + (texture(misc_map, vec2(h0.x, h1.y) / n).r * g0.x + texture(misc_map, vec2(h1.x, h1.y) / n).r * g1.x) * g1.y; }
vec2 wn(vec2 p, float s, vec2 v) { return texture(waves, p / s + v * wind.w / s).rg - .5; }
void fragment() {
	vec2 uv = world_uv(wp.xz); vec4 mi = texture(misc_map, uv), lm = texture(light_map, uv); vec2 eg = min(uv, 1. - uv); float inn = smoothstep(.0, .02, min(eg.x, eg.y)); mi.g *= inn; mi.r = mix(1., mi.r, inn); lm = mix(vec4(0., 0., 1., 1.), lm, inn); float dp = max(wp.y - ground(wp.xz), 0.); if (kind == 0 && (uv.x < .001 || uv.y < .001 || uv.x > .999 || uv.y > .999)) dp = 150.;
	float bog = 0.; vec2 bq = (wp.xz - bog_box.xy) * bog_box.zw; if (bog_box.z > 0. && min(bq.x, bq.y) > 0. && max(bq.x, bq.y) < 1.) bog = smoothstep(.04, .40, texture(bog_map, bq).r); float mk = mix(murk, 1.5, bog);
	float k1 = 1. - smoothstep(20., 260., dist), k2 = 1. - smoothstep(200., 2600., dist); vec2 w;
	if (kind == 2) { vec2 f = UV * vec2(1., 1.); float t = wind.w; vec2 a = texture(waves, vec2(f.x * 1.6, f.y * .11 - t * .16)).rg - .5, b = texture(waves, vec2(f.x * .7 + .3, f.y * .05 - t * .09)).rg - .5; w = (a * .55 + b * .4); vec2 fl = normalize(COLOR.rg * 2. - 1. + 1e-4); w = vec2(w.x * fl.y + w.y * fl.x, -w.x * fl.x + w.y * fl.y); }
	else { float calm = kind == 1 ? .42 : 1.; w = (wn(wp.xz, 7., vec2(.9, .5)) + wn(wp.xz.yx, 11., vec2(-.6, .8))) * .55 * k1 + (wn(wp.xz, 37., vec2(1.6, 1.1)) + wn(wp.xz.yx, 61., vec2(-1.2, 1.7))) * .50 * k2 + (wn(wp.xz, 310., vec2(3., 2.)) + wn(wp.xz.yx, 730., vec2(-2., 4.))) * .34; w *= calm * mix(1., .13, bog); }
	vec3 n0 = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.)).xyz); if (!FRONT_FACING) n0 = -n0; vec3 n = normalize(vec3(n0.x + w.x, n0.y, n0.z + w.y)); NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.)).xyz);
	float low = kind == 2 ? bog * (1. - smoothstep(.10, .45, wp.y)) : 0.;          // өзен батпаққа құйған жерде батпақтың суына айналады
	float sr = kind == 0 ? mix(1., shore_at(uv + (vec2(vnoise(wp.xz / 6.), vnoise(wp.xz / 6. + 31.)) - .5) * 5. / WORLD), inn) : mi.r; float shore = sr * sr * 600.; vec3 c = mix(mix(shallow, deep, 1. - exp(-dp / mk)), mix(vec3(.060, .056, .024), vec3(.010, .015, .010), 1. - exp(-dp / .55)), bog); float foam = 0., weed = 0.;
	if (kind == 0) { float ph = shore / 13. + wind.w * .16 + vnoise(wp.xz / 40.) * 1.2; float br = pow(max(0., sin(ph * 6.2832) * .5 + .5), 7.) * smoothstep(48., 4., shore); float nz = vnoise(wp.xz / 1.3 + wind.w * .3) * .36 + vnoise(wp.xz / 4.1 - wind.w * .15) * .34 + mix(.5, vnoise(wp.xz / .34 + n.xz * 2.5), k1) * .30; float lace = mix(.5, smoothstep(.06, .30, abs(vnoise(wp.xz / .9 + n.xz * 1.5 + wind.w * .1) - .5) + abs(vnoise(wp.xz / .41 - wind.w * .13) - .5) * .6), k1 * .9); foam = clamp(br * smoothstep(.44, .66, nz) * (.45 + lace * .7) + smoothstep(1.3, .1, dp) * smoothstep(.40, .60, nz) * (.4 + lace * .7), 0., 1.) * (1. - smoothstep(900., 4200., dist) * .6); float cap = smoothstep(.62, .80, vnoise(wp.xz / 23. + wind.xy * wind.w * .12) * .6 + vnoise(wp.xz / 7. + wind.w * .1) * .4) * wind.z * .5 * k2; foam = max(foam, cap);
		foam *= 1. - bog; float ice = mi.g; if (ice > .08) { vec2 q = wp.xz / 34. + vnoise(wp.xz / 90.) * 2.; vec2 id = floor(q); float m1 = 9., m2 = 9.; for (int i = 0; i < 9; i++) { vec2 g = id + vec2(float(i % 3), float(i / 3)) - 1.; vec2 r = g + vec2(hash12(g), hash12(g + 17.)) - q; float e = dot(r, r); if (e < m1) { m2 = m1; m1 = e; } else if (e < m2) m2 = e; } float pl = smoothstep(.10 + (1. - ice) * .55, .16 + (1. - ice) * .58, sqrt(m2) - sqrt(m1)); float fw = fwidth(q.x) + fwidth(q.y); pl = mix(pl, ice * .72, smoothstep(.22, .85, fw)); c = mix(c, vec3(.80, .87, .93) * (.82 + .25 * vnoise(wp.xz / 5.)), pl); foam *= 1. - pl; dp = mix(dp, 90., pl); w *= 1. - pl; } }
	else if (kind == 2) foam = smoothstep(.58, .86, vnoise(vec2(UV.x * 7., UV.y * .5 - wind.w * 1.4))) * smoothstep(.75, .98, abs(UV.x * 2. - 1.)) * .5 * k1;
	if (bog > .02 && kind < 2) {          // балдыр: ұсақ жапырақ, шеті үзік-үзік, жақыннан түйір-түйір
		vec2 p = wp.xz; float m = vnoise(p / 19. + 3.) * .50 + vnoise(p / 6.3 + 9.) * .30 + vnoise(p / 1.9) * .14 + vnoise(p / .47) * .06; float fine = 1. - smoothstep(5., 26., dist), lf = vnoise(p * 23.) * .55 + vnoise(p * 47. + 5.) * .45; weed = smoothstep(.505, .535, m + (lf - .5) * .10 * fine) * bog; weed = max(weed, step(.93, hash12(floor(p * 17.))) * smoothstep(.44, .50, m) * fine * bog * step(length(fract(p * 17.) - .5), .42));
		vec3 g = mix(vec3(.040, .064, .014), vec3(.105, .128, .034), vnoise(p / 2.7 + 4.) * .6 + vnoise(p * 1.9) * .4) * mix(1., .55 + lf * .9, fine); c = mix(c, g, weed); w += (vec2(lf, vnoise(p * 23. + 40.)) - .5) * weed * fine * .9; n = normalize(vec3(n0.x + w.x, n0.y, n0.z + w.y)); NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.)).xyz);
	}
	c = mix(c, vec3(.82, .87, .88), foam); float nv = clamp(dot(NORMAL, VIEW), 0., 1.), fr = .02 + .98 * pow(1. - nv, 5.);
	ALBEDO = c; ALPHA = clamp(max(max(1. - exp(-dp / (mk * .33)), weed), max(foam, fr * smoothstep(0., .35, dp))), 0., 1.) * smoothstep(0., .12, dp + foam) * (1. - low); float rg = mix(.07, .30, smoothstep(120., 4000., dist)); vec3 ddn = dFdx(n), ddm = dFdy(n); rg = sqrt(sqrt(rg * rg * rg * rg + min(.5 * (dot(ddn, ddn) + dot(ddm, ddm)), .10))); ROUGHNESS = mix(rg, .8, max(foam, weed)); SPECULAR = mix(.5, .25, weed); METALLIC = 0.; shine = sun_open(lm.rg) * cloud_shade(wp.xz); AO = mix(1., lm.b, .5);
}
void light() {
	float nl = clamp(dot(NORMAL, LIGHT), 0., 1.), sh = LIGHT_IS_DIRECTIONAL ? shine : 1.; vec3 h = normalize(VIEW + LIGHT); float nh = clamp(dot(NORMAL, h), 0., 1.), f = .02 + .98 * pow(1. - clamp(dot(VIEW, h), 0., 1.), 5.); vec3 l = LIGHT_COLOR * ATTENUATION * sh;
	DIFFUSE_LIGHT += l * nl / PI * .8; SPECULAR_LIGHT += l * min(ggx(nh, max(ROUGHNESS, .11)), 60.) * f * .25;
}
