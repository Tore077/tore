shader_type spatial;
render_mode cull_disabled, depth_draw_opaque;
#include "res://world/common.gdshaderinc"
uniform vec3 tone : source_color = vec3(.30, .20, .12); uniform vec3 tip : source_color = vec3(.08, .06, .05); uniform vec3 bar : source_color = vec3(.55, .42, .28); uniform float hair = 0.;
varying vec4 cc;
void vertex() { cc = COLOR; }
void fragment() {
	float x = abs(UV.x * 2. - 1.), t = UV.y; float w = hair > .5 ? 1. - t * .9 : sqrt(clamp(1. - pow(max(t - .72, 0.) / .28, 2.), 0., 1.)) * smoothstep(0., .06, t + .03); float s = sin((t * 60. + x * 14.) * 3.) * .5 + .5; if (hair > .5) { float q = vnoise(vec2(UV.x * 26. + cc.b * 40., t * 3.)); if (q < .30 + t * .42) discard; } else { if (x > w || (x > .82 * w && hash12(vec2(floor(t * 46.), cc.b * 90.)) > .82)) discard; }
	vec3 c = mix(tone, bar, smoothstep(.35, .75, cc.g) * .8); c = mix(c, tip, smoothstep(.62, .95, t) * .8 * (1. - hair)); c *= .72 + s * .22 + cc.b * .22; c *= mix(1.25, .8, smoothstep(.10, .0, x) * (1. - hair) * 1.); ALBEDO = c; if (!FRONT_FACING) NORMAL = -NORMAL; ROUGHNESS = .72; SPECULAR = .3; BACKLIGHT = c * .7; AO = .55 + .45 * t;
}
