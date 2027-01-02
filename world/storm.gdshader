shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, shadows_disabled, unshaded;
#include "res://world/common.gdshaderinc"
// Дауыл қабырғасы: төрт қабат бұлт перде, ішінде найзағай. UV.x айнала (км), UV.y биіктік 0..1, UV2.x қабат
uniform sampler3D shape_map : repeat_enable, filter_linear;
uniform vec2 mid = vec2(1., 0.); uniform vec2 ends = vec2(-9., 9.);          // сырттан қарағанда қабырғаның сол және оң шеті (радиан, mid бағытынан): storm.gd
uniform vec4 rounds = vec4(20.);     // әр қабаттың айналма ұзындығы, км
varying vec3 wp; varying float d_; varying vec3 nn;
// Қабырға тұйық шеңбер: басы мен аяғы түйісетін жерде сурет үзілмеуі үшін жиіліктер бүтін айналымға дөңгелектенеді
float len(float l) { return max(rounds[int(l + .5)], 1.); }
float whole(float k, float l) { float n = len(l); return max(round(k * n), 1.) / n; }
float ring(float x, float k, float l, float s) { float n = len(l), a = x / n * 6.28318, r = k * n / 6.28318; return vnoise(vec2(cos(a), sin(a)) * r + s); }
void vertex() { float t = wind.w; vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz; w.xz += NORMAL.xz * (sin(UV.x * whole(1.114, UV2.x) * 6.28318 + t * .13 + UV2.x * 2.) * 46. + sin(UV.x * whole(3.02, UV2.x) * 6.28318 - t * .21) * 18.) * (1. - UV.y * .4); float a1 = whole(1.114, UV2.x) * 6.28318, a2 = whole(3.02, UV2.x) * 6.28318; float sl = (cos(UV.x * a1 + t * .13 + UV2.x * 2.) * 46. * a1 + cos(UV.x * a2 - t * .21) * 18. * a2) * (1. - UV.y * .4) / 1000.;
	nn = NORMAL - vec3(-NORMAL.z, 0., NORMAL.x) * sl; VERTEX = w; wp = w; d_ = distance(CAMERA_POSITION_WORLD, w); }
void fragment() {
	float t = wind.w, y = UV.y, l = UV2.x; float tx = t * (.012 + l * .004), qy = y * 1.15 - t * .010; float a = texture(shape_map, vec3(UV.x * whole(.9, l) + tx, qy, l * .23 + t * .003)).r, b = texture(shape_map, vec3(UV.x * whole(3.1, l) + tx * 3.1 + t * .02, qy * 3.3, l * .41 + .3)).r, c = texture(shape_map, vec3(UV.x * whole(9., l) + tx * 9. + t * .05, qy * 9.6, .7)).r; float n = a * .55 + b * .30 + c * .15;
	float hill = ring(UV.x, .42, l, 3. + t * .004) * .6 + ring(UV.x, 1.3, l, 9. - t * .008) * .4; float rag = smoothstep(1., .55, y / mix(.52, 1.05, hill) + (n - .5) * .75), base = smoothstep(.0, .05, y + (b - .4) * .05); float k = smoothstep(.20, .62, n + (1. - y) * .26) * rag * base; float day = clamp(sun_dir.y * 5. + .35, .03, 1.); float lit = smoothstep(.25, .85, y + (n - .5) * .9); vec3 col = mix(vec3(.085, .098, .125), vec3(.47, .50, .56), lit * (.35 + a * .9)); col = mix(col, vec3(.92, .62, .42), lit * .35 * (1. - smoothstep(.05, .35, abs(sun_dir.y))));
	// Төменгі жағы жалаң сұр түс болып қалмасын: құйып тұрған жаңбырдың жолақтары мен қалың-жұқа тұманы
	// бұлттан төмен қарай жайылған жаңбыр пердесі: кең, жұмсақ, сәл қиғаш. Ұсақ тік сызық жоқ: алыстан ол созылған сурет болып көрінеді
	float low = smoothstep(.70, .12, y), sl = y * .9, r1 = vnoise(vec2(UV.x * whole(1.7, l) + sl * .6, y * .7 + t * .03 + l * 7.)), r2 = vnoise(vec2(UV.x * whole(4.3, l) + sl * 1.4, y * 1.1 + t * .07)), r3 = texture(shape_map, vec3(UV.x * whole(2.1, l) + sl * .25 + t * .006, y * .30 - t * .05, .55 + l * .1)).r; float rain = r1 * .48 + r2 * .12 + r3 * .40;
	col = mix(col, mix(vec3(.15, .175, .215), vec3(.38, .42, .48), smoothstep(.30, .72, rain)), low * .78); col = mix(col, vec3(.40, .45, .51), smoothstep(.10, .0, y) * .55); k = mix(k, smoothstep(.16, .60, rain + .10) * base * mix(.80, .96, r1), low * .85); col *= day;
	float cell = floor(UV.x * whole(.55, l)), tt = floor(t * .9); float h = hash12(vec2(cell, tt)); float ph = fract(t * .9); float fl = step(.90, h) * (exp(-ph * 9.) + .6 * exp(-max(0., ph - .22) * 14.) * step(.22, ph)); float cx = fract(UV.x * whole(.55, l)) - .25 - .5 * hash12(vec2(cell, tt + 3.)); float zig = cx + (vnoise(vec2(y * 9., tt)) - .5) * .16 + (vnoise(vec2(y * 31., tt + 7.)) - .5) * .05; float bolt = smoothstep(.006, .0005, abs(zig)) * smoothstep(.75, .55, y) * step(1.5, l) * step(l, 2.5); col += vec3(.55, .68, 1.) * fl * (exp(-cx * cx * 26.) * (.5 + n) * .9 * exp(-(y - .4) * (y - .4) * 4.84) + bolt * 5.);
	vec2 vd = normalize(CAMERA_POSITION_WORLD.xz - wp.xz); float e_ = abs(dot(vd, normalize(nn.xz))), edge = smoothstep(.02, .62, e_ - (1. - smoothstep(.25, .70, n)) * .34 * (1. - e_));       // бұрылып кететін қыры пышақпен кескендей көрінбесін
	vec2 sv = wp.xz - CAMERA_POSITION_WORLD.xz; float az = atan(mid.x * sv.y - mid.y * sv.x, dot(mid, sv)), so = min(.42, (ends.y - ends.x) * .34), wob = (n - .5) * .55 + (b - .5) * .25; edge *= smoothstep(0., 1., (az - ends.x) / so + wob * .5 - y * .22) * smoothstep(0., 1., (ends.y - az) / so + wob * .5 - y * .22);          // екі шеті жаңбырдай сиреп бітеді
	float near = smoothstep(20., 190., d_) * edge; ALBEDO = col; ALPHA = clamp(k * mix(.66, .97, y < .5 ? 1. : .8), 0., 1.) * near * mix(1., .55, smoothstep(5000., 15000., d_));
}
