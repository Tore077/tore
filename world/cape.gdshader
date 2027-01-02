shader_type spatial;
render_mode cull_disabled, depth_draw_opaque;
#include "res://world/common.gdshaderinc"
// Шапан (tools/world/sew.py): жылдамдыққа қарай артқа ұшады (gust: 0 тыныш, 1 айдаһар үстінде). COLOR: r мойыннан шетіне дейін, g қатпардың қыры
uniform sampler2DArray skins : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 tone : source_color = vec3(.075, .08, .09); uniform vec3 lining : source_color = vec3(.12, .05, .04); uniform vec3 trim : source_color = vec3(.3, .2, .1); uniform float gust = 0.; uniform float top = 1.46; uniform float hide = 0.; uniform float line = 0.;          // hide: жатқан адамның шапаны төсектен шығып тұрмасын
varying vec3 cf;
void vertex() { cf = COLOR.rgb; VERTEX = hide > .5 ? vec3(0.) : drape(VERTEX, COLOR.r, gust, top); }
void fragment() {
	float near = 1. - smoothstep(5., 16., length(VERTEX)); vec4 a = texture(skins, vec3(UV * vec2(4.6, 5.2), 2.)), b = texture(skins, vec3(UV * vec2(.8, .9), 2.)); vec3 n = NORMAL, c = tone; bool back = !FRONT_FACING; if (back) { n = -n; c = lining; }
	float w = mix(b.w, a.w, .6 * near), t = cf.x; c *= mix(.55, 1.45, w) * mix(.42, 1.12, smoothstep(.0, .85, cf.y)) * mix(.86, 1.12, vnoise(UV * vec2(3., 4.)));
	float d = abs(fract(UV.x * 9.) - .5), z = (t - .905) / .05; if (!back && line < .5) { float e = step(0., z) * step(z, 1.) * max(step(abs(z - .5), .5 - d * 1.15) * .9, max(step(z, .10), step(.90, z))); c = mix(c, trim * mix(.6, 1.35, w), e * .75); }          // шетіндегі өрнек
	if (line > .5) { float q = max(cf.b, (t - .93) / .07), f = fwidth(q) + .01, l = smoothstep(.34 - f, .34 + f, q) * (1. - smoothstep(.62 - f, .62 + f, q)) + smoothstep(.76 - f, .76 + f, q); c = mix(c, trim * mix(.65, 1.25, w), clamp(l, 0., 1.)); }          // қос ақ жиек: етегі мен алдыңғы екі шеті
	c = mix(c, vec3(.13, .10, .068) * mix(.30, 1., smoothstep(.0, .05, dot(tone, vec3(.33)))) * mix(.6, 1.3, w), smoothstep(.62, 1.04, t + (vnoise(UV * vec2(5., 7.)) - .5) * .35) * mix(.55, .16, line));          // жолдың шаңы
	vec3 dp1 = dFdx(VERTEX), dp2 = dFdy(VERTEX); vec2 d1 = dFdx(UV), d2 = dFdy(UV); vec3 q1 = cross(dp2, n), q2 = cross(n, dp1), T = q1 * d1.x + q2 * d2.x, B = q1 * d1.y + q2 * d2.y; float k = inversesqrt(max(max(dot(T, T), dot(B, B)), 1e-12));
	vec2 m = (a.xy - .5) * .55 * near + (b.xy - .5) * .35; NORMAL = normalize(n + (T * m.x - B * m.y) * k);
	ALBEDO = c; ROUGHNESS = .94; SPECULAR = .18; AO = mix(.45, 1., cf.y) * (.6 + .4 * a.z); AO_LIGHT_AFFECT = .35; BACKLIGHT = c * .18;
}
