shader_type spatial;
render_mode cull_disabled, depth_draw_opaque;
#include "res://world/common.gdshaderinc"
// Қанат жарғағы: жұқа, тамырлы, күнге қарсы қарағанда жарық өтеді.
uniform sampler2DArray skins : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 tone : source_color = vec3(.20, .055, .04); uniform vec3 thru : source_color = vec3(1., .26, .10); uniform float flutter = 0.;
uniform float film = 0.; uniform float torn = 0.; uniform vec3 vein : source_color = vec3(.10, .03, .03);          // film: тамырлы, әжімді түрі; torn: шеті тозып, жыртылған
varying vec2 u; varying float side;
void vertex() { u = UV; side = COLOR.r; float t = wind.w; VERTEX.y += sin(t * 17. + UV.x * 40. + UV.y * 9.) * flutter * UV.y * (1. - COLOR.r) * .05; TANGENT = normalize(vec3(1., 0., .001) - NORMAL * NORMAL.x); BINORMAL = cross(NORMAL, TANGENT); }
float line(float n, float w) { return 1. - smoothstep(0., w, abs(n - .5)); }          // шудың ортаңғы сызығы: ирек тамыр
void fragment() {
	vec4 a = texture(skins, vec3(u * vec2(3.2, 1.25), 4.)), b = texture(skins, vec3(u * vec2(11., 4.3) + .3, 3.)); float edge = smoothstep(.93, 1., u.y); vec3 n = NORMAL; if (!FRONT_FACING) n = -n;
	if (film < .5) { ALBEDO = tone * (.35 + a.w * 1.1) * (.7 + b.w * .6) * (1. - edge * .5); NORMAL = n; NORMAL_MAP = vec3(.5 + (a.xy - .5) * 1.4 + (b.xy - .5) * .5, 1.); ROUGHNESS = .62; SPECULAR = .4; BACKLIGHT = thru * (.12 + a.w * .55) * (1. - edge * .4); AO = mix(.6, 1., a.z); }
	else {
		vec2 q = vec2(u.x * 26., u.y * 9.); float w1 = vnoise(q * .55) * 2. - 1., near = smoothstep(.70, 1., side);
		if (torn > 0. && u.x < 1.3) {          // тозған шеті мен бірен-саран тесік
			float r = vnoise(vec2(u.x * 90., u.y * 6.)) * .6 + vnoise(vec2(u.x * 230., 3.)) * .4; if (u.y > 1. - torn * .16 * smoothstep(.45, .85, r) * (1. - near)) discard;
			vec2 c = floor(vec2(u.x * 14., u.y * 5.)), d = fract(vec2(u.x * 14., u.y * 5.)) - .5; float h = hash12(c + 3.7); if (h < torn * .16 && side < .8 && u.y > .30 && u.y < .92) { d += (vec2(hash12(c), hash12(c + 9.)) - .5) * .3; float z = length(d * vec2(1.7, 1.)) + (vnoise(u * vec2(130., 50.)) - .5) * .16; if (z < .11 + h * .9) discard; edge = max(edge, 1. - smoothstep(.11 + h * .9, .20 + h * .9, z)); }
		}
		float t = 1. - side, wb = (vnoise(q * vec2(1.6, 1.3)) - .5) * .55 + (vnoise(q * 3.7 + 5.) - .5) * .16, k1 = u.y * 6.5 - t * 1.25 + wb, k2 = u.y * 15. + t * 1.7 + wb * 2.6;          // тамыр саусақтан қиғаш тарап, ортасына қарай жіңішкереді
		float v1 = line(fract(k1), .060 * (1.25 - t)) * smoothstep(1., .55, t), v2 = line(fract(k2), .075 * (1.2 - t)) * smoothstep(.95, .35, t) * .5 * step(.35, hash12(vec2(floor(k2), floor(u.x * 6.)))), v3 = line(vnoise(q * vec2(4.1, 3.3) + 19. + wb), .05) * .22, ve = clamp(v1 + v2 + v3, 0., 1.) * step(u.x, 1.3);
		float px = fwidth(u.x) * 170., f1 = clamp(1.4 - px, 0., 1.), wr = vnoise(vec2(u.x * 85. + w1 * 1.3, u.y * 5.)) * .6 + vnoise(vec2(u.x * 190. + w1 * 3., u.y * 13.)) * .4 * f1 + mix(.5, 1. - a.z, .5) * .3, hgt = wr * .055 + ve * .020 * f1 - a.z * .012;          // саусақты бойлаған әжім
		vec3 c = mix(tone, tone * 1.55, b.w) * (.62 + .55 * vnoise(q * .33 + 2.) + .22 * wr); c = mix(c, vein, ve * .55); c = mix(c, c * .42, near * .8); c = mix(c, tone * .30, edge * .75);
		ALBEDO = c; NORMAL = normalize(n + dent(dFdx(hgt), dFdy(hgt), dFdx(VERTEX), dFdy(VERTEX)) * (FRONT_FACING ? 1. : 1.)); ROUGHNESS = .52; SPECULAR = .42; BACKLIGHT = thru * (.10 + .50 * vnoise(q * .5 + 4.) * (.6 + .4 * b.w)) * (1. - ve * .62) * (1. - near * .7) * (1. - edge * .5); AO = mix(.55, 1., 1. - near * .6);
	}
}
