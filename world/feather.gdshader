shader_type spatial;
render_mode cull_disabled, depth_draw_opaque;
#include "res://world/common.gdshaderinc"
uniform vec3 tone : source_color = vec3(.30, .20, .12); uniform vec3 tip : source_color = vec3(.08, .06, .05); uniform vec3 bar : source_color = vec3(.55, .42, .28); uniform float hair = 0.; uniform float leafy = 0.;          // leafy: ағаш жапырағы
uniform float gloss = 0.; uniform float fleck = 0.;          // gloss: қара қауырсынның жылтыры, fleck: түбіндегі мамықтың ақ талдарының үлесі
uniform float when = -1.; instance uniform float closed = 0.;          // when: 0 жайылған қанат, 1 жиналған қанат, 2 дененің ұсақ қауырсыны, -1 құйрық пен мойын (соңғы екеуі әрқашан көрінеді)
varying vec4 cc;
void vertex() { cc = COLOR; if (when > -.5 && when < 1.5 && abs(when - step(.5, closed)) > .5) VERTEX = vec3(0.); }
void lock(vec2 uv, vec3 pos, bool face, vec3 nrm, out vec3 alb, out vec3 n, out float ao, out bool cut) {          // жал мен сақал: бір карта бір бұрым шаш, әр талының ұзындығы бөлек
	float t = uv.y, sd = cc.g * 97.; float u = (uv.x - .5) * 2. / mix(1., .34, t * t) + sin(t * 4.5 + sd * 3.) * .22 * t; float q = u * 8. + sd * 5. + sin(t * 9. + u * 2.) * .35, id = floor(q), f = abs(fract(q) - .5) * 2.;
	float r = hash12(vec2(id, floor(sd * 7.))), len = (.52 + .48 * r) * (1. - .30 * u * u), th = 1. - smoothstep(len * .55, len, t), far = smoothstep(.24, .7, fwidth(q)); float w = mix(1.2, .62, t) * sqrt(th);
	cut = abs(u) > 1. || f > mix(w, th > .25 ? 1.2 : 0., far);
	vec3 dx = dFdx(pos), dy = dFdy(pos); vec2 ux = dFdx(uv), uy = dFdy(uv); vec3 side = (dx * uy.y - dy * ux.y) * sign(ux.x * uy.y - ux.y * uy.x); side /= max(length(side), 1e-7);
	n = normalize((face ? nrm : -nrm) + side * (fract(q) - .5) * 1.1 * (1. - far) + side * u * .35);
	alb = mix(tone, bar, clamp(r * .55 + t * .45 + (cc.g - .5) * .3, 0., 1.)) * (.72 + .38 * r) * mix(.42, 1., smoothstep(0., .38, t)) * mix(1., .80, f * f * (1. - far)); ao = .40 + .60 * smoothstep(0., .5, t);
}
void fragment() {
	if (hair > .5) { vec3 a, n; float o; bool cut; lock(UV, VERTEX, FRONT_FACING, NORMAL, a, n, o, cut); if (cut) discard; ALBEDO = a; NORMAL = n; AO = o; ROUGHNESS = .52; SPECULAR = .35; BACKLIGHT = a * .55; }
	else if (leafy > .5) {          // ұшы үшкір, шеті тісті, тамырлы жапырақ
		float x = (UV.x * 2. - 1.) * 1.05, t = UV.y, w = sin(3.1416 * pow(clamp(t, 0., 1.), .72)) * .92 + .03; w *= 1. - .10 * abs(fract(t * 13.) - .5) * 2.; if (abs(x) > w) discard;
		float vn = abs(fract(t * 8. - abs(x) * 2.4) - .5), px = fwidth(t * 8.), ve = (1. - smoothstep(.03, .10, vn)) * clamp(1.2 - px * 2., 0., 1.), mid = 1. - smoothstep(.02, .07, abs(x)), o = cc.g;
		vec3 c = mix(tone, bar, clamp(o * .9 + vnoise(UV * 5. + cc.b * 40.) * .25 - .1, 0., 1.)); c = mix(c, tip, smoothstep(.80, .97, o) * .85 + smoothstep(.75, 1., t) * smoothstep(.5, .9, cc.b) * .5); c *= .74 + .34 * cc.b; c = mix(c, c * 1.55, max(ve * .45, mid * .7)); c *= mix(.45, 1., smoothstep(0., .4, t));
		ALBEDO = c; vec3 n = FRONT_FACING ? NORMAL : -NORMAL; NORMAL = normalize(n + dent(0., 0., dFdx(VERTEX), dFdy(VERTEX)) + (VIEW_MATRIX * vec4(0., x * .5, 0., 0.)).xyz); ROUGHNESS = .70; SPECULAR = .20; BACKLIGHT = c * vec3(.9, 1.1, .4); AO = mix(.5, 1., t);
	}
	else {
	if (when > .5) {          // жиналған қанат: тегіс, жиегі ақшыл, түбі үстіндегі қауырсынның көлеңкесінде
		float x = abs(UV.x * 2. - 1.), t = UV.y, w = sqrt(clamp(1. - pow(max(t - .48, 0.) / .52, 1.7), 0., 1.)) * mix(sqrt(clamp(1. - pow(max(.16 - t, 0.) / .17, 2.), 0., 1.)), smoothstep(-.02, .34, t), smoothstep(.70, .80, cc.g)); float fr = vnoise(vec2(t * 46. - x * 15., cc.b * 77. + step(.5, UV.x) * 9.)); if (x > w * (1. - .26 * fr * mix(smoothstep(.1, .5, t), 1., smoothstep(.7, .8, cc.g)))) discard;          // шеті қылшықты
		float ph = t * 95. - x * 22., s = mix(.5, sin(ph * 2.) * .5 + .5, clamp(1.3 - fwidth(ph) * 1.4, 0., 1.)), edge = smoothstep(.62, .96, x / max(w, .05)), lo = 1. - smoothstep(.15, .55, cc.g);
		vec3 c = mix(tone * .80, bar, smoothstep(.25, .8, cc.g) * .75); c = mix(c, tip, lo * smoothstep(.25, .95, t) * .72); c *= .86 + .22 * cc.b + (s - .5) * .10;
		c = mix(c, bar * 1.05, edge * (.16 - .06 * lo)); c *= mix(.62, 1.04, smoothstep(0., .75, t)); c *= mix(.88, 1., smoothstep(0., .05, x)); ALBEDO = c;
		if (gloss > 0. ? dot(NORMAL, VIEW) < 0. : !FRONT_FACING) NORMAL = -NORMAL; NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(0., (UV.x - .5) * .9, 0., 0.)).xyz); ROUGHNESS = mix(.66, .40, gloss); SPECULAR = mix(.32, .50, gloss); BACKLIGHT = c * .25; if (gloss > 0.) SPECULAR *= mix(.12, 1., smoothstep(.1, .6, abs(dot(NORMAL, VIEW)))); AO = mix(.45, 1., smoothstep(0., .6, t));
	}
	else {
	float x = abs(UV.x * 2. - 1.), t = UV.y; float w = sqrt(clamp(1. - pow(max(t - .72, 0.) / .28, 2.), 0., 1.)) * smoothstep(0., .06, t + .03); float ph = t * 60. - x * 16.; float s = mix(.5, sin(ph * 3.) * .5 + .5, clamp(1.4 - fwidth(ph) * 1.6, 0., 1.));          // алыста қылшығы жыпылықтамайды
	if (x > w) discard; float q = t * 7. - x * 1.5 + cc.b * 31., id = floor(q); if (t > .14 && hash12(vec2(id, floor(cc.b * 90.) + step(.5, UV.x) * 7.)) > .55 && x > .45 * w && abs(fract(q) - .5) < .055 * (x / w - .45) / .55) discard;
	vec3 c = mix(tone, bar, smoothstep(.35, .75, cc.g) * .8); c = mix(c, tip, smoothstep(.62, .95, t) * .8); c *= .70 + s * .24 + cc.b * .24; float bd = smoothstep(.44, .5, abs(fract(t * 3.2 + cc.b) - .5)) * (1. - smoothstep(.8, 1., x)); c = mix(c, tip, bd * .28); c *= mix(1., .80, smoothstep(.55, 1., x / max(w, .05)));          // көлденең жолақ, қоюлау жиек
	c *= mix(1.25, .8, smoothstep(.10, .0, x)); if (when > 1.5 && cc.b > 1. - fleck) c = vec3(.45) * (.6 + .4 * t);
	ALBEDO = c; if (gloss > 0. ? dot(NORMAL, VIEW) < 0. : !FRONT_FACING) NORMAL = -NORMAL; ROUGHNESS = mix(.72, .42, gloss); SPECULAR = mix(.3, .50, gloss); if (gloss > 0.) SPECULAR *= mix(.12, 1., smoothstep(.1, .6, abs(dot(NORMAL, VIEW)))); BACKLIGHT = c * .7; AO = .55 + .45 * t;
	}
	}
}
