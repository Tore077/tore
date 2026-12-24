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
varying vec3 wp; varying float dist; varying float shine;
float texel(ivec2 p) { vec4 t = texelFetch(height_map, clamp(p, ivec2(0), ivec2(6599, 3199)), 0); return (t.r + t.a * 256.) * 255. / 32. - 256.; }
float ground(vec2 w) { vec2 q = (w + WORLD * .5) / 5. - .5; vec2 f = fract(q); ivec2 i = ivec2(floor(q)); return mix(mix(texel(i), texel(i + ivec2(1, 0)), f.x), mix(texel(i + ivec2(0, 1)), texel(i + ivec2(1, 1)), f.x), f.y); }
vec3 gerst(vec2 p, vec2 d, float l, float a, float t, inout vec3 n) { float k = 6.2832 / l, w = sqrt(9.8 * k), f = k * dot(d, p) - w * t; n -= vec3(d.x * k * a * cos(f), 0., d.y * k * a * cos(f)); return vec3(-d.x * a * sin(f) * .6, a * sin(f), -d.y * a * sin(f) * .6); }
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz; vec3 n = vec3(0., 1., 0.);
	if (kind == 0) { dist = distance(CAMERA_POSITION_WORLD, wp); float k = 1. - smoothstep(300., 1500., dist); k *= smoothstep(0., -7., ground(wp.xz)) * (.35 + wind.z); if (k > .001) { vec3 o = gerst(wp.xz, normalize(vec2(.8, .6)), 46., .55 * k, wind.w, n) + gerst(wp.xz, normalize(vec2(.3, .95)), 27., .30 * k, wind.w, n) + gerst(wp.xz, normalize(vec2(-.5, .86)), 15., .15 * k, wind.w, n); wp += o; } VERTEX = (inverse(MODEL_MATRIX) * vec4(wp, 1.)).xyz; }
	dist = distance(CAMERA_POSITION_WORLD, wp); NORMAL = normalize(n);
}
vec2 wn(vec2 p, float s, vec2 v) { return texture(waves, p / s + v * wind.w / s).rg - .5; }
void fragment() {
	vec2 uv = world_uv(wp.xz); vec4 mi = texture(misc_map, uv), lm = texture(light_map, uv); vec2 eg = min(uv, 1. - uv); float inn = smoothstep(.0, .02, min(eg.x, eg.y)); mi.g *= inn; mi.r = mix(1., mi.r, inn); lm = mix(vec4(0., 0., 1., 1.), lm, inn); float dp = max(wp.y - ground(wp.xz), 0.); if (kind == 0 && (uv.x < .001 || uv.y < .001 || uv.x > .999 || uv.y > .999)) dp = 150.;
	float k1 = 1. - smoothstep(20., 260., dist), k2 = 1. - smoothstep(200., 2600., dist); vec2 w;
	if (kind == 2) { vec2 f = UV * vec2(1., 1.); float t = wind.w; vec2 a = texture(waves, vec2(f.x * 1.6, f.y * .11 - t * .16)).rg - .5, b = texture(waves, vec2(f.x * .7 + .3, f.y * .05 - t * .09)).rg - .5; w = (a * .55 + b * .4); vec2 fl = normalize(COLOR.rg * 2. - 1. + 1e-4); w = vec2(w.x * fl.y + w.y * fl.x, -w.x * fl.x + w.y * fl.y); }
	else { float calm = kind == 1 ? .42 : 1.; w = (wn(wp.xz, 7., vec2(.9, .5)) + wn(wp.xz.yx, 11., vec2(-.6, .8))) * .55 * k1 + (wn(wp.xz, 37., vec2(1.6, 1.1)) + wn(wp.xz.yx, 61., vec2(-1.2, 1.7))) * .50 * k2 + (wn(wp.xz, 310., vec2(3., 2.)) + wn(wp.xz.yx, 730., vec2(-2., 4.))) * .34; w *= calm; }
	vec3 n0 = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.)).xyz); if (!FRONT_FACING) n0 = -n0; vec3 n = normalize(vec3(n0.x + w.x, n0.y, n0.z + w.y)); NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.)).xyz);
	float shore = mi.r * mi.r * 600.; vec3 c = mix(shallow, deep, 1. - exp(-dp / murk)); float foam = 0.;
	if (kind == 0) { float ph = shore / 13. + wind.w * .16 + vnoise(wp.xz / 40.) * 1.2; float br = pow(max(0., sin(ph * 6.2832) * .5 + .5), 7.) * smoothstep(48., 4., shore); float nz = vnoise(wp.xz / 1.3 + wind.w * .3) * .5 + vnoise(wp.xz / 4.1 - wind.w * .15) * .5; foam = clamp(br * smoothstep(.35, .7, nz) * 1.3 + smoothstep(1.3, .1, dp) * smoothstep(.35, .62, nz), 0., 1.) * (1. - smoothstep(900., 4200., dist) * .6); float cap = smoothstep(.62, .80, vnoise(wp.xz / 23. + wind.xy * wind.w * .12) * .6 + vnoise(wp.xz / 7. + wind.w * .1) * .4) * wind.z * .5 * k2; foam = max(foam, cap);
		float ice = mi.g; if (ice > .08) { vec2 q = wp.xz / 34. + vnoise(wp.xz / 90.) * 2.; vec2 id = floor(q); float m1 = 9., m2 = 9.; for (int i = 0; i < 9; i++) { vec2 g = id + vec2(float(i % 3), float(i / 3)) - 1.; vec2 r = g + vec2(hash12(g), hash12(g + 17.)) - q; float e = dot(r, r); if (e < m1) { m2 = m1; m1 = e; } else if (e < m2) m2 = e; } float pl = smoothstep(.10 + (1. - ice) * .55, .16 + (1. - ice) * .58, sqrt(m2) - sqrt(m1)); float fw = fwidth(q.x) + fwidth(q.y); pl = mix(pl, ice * .72, smoothstep(.22, .85, fw)); c = mix(c, vec3(.80, .87, .93) * (.82 + .25 * vnoise(wp.xz / 5.)), pl); foam *= 1. - pl; dp = mix(dp, 90., pl); w *= 1. - pl; } }
	else if (kind == 2) foam = smoothstep(.58, .86, vnoise(vec2(UV.x * 7., UV.y * .5 - wind.w * 1.4))) * smoothstep(.75, .98, abs(UV.x * 2. - 1.)) * .5 * k1;
	c = mix(c, vec3(.82, .87, .88), foam); float nv = clamp(dot(NORMAL, VIEW), 0., 1.), fr = .02 + .98 * pow(1. - nv, 5.);
	ALBEDO = c; ALPHA = clamp(max(1. - exp(-dp / (murk * .33)), max(foam, fr * smoothstep(0., .35, dp))), 0., 1.) * smoothstep(0., .12, dp + foam); float rg = mix(.07, .30, smoothstep(120., 4000., dist)); vec3 ddn = dFdx(n), ddm = dFdy(n); rg = sqrt(sqrt(rg * rg * rg * rg + min(.5 * (dot(ddn, ddn) + dot(ddm, ddm)), .10))); ROUGHNESS = mix(rg, .8, foam); SPECULAR = .5; METALLIC = 0.; shine = sun_open(lm.rg) * cloud_shade(wp.xz); AO = mix(1., lm.b, .5);
}
void light() {
	float nl = clamp(dot(NORMAL, LIGHT), 0., 1.), sh = LIGHT_IS_DIRECTIONAL ? shine : 1.; vec3 h = normalize(VIEW + LIGHT); float nh = clamp(dot(NORMAL, h), 0., 1.), f = .02 + .98 * pow(1. - clamp(dot(VIEW, h), 0., 1.), 5.); vec3 l = LIGHT_COLOR * ATTENUATION * sh;
	DIFFUSE_LIGHT += l * nl / PI * .8; SPECULAR_LIGHT += l * min(ggx(nh, max(ROUGHNESS, .11)), 60.) * f * .25;
}
