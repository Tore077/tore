shader_type spatial;
render_mode cull_disabled, depth_draw_opaque;
#include "res://world/common.gdshaderinc"
uniform vec3 tone : source_color = vec3(.30, .20, .12); uniform vec3 tip : source_color = vec3(.08, .06, .05); uniform vec3 bar : source_color = vec3(.55, .42, .28); uniform float hair = 0.;
varying vec4 cc;
void vertex() { cc = COLOR; }
void fragment() {
	float x = abs(UV.x * 2. - 1.), t = UV.y; float w = hair > .5 ? 1. - t * .9 : sqrt(clamp(1. - pow(max(t - .72, 0.) / .28, 2.), 0., 1.)) * smoothstep(0., .06, t + .03); float ph = t * 60. - x * 16.; float s = mix(.5, sin(ph * 3.) * .5 + .5, clamp(1.4 - fwidth(ph) * 1.6, 0., 1.));          // алыста қылшығы жыпылықтамайды
	 if (hair > .5) { float q = vnoise(vec2(UV.x * 26. + cc.b * 40., t * 3.)); if (q < .30 + t * .42) discard; } else { if (x > w) discard; float q = t * 7. - x * 1.5 + cc.b * 31., id = floor(q); if (t > .14 && hash12(vec2(id, floor(cc.b * 90.) + step(.5, UV.x) * 7.)) > .55 && x > .45 * w && abs(fract(q) - .5) < .055 * (x / w - .45) / .55) discard; }
	vec3 c = mix(tone, bar, smoothstep(.35, .75, cc.g) * .8); c = mix(c, tip, smoothstep(.62, .95, t) * .8 * (1. - hair)); c *= .70 + s * .24 + cc.b * .24; if (hair < .5) { float bd = smoothstep(.44, .5, abs(fract(t * 3.2 + cc.b) - .5)) * (1. - smoothstep(.8, 1., x)); c = mix(c, tip, bd * .28); c *= mix(1., .80, smoothstep(.55, 1., x / max(w, .05))); }          // көлденең жолақ, қоюлау жиек
	 c *= mix(1.25, .8, smoothstep(.10, .0, x) * (1. - hair) * 1.); ALBEDO = c; if (!FRONT_FACING) NORMAL = -NORMAL; ROUGHNESS = .72; SPECULAR = .3; BACKLIGHT = c * .7; AO = .55 + .45 * t;
}
