shader_type spatial;
render_mode depth_draw_opaque;
#include "res://world/common.gdshaderinc"
// Қала тұрғыны. CUSTOM: x киім реңкі, y қадам фазасы, z нәсіл (0 адам, 1 элф, 2 гном, 3 гоблин), w жылдамдық
uniform sampler2DArray skins : filter_linear_mipmap, repeat_enable; uniform sampler2D light_map : filter_linear, repeat_disable;
const vec3 DYE[8] = { vec3(.33, .24, .17), vec3(.46, .40, .31), vec3(.26, .30, .25), vec3(.40, .20, .16), vec3(.22, .27, .35), vec3(.52, .46, .36), vec3(.30, .28, .27), vec3(.44, .33, .18) };
const vec3 SKIN[4] = { vec3(.70, .52, .42), vec3(.76, .64, .55), vec3(.66, .47, .38), vec3(.40, .44, .30) }; const vec3 HAIR[4] = { vec3(.24, .17, .12), vec3(.74, .68, .54), vec3(.42, .25, .13), vec3(.14, .12, .11) };
varying flat vec4 cu; varying vec3 rp; varying vec2 id_; varying vec2 lu; varying float sh_;
vec3 rx(vec3 p, vec3 c, float a) { p -= c; float s = sin(a), k = cos(a); return vec3(p.x, p.y * k - p.z * s, p.y * s + p.z * k) + c; }
void vertex() {
	cu = INSTANCE_CUSTOM; rp = VERTEX; id_ = COLOR.rg * 8.; int l = int(id_.x + .5); float ph = cu.y, v = clamp(cu.w / 1.4, 0., 1.); vec3 p = VERTEX, n = NORMAL; float idle = sin(wind.w * 1.3 + cu.x * 40.);
	if (l == 1 || l == 2) { float q = ph + (l == 1 ? 0. : 3.1416); vec3 h = vec3(l == 1 ? .10 : -.10, .92, 0.); float a = sin(q) * .50 * v, k = -(max(0., -sin(q + .95)) * .80 + .05) * v; if (p.y < .50) { p = rx(p, vec3(h.x, .48, -.01), k); n = rx(n, vec3(0.), k); } p = rx(p, h, a); n = rx(n, vec3(0.), a); }
	else if (l == 3 || l == 4) { float q = ph + (l == 3 ? 3.1416 : 0.); vec3 h = vec3(l == 3 ? .18 : -.18, 1.43, 0.); float a = sin(q) * .42 * v + .06 + idle * .03, k = .22 + .20 * v; if (p.y < 1.18) { p = rx(p, vec3(p.x, 1.17, .02), k); n = rx(n, vec3(0.), k); } p = rx(p, h, a); n = rx(n, vec3(0.), a); }
	else { if (id_.y > .6 && id_.y < 1.4) p.z += sin(ph) * .10 * v * (1. - p.y) * sign(p.x); p = rx(p, vec3(0., .95, 0.), -.03 * v + idle * .006); if (p.y > 1.52) p = p; } float bow = clamp(-cu.w, 0., 1.); if (bow > 0.) { if (l != 1 && l != 2) { float a = -.95 * bow * smoothstep(.70, 1.0, p.y + (l > 2 ? 1. : 0.)); p = rx(p, vec3(0., .95, 0.), a); n = rx(n, vec3(0.), a); } } p.y += abs(cos(ph)) * .030 * v; VERTEX = p; NORMAL = n; vec3 w = (MODEL_MATRIX * vec4(p, 1.)).xyz; lu = world_uv(w.xz); sh_ = cloud_shade(w.xz);
}
void fragment() {
	int m = int(id_.y + .5), z = clamp(int(cu.z + .5), 0, 3); float h = fract(cu.x * 7.31), h2 = fract(cu.x * 23.7); vec3 c = m == 0 ? DYE[int(h * 7.99)] : m == 1 ? DYE[int(h2 * 7.99)] * .80 : m == 2 ? vec3(.20, .14, .10) : m == 3 ? SKIN[z] * mix(.72, 1.08, fract(cu.x * 41.)) : m == 4 ? mix(HAIR[z], vec3(.62, .60, .57), step(.82, fract(cu.x * 57.))) * mix(.7, 1.3, h2) : vec3(.16, .11, .08);
	c = mix(vec3(dot(c, vec3(.35, .5, .15))), c, m == 0 || m == 1 ? .72 : 1.); vec4 t = texture(skins, vec3(rp.xy * vec2(2.6, -2.6) + rp.z, m == 4 ? 1. : m == 2 || m == 5 ? 3. : 2.)); c = pow(c, vec3(2.2)); if (m != 3) c *= .55 + t.w * .9; vec3 e = vec3(abs(rp.x), rp.yz) - vec3(.030, 1.678, -.086); if (length(e) < .012) c = vec3(.012); ALBEDO = c; ROUGHNESS = m == 3 ? .6 : .92; SPECULAR = .25; AO = mix(.75, 1., smoothstep(.0, .5, rp.y)); if (m == 3) BACKLIGHT = vec3(.10, .03, .02);
}
void light() { float s = LIGHT_IS_DIRECTIONAL ? sun_open(texture(light_map, lu).rg) * sh_ : 1.; float nl = dot(NORMAL, LIGHT); vec3 h = normalize(VIEW + LIGHT); DIFFUSE_LIGHT += LIGHT_COLOR * ATTENUATION * s * (clamp(nl, 0., 1.) + BACKLIGHT * clamp(.3 - nl, 0., 1.)) / PI; SPECULAR_LIGHT += LIGHT_COLOR * ATTENUATION * s * .08 * SPECULAR_AMOUNT * ggx(clamp(dot(NORMAL, h), 0., 1.), ROUGHNESS) * clamp(nl, 0., 1.) * .25; }
