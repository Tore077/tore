shader_type spatial;
render_mode unshaded;
#include "res://world/common.gdshaderinc"
// Есінен шығып кеткен бет: көзі де, аузы да жоқ, тек жылы жарық
varying vec3 mp;
void vertex() { mp = VERTEX; }
void fragment() { float f = pow(clamp(dot(normalize(NORMAL), VIEW), 0., 1.), .7), n = vnoise(mp.xy * 9. + vec2(0., wind.w * .35)) * .6 + vnoise(mp.xy * 23. - wind.w * .4) * .4; ALBEDO = mix(vec3(.42, .17, .04), vec3(.92, .58, .26), f) * (.62 + n * .62); }
