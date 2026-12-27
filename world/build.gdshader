shader_type spatial;
render_mode depth_draw_opaque;
#include "res://world/common.gdshaderinc"
// Барлық ғимарат пен зат. Материалдың нөмірі төбенің түсінің альфасында (tools/world/kit.py, LAY).
uniform sampler2DArray skins : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray tiles : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray bark : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray bark_n : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D light_map : filter_linear, repeat_disable;
uniform vec3 stone = vec3(1.); uniform vec4 top = vec4(0.); uniform vec4 cave = vec4(0., -9999., 0., 1.); uniform vec3 soil = vec3(.30, .25, .18);
const vec3 BASE[29] = { vec3(.35, .30, .25), vec3(.42, .32, .22), vec3(.60, .55, .50), vec3(.36, .24, .16), vec3(.40, .20, .15), vec3(.44, .33, .23), vec3(.58, .55, .50), vec3(.45, .30, .24), vec3(.48, .46, .43), vec3(.50, .47, .43), vec3(.78, .68, .50), vec3(.92, .94, .97), vec3(.36, .42, .20), vec3(.30, .32, .18), vec3(.42, .34, .25), vec3(.10, .08, .08), vec3(.10), vec3(.05), vec3(.36, .35, .35), vec3(.76, .70, .59), vec3(.56, .47, .29), vec3(.40, .33, .26), vec3(.80, .74, .62), vec3(.66, .80, .90), vec3(.45, .62, .60), vec3(1.), vec3(.82, .76, .65), vec3(.88, .66, .28), vec3(1.) };
const float SIZE[29] = { .9, .8, .5, .8, 2., 1.6, 3.7, 3.3, 7., 4., 5., 6., 2.4, 3., 3., 5., 1., 1., 1.5, 3.4, 1.3, 3., 1.6, 9., 3., 1., .9, .8, 2.2 };
const float SLOT[29] = { 0., 1., 2., 3., 4., 5., 6., 7., 8., 9., 10., 11., 12., 13., 14., 15., 14., 14., 3., 11., 1., 5., 3., 8., 3., 3., 2., 3., 3. };
const float BUMP[29] = { 1., .8, .8, .8, .8, .9, 1., 1., 1.1, 1., .6, .5, 1., 1., .8, 1., 0., 0., .35, .30, 1.2, 1.2, .5, .5, .12, 0., .6, .3, .10 };
const float RUF[29] = { .6, .9, .95, .7, .7, .82, .9, .86, .92, .95, .95, .7, .95, .95, .95, .9, .1, .9, .48, .93, .96, .95, .62, .16, .06, .5, .92, .34, .82 };
varying vec3 op; varying vec3 wn; varying flat vec3 cu; varying vec4 vc; varying flat float seed; varying vec2 lu; varying float sh_; varying vec3 ww;
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz; seed = hash12(o.xz * .37 + o.y * .11); cu = INSTANCE_CUSTOM.rgb; vc = COLOR; float t = wind.w;
	if (INSTANCE_CUSTOM.w != 0.) { float a = INSTANCE_CUSTOM.w * t, c = cos(a), s = sin(a); VERTEX.xz = vec2(VERTEX.x * c + VERTEX.z * s, -VERTEX.x * s + VERTEX.z * c); NORMAL.xz = vec2(NORMAL.x * c + NORMAL.z * s, -NORMAL.x * s + NORMAL.z * c); }
	vec3 s2 = vec3(dot(MODEL_MATRIX[0].xyz, MODEL_MATRIX[0].xyz), dot(MODEL_MATRIX[1].xyz, MODEL_MATRIX[1].xyz), dot(MODEL_MATRIX[2].xyz, MODEL_MATRIX[2].xyz)); NORMAL = normalize(NORMAL / s2);          // MultiMesh әр түрлі созылғанда нормаль бұзылмауы үшін
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz; wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.)).xyz); if (UV2.x > 0.) { float f = sin(t * 3.1 + w.x * .9 + w.z * .7 + w.y * .8) * .5 + sin(t * 5.7 + w.x * 1.7 - w.y * 1.1) * .3; w += wn * f * UV2.x * (.16 + wind.z * .45) + vec3(wind.x, 0., wind.y) * UV2.x * (.12 + wind.z * .3); VERTEX = (inverse(MODEL_MATRIX) * vec4(w, 1.)).xyz; }
	ww = w; op = VERTEX * vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz)); lu = world_uv(w.xz); sh_ = cloud_shade(w.xz);
}
vec4 pickg(float s, vec2 uv, vec2 dx, vec2 dy) { return s < 7.5 ? textureGrad(skins, vec3(uv, s), dx, dy) : textureGrad(tiles, vec3(uv, s - 8.), dx, dy); }
void fragment() {
	int id = clamp(int(vc.a * 255. + .5), 0, 28); float sz = 1. / SIZE[id]; vec3 N = normalize(NORMAL); vec3 tint = vc.rgb * 2.; float night = 1. - clamp(sun_dir.y * 6. + .5, 0., 1.);
	vec2 uv = UV * sz, dx = dFdx(uv), dy = dFdy(uv); vec3 q = op * sz, qx = dFdx(q), qy = dFdy(q); vec4 t = vec4(.5, .5, .7, .5); vec3 dp1 = dFdx(VERTEX), dp2 = dFdy(VERTEX); vec2 nm = vec2(0.); vec3 bent = vec3(0.); vec3 base = BASE[id]; vec3 on = normalize(cross(dFdx(op), dFdy(op))); 
	if (id == 8 || id == 9 || id == 11 || id == 23 || id == 14 || id == 0) {          // тас, қар, мұз: үш жақтан
		vec3 k = pow(abs(on), vec3(4.)); k /= k.x + k.y + k.z + 1e-5; float s = SLOT[id]; vec4 a = pickg(s, q.zy * vec2(1., -1.), qx.zy * vec2(1., -1.), qy.zy * vec2(1., -1.)), b = pickg(s, q.xz, qx.xz, qy.xz), c = pickg(s, q.xy * vec2(1., -1.), qx.xy * vec2(1., -1.), qy.xy * vec2(1., -1.)); t = a * k.x + b * k.y + c * k.z; vec2 e = a.xy * 2. - 1., f = b.xy * 2. - 1., g = c.xy * 2. - 1.; vec3 w = vec3(0., -e.y, e.x) * k.x + vec3(f.x, 0., f.y) * k.y + vec3(g.x, -g.y, 0.) * k.z;
		vec3 rx = dFdx(op), ry = dFdy(op); float A = dot(rx, rx), B = dot(rx, ry), C = dot(ry, ry); vec2 z = vec2(dot(w, rx), dot(w, ry)); vec2 h = vec2(C * z.x - B * z.y, A * z.y - B * z.x) / max(A * C - B * B, 1e-12); bent = h.x * dp1 + h.y * dp2; base *= id == 8 ? stone : vec3(1.);
	} else if (id == 21) { vec2 bu = UV * vec2(.22, .16); vec2 bx = dFdx(UV) * vec2(.22, .16), by = dFdy(UV) * vec2(.22, .16); vec4 c = textureGrad(bark, vec3(bu, 1.), bx, by); vec3 n = textureGrad(bark_n, vec3(bu, 1.), bx, by).xyz; t = vec4(n.x, 1. - n.y, c.a, .5); base = mix(base, pow(c.rgb, vec3(1. / 2.2)), .75); nm = (t.xy * 2. - 1.); }
	else if (id != 16 && id != 17) { t = pickg(SLOT[id], uv, dx, dy); nm = t.xy * 2. - 1.; }
	if (nm != vec2(0.)) { vec2 u1 = dFdx(UV), u2 = dFdy(UV); vec3 a = cross(dp2, N), b = cross(N, dp1); vec3 T = a * u1.x + b * u2.x, B = a * u1.y + b * u2.y; float s = sign(dot(cross(dp1, dp2), N)) * inversesqrt(max(max(dot(T, T), dot(B, B)), 1e-20)); bent = (T * nm.x + B * nm.y) * s; }
	if (id == 8 || id == 23) { float dd = 1. - smoothstep(12., 60., length(VERTEX)); if (dd > .01) { vec3 k = pow(abs(on), vec3(4.)); k /= k.x + k.y + k.z + 1e-5; vec4 z = pickg(SLOT[id], q.zy * 5.3, qx.zy * 5.3, qy.zy * 5.3) * k.x + pickg(SLOT[id], q.xz * 5.3, qx.xz * 5.3, qy.xz * 5.3) * k.y + pickg(SLOT[id], q.xy * 5.3, qx.xy * 5.3, qy.xy * 5.3) * k.z; t.w = mix(t.w, t.w * .55 + z.w * .45, dd); t.z = mix(t.z, t.z * z.z * 1.5, dd * .7); bent *= 1. + (z.z - .5) * dd; } }          // жақында ұсақ жарықтары көрінеді
	if (id == 5 || id == 6 || id == 7 || id == 19 || id == 20) {          // жақыннан: тастың түйірі, ағаштың талшығы, шөптің сабағы
		float dd = 1. - smoothstep(5., 22., length(VERTEX)); if (dd > .01) { bool st = id == 6 || id == 19; vec2 mu = UV * (st ? vec2(1.1) : vec2(2.6, .9)); vec2 mx = dFdx(mu), my = dFdy(mu); vec4 z = pickg(st ? 14. : 5., mu, mx, my); t.w = clamp(t.w + (z.w - .5) * .62 * dd, 0., 1.); t.z *= mix(1., .62 + z.z * .62, dd);
			vec2 e = (z.xy * 2. - 1.) * dd * .8; vec2 u1 = dFdx(UV), u2 = dFdy(UV); vec3 a = cross(dp2, N), b = cross(N, dp1); vec3 T = a * u1.x + b * u2.x, B = a * u1.y + b * u2.y; bent += (T * e.x + B * e.y) * sign(dot(cross(dp1, dp2), N)) * inversesqrt(max(max(dot(T, T), dot(B, B)), 1e-20)); }
	}
	float bl = length(bent); N = normalize(N + bent * BUMP[id] * min(1., 1.3 / max(bl, .001)));
	float mac = vnoise(op.xz * .31 + op.y * .23 + seed * 40.) * .6 + vnoise(op.xy * .9 + op.z * .7 + seed * 17.) * .4; vec3 var = (id == 26 || id == 28) ? cu : mix(vec3(1.), cu, .75); vec3 c = pow(max(base * tint * var, vec3(0.)), vec3(2.2)); c *= mix(.52, 1.42, t.w) * mix(.74, 1.16, mac); float ao = mix(.45, 1., t.z);
	float rough = RUF[id] + (.5 - t.w) * .12, spec = .35, met = 0.; vec3 em = vec3(0.), back = vec3(0.);
	if (id <= 7 || id == 19 || id == 20) { float st = vnoise(vec2(dot(op.xz, vec2(.8, .6)) * 2.6, op.y * .16) + seed * 9.); c *= mix(1., .72, smoothstep(.55, .9, st) * (1. - abs(wn.y))); float g = smoothstep(1.5, .0, op.y + (mac - .5) * 1.6) * step(-6., op.y); c = mix(c, pow(soil, vec3(2.2)) * .8, g * .5 * (1. - smoothstep(.6, .9, wn.y))); }
	if (id == 20) {          // сабан: қабат-қабат төселген, ескі жері қоңырқай
		float ro = op.y * 2.1 + vnoise(vec2(dot(op.xz, vec2(.9, .7)) * 3.1, 2.)) * .35, f = fract(ro); float sl = smoothstep(.96, .80, abs(wn.y)), sr = max(vnoise(vec2(dot(op.xz, vec2(.8, .6)) * 1.4, dot(op.xz, vec2(-.6, .8)) * 26.)), vnoise(vec2(dot(op.xz, vec2(.5, -.87)) * 1.4, dot(op.xz, vec2(.87, .5)) * 23.) + 31.)); c *= mix(mix(.22, 1.25, sr), mix(.58, 1.08, smoothstep(.0, .42, f)) * mix(.86, 1.10, hash12(vec2(floor(ro), 4.))), sl); c = mix(c, dot(c, vec3(.30, .59, .11)) * vec3(1.12, .98, .74), .30 + .45 * smoothstep(.42, .72, mac)); }
	if (id == 8) c = strata(c, ww, wn.y);
	if (id == 18) { met = .75; spec = .5; c = mix(c, vec3(.13, .055, .025), smoothstep(.5, .78, mac) * .55); rough = mix(rough, .85, smoothstep(.5, .78, mac)); }
	else if (id == 27) { met = 1.; spec = .6; c *= 1.5; }
	else if (id == 23) { spec = .7; back = vec3(.22, .42, .55) * tint; float f = pow(1. - clamp(dot(N, VIEW), 0., 1.), 3.); c = mix(c, vec3(.72, .86, .95), f * .6); rough = mix(.10, .45, t.w); em = vec3(.05, .12, .18) * f * (1. - night * .7); }
	else if (id == 24) { spec = .9; float f = pow(1. - clamp(dot(N, VIEW), 0., 1.), 2.5); c *= mix(.22, .8, f); back = pow(base * tint, vec3(2.2)) * 1.2; em = pow(base * tint, vec3(2.2)) * (.10 + f * .22) * (1. - night * .85); }
	else if (id == 15) { float k = smoothstep(.42, .12, t.z); em = vec3(1., .24, .03) * k * (2.2 + sin(wind.w * 1.3 + op.x * 2. + op.z * 1.7) * .7); }
	else if (id == 26 || id == 2) back = c * .75;
	else if (id == 16) {
		float lit = step(.34, hash12(floor(op.xz * .55 + op.y * 2.7) + seed * 71.)) * smoothstep(.01, .05, dot(tint, vec3(1.))); vec2 e = abs(UV * 2. - 1.); c = vec3(.010, .012, .016) + c * .02; rough = .09; spec = .75; ao = 1.; em = pow(tint * .5, vec3(1.6)) * lit * night * (2.6 + 1.3 * sin(op.x * 3. + seed * 30.)) * mix(1., .55, smoothstep(.4, 1., length(e))) * (.75 + .5 * vnoise(UV * 5. + seed * 9.)); if (dot(tint, vec3(1.)) < .001) em = vec3(0.);
	} else if (id == 17) { c = vec3(.01); em = pow(tint * .5 * 1.0, vec3(1.7)) * mix(1.6, 5., night) * (1. + .18 * sin(wind.w * 9. + op.y * 3. + seed * 20.)); }
	if (top.a > 0. && id != 16 && id != 17 && id != 26 && id != 27 && id != 24) { float g = smoothstep(.45, .80, wn.y + (mac - .5) * .7 + (t.z - .5) * .25) * top.a * smoothstep(cave.w, cave.w + 3., distance(ww, cave.xyz));          // үңгірдің ішінде мүк пен қар жоқ
		 c = mix(c, pow(top.rgb, vec3(2.2)) * mix(.8, 1.15, t.w), g); rough = mix(rough, .9, g); met *= 1. - g; spec *= 1. - g * .5; }
	ALBEDO = vivid(c, id == 8 || id == 20 ? 1.08 : 1.28); NORMAL = N; ROUGHNESS = clamp(rough, .05, 1.); SPECULAR = spec; METALLIC = met; EMISSION = em; BACKLIGHT = back; AO = ao; AO_LIGHT_AFFECT = .25;
}
void light() {
	float s = LIGHT_IS_DIRECTIONAL ? sun_open(texture(light_map, lu).rg) * sh_ : 1.; vec3 l = LIGHT_COLOR * ATTENUATION * s; float nl = dot(NORMAL, LIGHT); DIFFUSE_LIGHT += l * (clamp(nl, 0., 1.) + BACKLIGHT * clamp(-nl * .8 + .15, 0., 1.)) / PI;
	vec3 h = normalize(VIEW + LIGHT); vec3 f0 = mix(vec3(.08 * SPECULAR_AMOUNT), ALBEDO, METALLIC); float r = max(ROUGHNESS, .07); SPECULAR_LIGHT += l * f0 * ggx(clamp(dot(NORMAL, h), 0., 1.), r) * clamp(nl, 0., 1.) * .25;
}
