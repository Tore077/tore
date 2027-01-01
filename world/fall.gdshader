shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, shadows_disabled, unshaded;
#include "res://world/common.gdshaderinc"
// Ауадағы нәрселер: қар, күл, жаңбыр, шаң, жарқырауық. Камераның айналасындағы қорапта қайталанып тұрады.
uniform float kind = 0.;            // 0 қар, 1 күл, 2 жаңбыр, 3 шаң, 4 жарқырауық, 5 тозаң
uniform float amount = 0.; uniform float day = 1.; uniform vec4 roof = vec4(0., -9999., 0., 1.);          // roof: үңгір (ортасы, радиусы), ішіне жаңбыр жаумайды
varying float a_; varying vec2 q_;
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz; float id = float(INSTANCE_ID); float r = hash12(vec2(id, 3.)), r2 = hash12(vec2(id, 7.)); float t = wind.w; float B = kind == 2. ? 34. : kind == 4. ? 46. : 40.; vec3 v = kind == 0. ? vec3(1.6, -1.7, .9) : kind == 1. ? vec3(1.1, -.75, .8) : kind == 2. ? vec3(9., -26., 5.) : kind == 3. ? vec3(11., -.3, 6.) : vec3(.3, .05, .2); v *= mix(.7, 1.3, r); vec3 p = o + v * t; if (kind != 2.) p += vec3(sin(t * (.7 + r) + r * 40.), sin(t * (.5 + r2) + r2 * 30.) * .6, cos(t * (.6 + r2) + r * 20.)) * (kind == 4. ? 1.6 : .55); vec3 c = CAMERA_POSITION_WORLD; p = c + mod(p - c + B * .5, B) - B * .5; float d = distance(p, c);
	float s = kind == 0. ? mix(.018, .045, r2) : kind == 1. ? mix(.015, .05, r2) : kind == 2. ? .012 : kind == 3. ? mix(.02, .05, r2) : kind == 4. ? .045 : .012; vec3 x = INV_VIEW_MATRIX[0].xyz, y = INV_VIEW_MATRIX[1].xyz; if (kind == 2.) { y = normalize(v) * 40.; x = normalize(cross(y, c - p)); } if (kind == 3.) { y *= .5; x = normalize(v) * 5.; } vec3 w = p + (x * VERTEX.x + y * VERTEX.y) * s;
	a_ = smoothstep(B * .5, B * .32, d) * smoothstep(.5, 2., d) * step(r2, amount) * (kind == 4. ? .5 + .5 * sin(t * (1.2 + r * 2.) + r * 60.) : 1.); q_ = VERTEX.xy; if (a_ <= .001 || distance(p, roof.xyz) < roof.w) w = vec3(0., -1e5, 0.); VERTEX = (inverse(MODEL_MATRIX) * vec4(w, 1.)).xyz;
}
void fragment() { float r = length(q_); float k = kind == 4. ? smoothstep(.20, .06, r) + pow(max(0., 1. - r), 4.) * .45 : smoothstep(1., .2, kind == 2. ? abs(q_.x) : r); vec3 c = kind == 0. ? vec3(.88, .92, .97) : kind == 1. ? vec3(.22, .20, .20) : kind == 2. ? vec3(.62, .68, .76) : kind == 3. ? vec3(.78, .66, .46) : kind == 4. ? vec3(1.9, 2.1, .75) : vec3(.95, .9, .7); ALBEDO = c * (kind == 4. ? 1. : mix(.10, .9, day)); ALPHA = k * a_ * (kind == 2. ? .28 : kind == 3. ? .22 : kind == 5. ? .4 : .85); }
