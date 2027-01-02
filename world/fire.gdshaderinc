#include "res://world/common.gdshaderinc"
// Барлық от, шам жарқылы: бір ғана MultiMesh. CUSTOM: x түрі (0 жалын, 1 шам), y көлемі, zw түсі.
varying flat vec4 cu; varying flat float sd; varying float dim;
uniform float gain = 1.;          // бірнеше тіл қабаттасса, ағарып кетпесін
uniform float murk = 0.;          // қою тұман: алыстың оты көрінбейді
void vertex() {
	cu = INSTANCE_CUSTOM; vec3 o = MODEL_MATRIX[3].xyz; sd = hash12(o.xz * .71); vec3 to = CAMERA_POSITION_WORLD - o; float d = length(to); float night = 1. - clamp(sun_dir.y * 6. + .5, 0., 1.); vec3 r = normalize(INV_VIEW_MATRIX[0].xyz), u = cu.x > .5 ? normalize(INV_VIEW_MATRIX[1].xyz) : vec3(0., 1., 0.); vec3 p; dim = 1.;
	if (cu.x < .5) { p = o + r * VERTEX.x * cu.y * 1.05 + u * (VERTEX.y * 1.35 + 1.0) * cu.y * 1.25; dim = smoothstep(3500., 2500., d); }
	else { float s = cu.y * (.55 + min(d * .0038, 3.2)); p = o + normalize(to) * .35 + (r * VERTEX.x + u * VERTEX.y) * s; dim = night * smoothstep(9000., 5000., d) * smoothstep(2., 15., d) * mix(1., .45, clamp(d / 2500., 0., 1.)); }
	dim *= exp(-murk * d * .8);
	if (dim <= .004) p = vec3(0., -1e5, 0.); VERTEX = (inverse(MODEL_MATRIX) * vec4(p, 1.)).xyz;
}
void fragment() {
	vec2 p = UV * 2. - 1.;
	if (cu.x < .5) {          // бес тіл: ортасы биік, шеттері аласа, әрқайсысы өзінше тербеледі
		float t = wind.w * 1.9 + sd * 40., k = 0., hot = 0.;
		for (int i = 0; i < 5; i++) {
			float q = float(i) - 2., h = hash12(vec2(sd * 31., q + 7.)), top_ = (1. - abs(q) * .23) * (.80 + .20 * sin(t * (1.3 + h) + q * 2.4)), y = max(1. - UV.y, 0.) / top_; if (y > 1.) continue;
			float n = vnoise(vec2(p.x * 2.6 + h * 9., y * 2.2 - t * 1.7)) * .6 + vnoise(vec2(p.x * 6.5 + h * 5., y * 5. - t * 3.1)) * .4, x = p.x - q * .20 * (1. - y * .55) - (h - .5) * .12 + (n - .5) * .62 * y;
			float w = mix(.30, .03, pow(y, .85)), a = smoothstep(w, w * .1, abs(x)) * smoothstep(1., .62, y + (1. - n) * .30); k = 1. - (1. - k) * (1. - a); hot = max(hot, a * (1. - y * .8));
		}
		k *= smoothstep(0., .09, 1. - UV.y); vec3 c = mix(vec3(1., .16, .015), vec3(1., .74, .28), smoothstep(.12, .80, hot)); 
#ifdef ORT
		// Күндізгі өрт: қабаттасқан тілдер қосылмайды, бірін-бірі жабады, сондықтан ағарып кетпейді
		c = mix(vec3(.62, .045, .004), vec3(1., .27, .018), smoothstep(.03, .42, hot)); c = mix(c, vec3(1., .66, .17), smoothstep(.50, .92, hot)); ALBEDO = c * 1.75 * gain; ALPHA = smoothstep(.02, .55, k) * (.42 + .55 * smoothstep(0., .6, hot)) * dim;
#else
		ALBEDO = c * k * 3.0 * dim * gain;
#endif

	}
	else { float r = length(p); float k = pow(max(0., 1. - r), 3.) * .55 + pow(max(0., 1. - r), 14.) * 2.; float fl = .88 + .12 * sin(wind.w * 7. + sd * 60.); ALBEDO = vec3(1., cu.z, cu.w) * k * dim * fl * .75; }
}
