shader_type spatial;
render_mode cull_disabled, depth_draw_opaque;
#include "res://world/common.gdshaderinc"
#include "res://world/tint.gdshaderinc"
uniform sampler2DArray leaves : source_color, filter_linear_mipmap_anisotropic, repeat_enable; uniform sampler2DArray leaves_n : filter_linear_mipmap_anisotropic, repeat_enable; uniform float crop = 1.; uniform float rep = 1.;          // rep: алып ағашта сурет ұсағырақ қайталанады
uniform sampler2D light_map : filter_linear, repeat_disable;
uniform float layer = 0.; uniform vec2 fade = vec2(0., 80.);
varying flat vec4 cu; varying vec3 kp; varying float sh_; varying float dap_; varying float dd; varying flat float rnd;
void vertex() {
	cu = INSTANCE_CUSTOM; vec3 o = MODEL_MATRIX[3].xyz; rnd = fract(o.x * .37 + o.z * .73); float t = wind.w; vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz; float g = sin(t * .9 + o.x * .06 + o.z * .05) * .5 + sin(t * 2.1 + o.x * .11) * .3; float f = sin(t * 5.3 + COLOR.g * 40. + w.y * .8);
	w.xz += wind.xy * (g * .55 + .3) * COLOR.r * (.4 + wind.z * 2.2); w += vec3(f, f * .6, -f) * .05 * (.4 + wind.z) * COLOR.r; VERTEX = (inverse(MODEL_MATRIX) * vec4(w, 1.)).xyz; dd = distance(CAMERA_POSITION_WORLD, o); dap_ = dd < 120. ? dapple(w) * (1. - smoothstep(80., 120., dd)) : 0.; kp.xy = world_uv(o.xz);
}
void fragment() {
	vec2 q = crop < 1. ? vec2(.5 - crop * .5 + (fract(COLOR.g * 13.7) - .5) * .16, .10 + fract(COLOR.g * 29.3) * (.72 - crop)) + UV * crop : UV * rep, px = fwidth(q) * 1024.; float lod = max(0., log2(max(px.x, px.y))); vec4 c = texture(leaves, vec3(q, layer), -.4); if (crop < 1.) { vec2 ed = .5 - abs(UV - .5); c.a *= smoothstep(.0, .05, min(ed.x, ed.y) - .13 * vnoise(UV * 11. + COLOR.g * 90.)); }          // жақында жапырақ көзге көрінетіндей ірі: суреттің ортасы ғана алынады, шеті жыртық
	vec2 id = floor(q * 1024. / exp2(floor(lod + .5)) * mix(.72, .55, smoothstep(2., 4., lod))) + floor(COLOR.g * 997.); float hv = hash12(id), fk = smoothstep(1., 3., lod);          // алыста карта тұтас даққа айналмасын: жапырақтың өзіндей түйіршіктенеді
	float h = hash12(FRAGCOORD.xy); if (dd > fade.y - 8. && h < (dd - fade.y + 8.) / 8.) discard; if (dd < fade.x && h > (dd - fade.x + 8.) / 8.) discard; if (c.a < mix(.42, .27 + .36 * hv, fk)) discard;
	vec3 a = leaf_tint(c.rgb, cu.z, rnd) * mix(.40, 1.08, COLOR.b) * mix(.72, 1.22, fract(COLOR.g * 7.7)); a = mix(a, a * vec3(1.30, 1.04, .62), step(.80, fract(COLOR.g * 3.1 + rnd)) * .55);          // әр бұтақтың реңкі бөлек, арасында сарғайғаны бар
	vec3 n = NORMAL, m = texture(leaves_n, vec3(q, layer)).rgb; vec2 t2 = (m.xy - .5) * 2.4;          // әр бұтақшаның өз еңісі мен тереңдігі бар: карта жалпақ көрінбейді
	vec3 dp1 = dFdx(VERTEX), dp2 = dFdy(VERTEX); vec2 d1 = dFdx(UV), d2 = dFdy(UV); vec3 q1 = cross(dp2, n), q2 = cross(n, dp1), T = q1 * d1.x + q2 * d2.x, B = q1 * d1.y + q2 * d2.y; float k = inversesqrt(max(max(dot(T, T), dot(B, B)), 1e-12)); n = normalize(n + (T * t2.x + B * t2.y) * k * .85); a *= mix(.42, 1.08, m.z) * mix(1., .74 + .52 * hash12(id.yx + 7.), fk);
	if (int(cu.z + .5) == 7) { vec3 wn = (INV_VIEW_MATRIX * vec4(n, 0.)).xyz; a = mix(a, vec3(.86, .90, .95), smoothstep(-.25, .35, wn.y + (c.g - .3) * .8) * .92); }
	ALBEDO = a; NORMAL = n; ROUGHNESS = .72; SPECULAR = .22; AO = mix(.35, 1., COLOR.b); AO_LIGHT_AFFECT = .3; sh_ = sun_open(texture(light_map, kp.xy).rg) * cloud_shade((kp.xy - .5) * WORLD);
}
void light() {
	float nl = dot(NORMAL, LIGHT), s = LIGHT_IS_DIRECTIONAL ? sh_ : 1.; vec3 l = LIGHT_COLOR * max(ATTENUATION * s, LIGHT_IS_DIRECTIONAL ? dap_ * 1.3 : 0.); float back = pow(clamp(dot(-VIEW, LIGHT), 0., 1.), 5.);
	DIFFUSE_LIGHT += l * (clamp(nl * .7 + .3, 0., 1.) + vec3(.60, .78, .20) * (clamp(-nl, 0., 1.) * .40 + back * .70)) / PI;
	vec3 h = normalize(VIEW + LIGHT); SPECULAR_LIGHT += l * ggx(clamp(dot(NORMAL, h), 0., 1.), .6) * .012 * clamp(nl, 0., 1.);
}
