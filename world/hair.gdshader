shader_type spatial;
render_mode cull_disabled;
// Адамның шашы, сақалы, қасы, кірпігі (tools/world/people.py)
uniform sampler2D pic : source_color, filter_linear_mipmap_anisotropic; uniform float rough = .6; uniform vec3 tint = vec3(1.); uniform float hide = 0.;
void fragment() {
	vec4 c = texture(pic, UV); vec2 sz = vec2(textureSize(pic, 0)); vec2 dx = dFdx(UV) * sz, dy = dFdy(UV) * sz; float lod = max(0., .5 * log2(max(dot(dx, dx), dot(dy, dy))));
	if (hide > .5) discard;
	ALPHA = clamp(c.a * (1. + lod * .30), 0., 1.); ALPHA_SCISSOR_THRESHOLD = .45;          // алыста шаш сиреп кетпесін
	vec3 n = normalize(NORMAL); if (!FRONT_FACING) n = -n; ALBEDO = c.rgb * tint * mix(.55, 1., clamp(dot(n, VIEW) * 1.4, 0., 1.)); NORMAL = normalize(n + VIEW * .25); ROUGHNESS = rough; SPECULAR = .25; BACKLIGHT = c.rgb * tint * .2;
}
