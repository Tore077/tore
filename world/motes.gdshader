shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, shadows_disabled, unshaded;
#include "res://world/common.gdshaderinc"
// Тозаң (күнге қарсы қарағанда жарқырайды) және орманда түскен жапырақ: алғашқы 60-ы
uniform float amount = .5; uniform float leaf = 0.; uniform vec3 lit = vec3(1.);
varying float a_; varying vec2 q_; varying flat float lf; varying flat float r_;
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz; int i = INSTANCE_ID; float id = float(i), r = hash12(vec2(id, 11.)), r2 = hash12(vec2(id, 5.)), t = wind.w, B = 24.; lf = i < 60 ? 1. : 0.; r_ = r2;
	vec3 v = lf > .5 ? vec3(.7, -.75, .4) * mix(.7, 1.3, r) : vec3(.22, -.03, .15) * mix(.5, 1.5, r); vec3 p = o + v * t + vec3(sin(t * (.5 + r) + r * 40.), sin(t * (.4 + r2) + r2 * 30.) * .4, cos(t * (.5 + r2) + r * 20.)) * (lf > .5 ? .8 : .35);
	vec3 c = CAMERA_POSITION_WORLD; p = c + mod(p - c + B * .5, B) - B * .5; float d = distance(p, c); float on = lf > .5 ? step(r, leaf * 1.1 - .1) : step(r, amount);
	vec3 x = INV_VIEW_MATRIX[0].xyz, y = INV_VIEW_MATRIX[1].xyz; float s = lf > .5 ? .045 : mix(.004, .010, r2); if (lf > .5) { float a = t * (1.5 + r * 2.) + r * 30.; x = normalize(vec3(cos(a), sin(a * .7) * .6, sin(a))); y = normalize(cross(x, vec3(sin(a * .6), .8, cos(a * 1.1)))) * .6; }
	vec3 w = p + (x * VERTEX.x + y * VERTEX.y) * s * (1. + d * .05); a_ = on * smoothstep(B * .5, B * .3, d) * smoothstep(.4, 1.6, d); if (lf < .5) a_ *= .14 + pow(max(dot(normalize(p - c), sun_dir.xyz), 0.), 5.) * 1.5; q_ = VERTEX.xy; if (a_ <= .001) w = vec3(0., -1e5, 0.); VERTEX = (inverse(MODEL_MATRIX) * vec4(w, 1.)).xyz;
}
void fragment() { if (lf > .5) { if (abs(q_.y) > 1. - q_.x * q_.x) discard; ALBEDO = mix(vec3(.30, .20, .05), vec3(.20, .28, .06), r_) * (.35 + dot(lit, vec3(.25))); ALPHA = min(a_ * 1.4, 1.); } else { ALBEDO = lit * vec3(.62, .56, .42); ALPHA = clamp(a_ * smoothstep(1., .1, length(q_)), 0., .8); } }
