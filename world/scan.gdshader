shader_type spatial;
render_mode cull_disabled, depth_draw_opaque;
#include "res://world/common.gdshaderinc"
#include "res://world/ground.gdshaderinc"
#include "res://world/photo.gdshaderinc"
// Фотосканнан алынған жартас, қойтас, түбір (world/scan.gd). Түсі сол жердің тауына бейімделеді, жерге тиген жері шөппен, қармен жымдасады.
uniform sampler2DArray scan : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray scan_n : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D color_map : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D m1_map : filter_linear_mipmap, repeat_disable;
uniform sampler2D m2_map : filter_linear_mipmap, repeat_disable;
uniform sampler2D normal_map : filter_linear, repeat_disable;
uniform sampler2D light_map : filter_linear, repeat_disable;
const vec3 SMEAN[16] = { vec3(0.1510, 0.1062, 0.0613), vec3(0.1281, 0.0925, 0.0608), vec3(0.1381, 0.0942, 0.0649), vec3(0.1710, 0.1291, 0.0750), vec3(0.1921, 0.1425, 0.0684), vec3(0.1780, 0.1168, 0.0736), vec3(0.1563, 0.0893, 0.0454), vec3(0.1722, 0.0990, 0.0457), vec3(0.1918, 0.1011, 0.0480), vec3(0.0795, 0.0503, 0.0212), vec3(0.0921, 0.0800, 0.0495), vec3(0.1234, 0.0835, 0.0432), vec3(0.1224, 0.0795, 0.0403), vec3(0.0429, 0.0295, 0.0127), vec3(0.1488, 0.0933, 0.0463), vec3(0.1303, 0.0614, 0.0285) };
varying flat vec4 cu; varying vec3 wp; varying vec3 wn; varying float low; varying float dd; varying float sh_;
void vertex() {
	cu = INSTANCE_CUSTOM; wp = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz; vec3 s2 = vec3(dot(MODEL_MATRIX[0].xyz, MODEL_MATRIX[0].xyz), dot(MODEL_MATRIX[1].xyz, MODEL_MATRIX[1].xyz), dot(MODEL_MATRIX[2].xyz, MODEL_MATRIX[2].xyz)); NORMAL = normalize(NORMAL / s2); wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.)).xyz);
	low = wp.y - h_at(wp.xz); dd = distance(CAMERA_POSITION_WORLD, wp); sh_ = cloud_shade(wp.xz);
}
void fragment() {
	float h = hash12(FRAGCOORD.xy), lim = cu.w, big = clamp(lim / 125. * .55, .06, 1.); if (h < (dd - lim * .86) / (lim * .14)) discard;
	float L = floor(cu.x + .5); int l = int(L), kind = int(cu.y + .5); vec4 t = texture(scan, vec3(UV, L)), m = texture(scan_n, vec3(UV, L)); vec2 uv = world_uv(wp.xz); vec4 a = texture(m1_map, uv); vec3 rel = t.rgb / SMEAN[l], ground = texture(color_map, uv).rgb;
	vec3 N = normalize(NORMAL), dp1 = dFdx(VERTEX), dp2 = dFdy(VERTEX); vec2 d1 = dFdx(UV), d2 = dFdy(UV); vec3 q1 = cross(dp2, N), q2 = cross(N, dp1), T = q1 * d1.x + q2 * d2.x, B = q1 * d1.y + q2 * d2.y; float sg = sign(dot(cross(dp1, dp2), N)) * inversesqrt(max(max(dot(T, T), dot(B, B)), 1e-20)); vec2 e = m.xy * 2. - 1.; vec3 bent = (T * e.x + B * e.y) * sg;
	float ao = m.z, near = 1. - smoothstep(14., 60., dd); vec3 w = normalize(wn);
	// жақыннан: тастың өз түйірі (жердегі фотодан), әйтпесе үлкейтілген құз бұлдыр көрінеді
	if (near > .01 && kind < 2) { vec3 k = pow(abs(w), vec3(5.)); k /= k.x + k.y + k.z; vec3 p = wp / 2.3, px = dFdx(p), py = dFdy(p); vec2 f = vec2(1., -1.); vec4 x = prel(9, p.zy * f, px.zy * f, py.zy * f) * k.x + prel(9, p.xz, px.xz, py.xz) * k.y + prel(9, p.xy * f, px.xy * f, py.xy * f) * k.z; rel *= mix(vec3(1.), vec3(dot(x.rgb, vec3(.33))) * mix(.82, 1.12, x.a), near * .8); }
	float mossy = kind == 1 ? 1. : 0.; vec3 own = t.rgb, c;
	float lum = dot(ground, vec3(.3, .59, .11)); vec3 stone = mix(own * clamp(lum / max(dot(SMEAN[l], vec3(.3, .59, .11)), .01), .55, 2.6), ground * rel, .62);          // таудың өз бояуымен
	c = kind == 2 ? own * 1.15 : kind == 1 ? mix(own * 1.5, ground * rel, .25) : stone;
	if (kind == 0) c = mix(c, strata(c, wp, w.y), .30);
	float grass = a.g * (1. - a.a), up = w.y + (t.a - .5) * .5; vec3 pk = patches(wp.xz), turf = mead(vivid(lush(ground, .55), 1.1), pk, 1.) * (.65 + .5 * vnoise(wp.xz * 3.1));
	float on = smoothstep(.70, .92, up + (vnoise(wp.xz * 1.7) - .5) * .35) * grass * smoothstep(.35, 1., big) * (kind == 2 ? .3 : .75); on = max(on, smoothstep(.42, .0, low / big + (vnoise(wp.xz * 2.3) - .5) * .5) * grass * .9);          // жалпақ жерінде шөп, жерге тиген шеті жымдасқан
	c = mix(c, turf, on); float snow = a.a * smoothstep(.25, .62, up + (vnoise(wp.xz * .9) - .5) * .4); c = mix(c, vec3(.80, .84, .90), snow); ao = mix(ao, 1., max(on, snow) * .7);
	c *= mix(.50, 1., smoothstep(-.1, .9, low / big)); float wet = smoothstep(2.4, .2, wp.y) * step(-3., wp.y); wet = max(wet, damp * (1. - snow) * (1. - on) * .75); c *= 1. - wet * .45;
	ALBEDO = clamp(c, 0., 1.); NORMAL = normalize(N + bent * 1.15 * (1. - max(on, snow) * .8)) * (FRONT_FACING ? 1. : -1.); ROUGHNESS = mix(mix(.72, .98, m.w), .35, wet); SPECULAR = .3; AO = ao * mix(.55, 1., smoothstep(-.2, 1.2, low / big)); AO_LIGHT_AFFECT = .30;
}
void light() {
	float s = LIGHT_IS_DIRECTIONAL ? sun_open(texture(light_map, world_uv(wp.xz)).rg) * sh_ : 1.; float nl = clamp(dot(NORMAL, LIGHT), 0., 1.); vec3 l = LIGHT_COLOR * ATTENUATION * s; DIFFUSE_LIGHT += l * nl / PI;
	vec3 h = normalize(VIEW + LIGHT); SPECULAR_LIGHT += l * ggx(clamp(dot(NORMAL, h), 0., 1.), max(ROUGHNESS, .1)) * .03 * nl;
}
