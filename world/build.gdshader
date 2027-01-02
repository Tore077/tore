shader_type spatial;
render_mode depth_draw_opaque;
#include "res://world/common.gdshaderinc"
#include "res://world/photo.gdshaderinc"
// Барлық ғимарат пен зат. Материалдың нөмірі төбенің түсінің альфасында (tools/world/kit.py, LAY).
uniform sampler2DArray skins : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray tiles : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray walls : source_color, filter_linear_mipmap_anisotropic, repeat_enable;          // үйдің материалдары (tools/world/walls.py): түсі + биіктігі
uniform sampler2DArray walls_n : filter_linear_mipmap_anisotropic, repeat_enable;                      // нормаль, көлеңке, бұдыры
uniform sampler2DArray bark : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray bark_n : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D light_map : filter_linear, repeat_disable;
uniform vec3 stone = vec3(1.); uniform vec4 top = vec4(0.); uniform vec4 cave = vec4(0., -9999., 0., 1.); uniform vec3 soil = vec3(.30, .25, .18);
const vec3 BASE[32] = { vec3(.35, .30, .25), vec3(.42, .32, .22), vec3(.60, .55, .50), vec3(.36, .24, .16), vec3(.40, .20, .15), vec3(.44, .33, .23), vec3(.58, .55, .50), vec3(.45, .30, .24), vec3(.48, .46, .43), vec3(.50, .47, .43), vec3(.78, .68, .50), vec3(.92, .94, .97), vec3(.36, .42, .20), vec3(.30, .32, .18), vec3(.42, .34, .25), vec3(.10, .08, .08), vec3(.10), vec3(.05), vec3(.36, .35, .35), vec3(.76, .70, .59), vec3(.56, .47, .29), vec3(.40, .33, .26), vec3(.80, .74, .62), vec3(.66, .80, .90), vec3(.45, .62, .60), vec3(1.), vec3(.82, .76, .65), vec3(.80, .63, .37), vec3(1.), vec3(1.), vec3(1.), vec3(1.) };
const float SIZE[32] = { .9, .8, .5, .8, 2., 1.6, 3.2, 3.3, 7., 4., 5., 6., 2.4, 3., 3., 5., 1., 1., 1.5, 2.8, 1.6, 3., 1.6, 9., 3., 1., .9, .8, 2.2, 2.5, .95, 1.4 };
const float SLOT[32] = { 0., 1., 2., 3., 4., 5., 6., 7., 8., 9., 10., 11., 12., 13., 14., 15., 14., 14., 3., 11., 1., 5., 3., 8., 3., 3., 2., 3., 3., 6., 6., 5. };
const float BUMP[32] = { 1., .8, .8, .8, .8, .9, 1., 1., 1.1, 1., .6, .5, 1., 1., .8, 1., 0., 0., .75, .30, 1.2, 1.2, .5, .5, .12, 0., .6, .65, .10, 1., 1., 1. };
const float RUF[32] = { .6, .9, .95, .7, .7, .82, .9, .86, .92, .95, .95, .7, .95, .95, .95, .9, .1, .9, .48, .93, .96, .95, .62, .16, .06, .5, .92, .34, .82, .92, .97, .88 };
const int WALL[32] = { -1, -1, -1, -1, -1, 3, 2, 4, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, 5, 0, -1, -1, -1, -1, -1, -1, -1, -1, 1, 6, 7 };          // walls.webp ішіндегі қабаты
const float DEEP[8] = { .050, .060, .030, .0, .028, .0, .030, .0 };          // бедерінің тереңдігі, метр
varying vec3 op; varying vec3 wn; varying flat vec3 cu; varying vec4 vc; varying flat float seed; varying vec2 lu; varying float sh_; varying vec3 ww; varying float shut;
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz; seed = hash12(o.xz * .37 + o.y * .11); cu = INSTANCE_CUSTOM.rgb; if (dot(cu, vec3(1.)) < .001) cu = vec3(1.); vc = COLOR; float t = wind.w;
	if (INSTANCE_CUSTOM.w != 0.) { float a = INSTANCE_CUSTOM.w * t, c = cos(a), s = sin(a); VERTEX.xz = vec2(VERTEX.x * c + VERTEX.z * s, -VERTEX.x * s + VERTEX.z * c); NORMAL.xz = vec2(NORMAL.x * c + NORMAL.z * s, -NORMAL.x * s + NORMAL.z * c); }
	vec3 s2 = vec3(dot(MODEL_MATRIX[0].xyz, MODEL_MATRIX[0].xyz), dot(MODEL_MATRIX[1].xyz, MODEL_MATRIX[1].xyz), dot(MODEL_MATRIX[2].xyz, MODEL_MATRIX[2].xyz)); NORMAL = normalize(NORMAL / s2);          // MultiMesh әр түрлі созылғанда нормаль бұзылмауы үшін
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz; wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.)).xyz); if (UV2.x > 0.) { float f = sin(t * 3.1 + w.x * .9 + w.z * .7 + w.y * .8) * .5 + sin(t * 5.7 + w.x * 1.7 - w.y * 1.1) * .3; w += wn * f * UV2.x * (.16 + wind.z * .45) + vec3(wind.x, 0., wind.y) * UV2.x * (.12 + wind.z * .3); VERTEX = (inverse(MODEL_MATRIX) * vec4(w, 1.)).xyz; }
	shut = UV2.y; ww = w; op = VERTEX * vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz)); lu = world_uv(w.xz); sh_ = cloud_shade(w.xz);
}
vec4 pickg(float s, vec2 uv, vec2 dx, vec2 dy) { return s < 7.5 ? textureGrad(skins, vec3(uv, s), dx, dy) : textureGrad(tiles, vec3(uv, s - 8.), dx, dy); }
void fragment() {
	int id = clamp(int(vc.a * 255. + .5), 0, 31); int wl = WALL[id]; vec4 wc = vec4(0.); float sz = 1. / SIZE[id]; vec3 N = normalize(NORMAL); vec3 tint = vc.rgb * 2.; float night = 1. - clamp(sun_dir.y * 6. + .5, 0., 1.);
	vec2 uv = UV * sz, dx = dFdx(uv), dy = dFdy(uv); vec3 q = op * sz, qx = dFdx(q), qy = dFdy(q); vec4 t = vec4(.5, .5, .7, .5); vec3 dp1 = dFdx(VERTEX), dp2 = dFdy(VERTEX); vec2 nm = vec2(0.); vec3 bent = vec3(0.), prx = vec3(1.); vec3 base = BASE[id]; vec3 on = normalize(cross(dFdx(op), dFdy(op))); 
	if (wl >= 0) {          // үйдің материалы: жақында тас пен сабанның бедері шынымен шығып тұрады
		vec2 u1 = dFdx(UV), u2 = dFdy(UV); vec3 a = cross(dp2, N), b = cross(N, dp1), T = a * u1.x + b * u2.x, B = a * u1.y + b * u2.y; float s = sign(dot(cross(dp1, dp2), N)) * inversesqrt(max(max(dot(T, T), dot(B, B)), 1e-20)); T *= s; B *= s;
		float ds = length(VERTEX), dep = DEEP[wl] * (1. - smoothstep(10., 22., ds)); vec2 u = uv;
		if (dep > .001) {
			vec3 vt = vec3(dot(VIEW, T), dot(VIEW, B), max(dot(VIEW, N), .24)); float n = mix(18., 9., smoothstep(2., 14., ds)); vec2 st = -vt.xy / vt.z * dep * sz / n; float ry = 1., h = textureGrad(walls, vec3(u, float(wl)), dx, dy).a, ph = h, pr = 1.;
			for (int i = 0; i < 18; i++) { if (h >= ry || ry <= 0.) break; ph = h; pr = ry; u += st; ry -= 1. / n; h = textureGrad(walls, vec3(u, float(wl)), dx, dy).a; }
			float e = h - ry, f = pr - ph; u -= st * clamp(e / max(e + f, 1e-4), 0., 1.) * step(1e-4, 1. - ry);
		}
		wc = textureGrad(walls, vec3(u, float(wl)), dx, dy); vec4 m = textureGrad(walls_n, vec3(u, float(wl)), dx, dy); t = vec4(m.xy, m.z, clamp(.5 + (.9 - m.w) * 6., 0., 1.)); vec2 e = m.xy * 2. - 1.; bent = T * e.x + B * e.y;
		if (ds < 9. && wl != 0 && wl != 6) {          // тақап қарағанда: тастың түйірі, ағаштың талшығы
			float dd = 1. - smoothstep(3.5, 9., ds), g = wl == 1 || wl == 2 ? 1.7 : wl == 5 ? 1.1 : .9; vec4 z = pickg(wl == 1 || wl == 2 ? 8. : wl == 5 ? 11. : 5., UV * g, dFdx(UV) * g, dFdy(UV) * g); vec2 f = z.xy * 2. - 1.;
			bent += (T * f.x + B * f.y) * .6 * dd; wc.rgb *= mix(1., .56 + z.w * .88, dd * .85); t.z *= mix(1., clamp(z.z * 1.3, 0., 1.), dd * .6);
		}
	} else if (id == 8) {          // жартас, бағана: нағыз жартастың фотосы, үш жақтан, үш масштабпен
		vec3 k = pow(abs(on), vec3(4.)); k /= k.x + k.y + k.z + 1e-5; vec3 rx = dFdx(op), ry = dFdy(op), w = vec3(0.); prx = vec3(1.); vec4 hh = vec4(0.); float o_ = 1.; vec2 f = vec2(1., -1.); vec3 sc = vec3(1. / 13., 1. / 4.2, 1. / 1.5); ivec3 ly = ivec3(12, 9, 9); float ds = length(VERTEX); vec3 on_ = vec3(1., .9 * (1. - smoothstep(90., 260., ds)), .8 * (1. - smoothstep(14., 42., ds)));
		for (int i = 0; i < 3; i++) { if (on_[i] < .01) continue; vec3 p = op * sc[i] + seed * 3.1, px = rx * sc[i], py = ry * sc[i]; vec4 x = prel(ly[i], p.zy * f, px.zy * f, py.zy * f) * k.x + prel(ly[i], p.xz, px.xz, py.xz) * k.y + prel(ly[i], p.xy * f, px.xy * f, py.xy * f) * k.z; vec4 a = pnrm(ly[i], p.zy * f, px.zy * f, py.zy * f), b = pnrm(ly[i], p.xz, px.xz, py.xz), c = pnrm(ly[i], p.xy * f, px.xy * f, py.xy * f); w += (vec3(0., -a.y, a.x) * k.x + vec3(b.x, 0., b.y) * k.y + vec3(c.x, -c.y, 0.) * k.z) * on_[i]; prx *= mix(vec3(1.), mix(vec3(dot(x.rgb, vec3(.33))), x.rgb, .6), on_[i]); o_ *= mix(1., a.z * k.x + b.z * k.y + c.z * k.z, on_[i]); hh += vec4(x.a) * on_[i] / 2.7; }
		float A = dot(rx, rx), B = dot(rx, ry), C = dot(ry, ry); vec2 z = vec2(dot(w, rx), dot(w, ry)); vec2 h = vec2(C * z.x - B * z.y, A * z.y - B * z.x) / max(A * C - B * B, 1e-12); bent = (h.x * dp1 + h.y * dp2) * 1.1; t = vec4(.5, .5, o_, .54); base *= stone;
	} else if (id == 9 || id == 11 || id == 23 || id == 14 || id == 0) {          // тас, қар, мұз: үш жақтан
		vec3 k = pow(abs(on), vec3(4.)); k /= k.x + k.y + k.z + 1e-5; float s = SLOT[id]; vec4 a = pickg(s, q.zy * vec2(1., -1.), qx.zy * vec2(1., -1.), qy.zy * vec2(1., -1.)), b = pickg(s, q.xz, qx.xz, qy.xz), c = pickg(s, q.xy * vec2(1., -1.), qx.xy * vec2(1., -1.), qy.xy * vec2(1., -1.)); t = a * k.x + b * k.y + c * k.z; vec2 e = a.xy * 2. - 1., f = b.xy * 2. - 1., g = c.xy * 2. - 1.; vec3 w = vec3(0., -e.y, e.x) * k.x + vec3(f.x, 0., f.y) * k.y + vec3(g.x, -g.y, 0.) * k.z;
		vec3 rx = dFdx(op), ry = dFdy(op); float A = dot(rx, rx), B = dot(rx, ry), C = dot(ry, ry); vec2 z = vec2(dot(w, rx), dot(w, ry)); vec2 h = vec2(C * z.x - B * z.y, A * z.y - B * z.x) / max(A * C - B * B, 1e-12); bent = h.x * dp1 + h.y * dp2; 
	} else if (id == 21) { vec2 bu = UV * vec2(.22, .16); vec2 bx = dFdx(UV) * vec2(.22, .16), by = dFdy(UV) * vec2(.22, .16); vec4 c = textureGrad(bark, vec3(bu, 1.), bx, by); vec3 n = textureGrad(bark_n, vec3(bu, 1.), bx, by).xyz; t = vec4(n.x, 1. - n.y, c.a, .5); base = mix(base, pow(c.rgb, vec3(1. / 2.2)), .75); nm = (t.xy * 2. - 1.); }
	else if (id == 18 || id == 27) {          // металл: ірі ойдым-шұқыры алыстан, ұсақ бұдыры жақыннан. t.w: ойығы, t.z: тоты (төменде)
		float raw = smoothstep(1.55, 1.15, dot(tint, vec3(.333))), far_ = smoothstep(1., 5., length(VERTEX)); mat2 R = mat2(vec2(.80, .60), vec2(-.60, .80)); vec2 u1 = R * UV * 1.3 + seed * 3., u2 = UV.yx * 5.3 + 7.;
		vec4 z = pickg(8., UV * .24, dFdx(UV) * .24, dFdy(UV) * .24), y = pickg(14., u1, dFdx(u1), dFdy(u1)), x = pickg(8., u2, dFdx(u2), dFdy(u2));
		nm = ((z.xy * 2. - 1.) * .55 * far_ + (y.xy * 2. - 1.) * R * .50 + (x.yx * 2. - 1.) * .32) * raw; t = vec4(.5, .5, y.w * .6 + x.w * .4, .5 + ((z.w - .5) * .55 * far_ + (y.w - .5) * .34 + (x.w - .5) * .22) * raw);
	}
	else if (id != 16 && id != 17) { t = pickg(SLOT[id], uv, dx, dy); nm = t.xy * 2. - 1.; }
	if (nm != vec2(0.)) { vec2 u1 = dFdx(UV), u2 = dFdy(UV); vec3 a = cross(dp2, N), b = cross(N, dp1); vec3 T = a * u1.x + b * u2.x, B = a * u1.y + b * u2.y; float s = sign(dot(cross(dp1, dp2), N)) * inversesqrt(max(max(dot(T, T), dot(B, B)), 1e-20)); bent = (T * nm.x + B * nm.y) * s; }
	if (id == 23) { float dd = 1. - smoothstep(12., 60., length(VERTEX)); if (dd > .01) { vec3 k = pow(abs(on), vec3(4.)); k /= k.x + k.y + k.z + 1e-5; vec4 z = pickg(SLOT[id], q.zy * 5.3, qx.zy * 5.3, qy.zy * 5.3) * k.x + pickg(SLOT[id], q.xz * 5.3, qx.xz * 5.3, qy.xz * 5.3) * k.y + pickg(SLOT[id], q.xy * 5.3, qx.xy * 5.3, qy.xy * 5.3) * k.z; t.w = mix(t.w, t.w * .55 + z.w * .45, dd); t.z = mix(t.z, t.z * z.z * 1.5, dd * .7); bent *= 1. + (z.z - .5) * dd; } }          // жақында ұсақ жарықтары көрінеді
	float bl = length(bent); N = normalize(N + bent * BUMP[id] * min(1., 1.3 / max(bl, .001)));
	float mac = vnoise(op.xz * .31 + op.y * .23 + seed * 40.) * .6 + vnoise(op.xy * .9 + op.z * .7 + seed * 17.) * .4; vec3 var = (id == 26 || id == 28) ? cu : mix(vec3(1.), cu, .75); vec3 c = pow(max(base * tint * var, vec3(0.)), vec3(2.2)); c *= mix(.52, 1.42, t.w) * mix(.74, 1.16, mac); float ao = mix(.45, 1., t.z);
	if (wl >= 0) { float hu = vnoise(op.xz * .23 + op.y * .31 + seed * 23.); c = wc.rgb * pow(max(tint * var, vec3(0.)), vec3(1.6)) * mix(.80, 1.16, mac) * mix(vec3(1.07, 1., .90), vec3(.94, 1., 1.07), hu); ao = t.z; }
	float rough = RUF[id] + (.5 - t.w) * .12, spec = .35, met = 0.; vec3 em = vec3(0.), back = vec3(0.);
	if (id <= 7 || id == 19 || id == 20 || id == 29) { float st = vnoise(vec2(dot(op.xz, vec2(.8, .6)) * 2.6, op.y * .16) + seed * 9.); c *= mix(1., .72, smoothstep(.55, .9, st) * (1. - abs(wn.y))); float g = smoothstep(1.5, .0, op.y + (mac - .5) * 1.6) * step(-6., op.y); c = mix(c, pow(soil, vec3(2.2)) * .8, g * .5 * (1. - smoothstep(.6, .9, wn.y))); }
	if (wl == 0) c *= mix(.70, 1.16, vnoise(vec2(UV.x * 5.3 + seed * 9., UV.y * .55)) * .55 + vnoise(vec2(UV.x * 1.1, UV.y * .9) + seed * 4.) * .45) * mix(.86, 1., smoothstep(.0, .22, abs(fract(UV.y / .62 + vnoise(vec2(UV.x * 2.3, 1.)) * .18) - .5)));          // сабан бау-бау болып төселеді: тегіс беткей емес
	if (id == 20) c = mix(c, dot(c, vec3(.30, .59, .11)) * vec3(1.06, .98, .82), .55 * smoothstep(.40, .74, mac));          // сабанның ескі жері сұр
	if (wl == 1 || wl == 2 || wl == 5) { float g = smoothstep(1.1, .0, op.y + (mac - .5) * 1.5) * step(-6., op.y) * smoothstep(.35, .75, vnoise(op.xz * 1.9 + op.y * 1.3)) * (1. - t.z * .55); c = mix(c, vec3(.070, .088, .030), g * .62 * clamp(top.a * 3., 0., 1.)); }          // түбіндегі мүк
	if (id == 8) c = mix(c, strata(c, ww, wn.y), .6) * prx;
	if (id == 18 || id == 27) {          // темір мен жез: балғаның ізі, сызат, тот. Ашық реңк (болат) тот баспайды
		float st = smoothstep(1.55, 1.15, dot(tint, vec3(.333))), fine = clamp((t.z - .5) * 1.7 + .5, 0., 1.), sc = smoothstep(.80, .97, vnoise(vec2(UV.x * 210. + seed * 7., UV.y * 6.))) * (1. - smoothstep(1.5, 5., length(VERTEX))), old = smoothstep(.40, .78, mac * .50 + (1. - fine) * .52) * st; ao = mix(1., .62 + fine * .5, st);
		if (id == 18) { met = .55; spec = .5; c = mix(c, vec3(.115, .050, .024) * (.6 + fine), old * .62); }
		else { met = .82; spec = .6; c *= 1.05; c = mix(c, c * vec3(.34, .27, .20), old * .75); c = mix(c, vec3(.050, .105, .080), smoothstep(.60, .95, old) * (1. - fine * .6) * .7); }
		c *= .90 + fine * .20; c += c * sc * 1.1; rough = clamp(mix(rough + (fine - .5) * .22, .86, old * .8) - sc * .14, .16, 1.);
	}
	else if (id == 23) { spec = .7; back = vec3(.22, .42, .55) * tint; float f = pow(1. - clamp(dot(N, VIEW), 0., 1.), 3.); c = mix(c, vec3(.72, .86, .95), f * .6); rough = mix(.10, .45, t.w); em = vec3(.05, .12, .18) * f * (1. - night * .7); }
	else if (id == 24) { spec = .9; float f = pow(1. - clamp(dot(N, VIEW), 0., 1.), 2.5); c *= mix(.22, .8, f); back = pow(base * tint, vec3(2.2)) * 1.2; em = pow(base * tint, vec3(2.2)) * (.10 + f * .22) * (1. - night * .85); }
	else if (id == 15) { float k = smoothstep(.42, .12, t.z); em = vec3(1., .24, .03) * k * (2.2 + sin(wind.w * 1.3 + op.x * 2. + op.z * 1.7) * .7); }
	else if (id == 26 || id == 2) back = c * .75;
	else if (id == 16) {          // терезе: қорғасын торлы ұсақ шыны, әр шынысы сәл қисық; артында қараңғы бөлме мен перде
		vec2 u1 = dFdx(UV), u2 = dFdy(UV); vec3 o1 = dFdx(op), o2 = dFdy(op); float det = u1.x * u2.y - u2.x * u1.y; det = abs(det) < 1e-12 ? 1e-12 : det; vec3 Pu = (o1 * u2.y - o2 * u1.y) / det, Pv = (o2 * u1.x - o1 * u2.x) / det; vec2 big = vec2(length(Pu), length(Pv)), w = (UV - .5) * big, e = abs(UV * 2. - 1.);
		vec3 a = cross(dp2, N), b_ = cross(N, dp1), T = a * u1.x + b_ * u2.x, B = a * u1.y + b_ * u2.y; float sg = sign(dot(cross(dp1, dp2), N)) * inversesqrt(max(max(dot(T, T), dot(B, B)), 1e-20)); T *= sg; B *= sg;
		vec2 d = vec2(w.x + w.y * .72, w.x - w.y * .72) / .17, fw = fwidth(d), pane = floor(d), g = abs(fract(d) - .5); float seen = 1. - smoothstep(.22, .55, max(fw.x, fw.y)), h1 = hash12(pane + seed * 91.), h2 = hash12(pane.yx + seed * 57.); float lead = smoothstep(.5 - .055 - fw.x, .5 - .03, g.x); lead = max(lead, smoothstep(.5 - .055 - fw.y, .5 - .03, g.y)) * seen;
		vec3 mid = floor((op - Pu * (UV.x - .5) - Pv * (UV.y - .5)) * 4. + .37); float own = hash12(mid.xz * 1.7 + mid.y * 5.3 + seed * 71.), lit = step(.34, own) * smoothstep(.01, .05, dot(tint, vec3(1.))); vec3 vt = vec3(dot(VIEW, T), dot(VIEW, B), max(dot(VIEW, N), .2)); vec2 in_ = w - vt.xy / vt.z * .55;          // 55 см тереңдегі бөлме
		float side = abs(in_.x) / max(big.x, .01) * 2., fold = .72 + .28 * sin(in_.x * 46. + vnoise(in_ * 3. + seed * 9.) * 4.), drape_ = smoothstep(.52, .60, side + (vnoise(vec2(in_.y * 2., own * 30.)) - .5) * .3) * step(.45, fract(own * 13.7)); vec3 cl = mix(vec3(.17, .13, .085), vec3(.13, .045, .03), step(.6, fract(own * 5.3)));
		c = mix(vec3(.012, .010, .009) + vec3(.030, .020, .012) * vnoise(in_ * 1.6 + own * 40.), cl * fold, drape_ * .85); c = mix(c, vec3(.016, .015, .014), lead); N = normalize(N + (T * (h1 - .5) + B * (h2 - .5)) * .11 * seen * (1. - lead)); rough = mix(mix(.14, .26, h1 * seen), .55, lead); spec = mix(.18 + .34 * h2 * h2, .3, lead); ao = mix(.55, 1., smoothstep(1., .8, max(e.x, e.y)));
		em = pow(tint * .5, vec3(1.6)) * vec3(1., .84, .62) * lit * night * (2.2 + 1.6 * fract(own * 7.9)) * mix(1., .55, smoothstep(.4, 1., length(e))) * (.75 + .5 * vnoise(UV * 5. + seed * 9.)) * mix(1., .18, lead) * mix(1., .55 + .3 * fold, drape_); if (dot(tint, vec3(1.)) < .001) em = vec3(0.);
	} else if (id == 17) { c = vec3(.01); em = pow(tint * .5 * 1.0, vec3(1.7)) * mix(1.6, 5., night) * mix(.42, 1.15, pow(clamp(dot(N, VIEW), 0., 1.), 1.4)) * (1. + .18 * sin(wind.w * 9. + op.y * 3. + seed * 20.)); }
	if (top.a > 0. && id != 1 && id != 2 && id != 16 && id != 17 && id != 26 && id != 27 && id != 24) { float g = smoothstep(.45, .80, wn.y + (mac - .5) * .7 + (t.z - .5) * .25) * top.a * (wl == 3 || wl == 7 ? .18 : wl == 0 || wl == 6 || wl == 4 ? .40 : 1.) * smoothstep(cave.w, cave.w + 3., distance(ww, cave.xyz));          // үңгірдің ішінде мүк пен қар жоқ
		 c = mix(c, pow(top.rgb, vec3(2.2)) * mix(.8, 1.15, t.w), g); rough = mix(rough, .9, g); met *= 1. - g; spec *= 1. - g * .5; }
	float dw = damp * step(cave.w, distance(ww, cave.xyz)) * smoothstep(-.3, .5, wn.y); c *= 1. - dw * .34; rough = mix(rough, rough * .42, dw);          // жаңбырда шатыр мен тас суланып, жылтырайды
	if (shut > .003) { ao *= mix(.085, 1., pow(1. - shut, .85)); spec *= 1. - shut * .8; }          // үңгірдің іші: аспан көрінбеген жерге аспанның жарығы да жетпейді
	ALBEDO = vivid(c, wl >= 0 ? 1.12 : id == 8 ? 1.08 : id == 16 || id == 27 ? 1. : 1.28); NORMAL = N; ROUGHNESS = clamp(rough, .05, 1.); SPECULAR = spec; METALLIC = met; EMISSION = em; BACKLIGHT = back; AO = ao; AO_LIGHT_AFFECT = .25;
}
void light() {
	float s = LIGHT_IS_DIRECTIONAL ? sun_open(texture(light_map, lu).rg) * sh_ : 1.; vec3 l = LIGHT_COLOR * ATTENUATION * s; float nl = dot(NORMAL, LIGHT); DIFFUSE_LIGHT += l * (clamp(nl, 0., 1.) + BACKLIGHT * clamp(-nl * .8 + .15, 0., 1.)) / PI;
	vec3 h = normalize(VIEW + LIGHT); vec3 f0 = mix(vec3(.08 * SPECULAR_AMOUNT), ALBEDO, METALLIC); float r = max(ROUGHNESS, .07); SPECULAR_LIGHT += l * f0 * ggx(clamp(dot(NORMAL, h), 0., 1.), r) * clamp(nl, 0., 1.) * .25;
}
