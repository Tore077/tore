shader_type spatial;
render_mode cull_disabled;
#include "res://world/common.gdshaderinc"
// Адамның шашы, сақалы, қасы, кірпігі, жүн жағасы мен ұзын бұрымы (tools/world/people.py, sew.py)
uniform sampler2D pic : source_color, filter_linear_mipmap_anisotropic, repeat_enable; uniform float rough = .6; uniform vec3 tint = vec3(1.); uniform float hide = 0.;
uniform float sway = 0.; uniform float gust = 0.; uniform float top = 1.46;          // sway: бұрым шапанмен бірге қозғалады
uniform float lids = 0.; uniform mat3 skull = mat3(1.);          // кірпік қабақпен бірге түседі (person.gdshader)
void vertex() { if (sway > .5) VERTEX = drape(VERTEX, COLOR.r, gust, top); if (lids > 0.) VERTEX += skull * ((COLOR.rgb - .5) * .04 * lids); }
void fragment() {
	vec4 c = texture(pic, UV); vec2 sz = vec2(textureSize(pic, 0)); vec2 dx = dFdx(UV) * sz, dy = dFdy(UV) * sz; float lod = max(0., .5 * log2(max(dot(dx, dx), dot(dy, dy))));
	if (hide > .5) discard;
	ALPHA = clamp(c.a * (1. + lod * .30), 0., 1.); ALPHA_SCISSOR_THRESHOLD = .45;          // алыста шаш сиреп кетпесін
	vec3 n = normalize(NORMAL); if (!FRONT_FACING) n = -n; ALBEDO = c.rgb * tint * mix(.55, 1., clamp(dot(n, VIEW) * 1.4, 0., 1.)); NORMAL = normalize(n + VIEW * .25); ROUGHNESS = rough; SPECULAR = .25; BACKLIGHT = c.rgb * tint * .2;
}
