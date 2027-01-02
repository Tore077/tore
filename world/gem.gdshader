shader_type spatial;
#include "res://world/common.gdshaderinc"
// Мұз кристалы: түбі қою көк, ұшы ақшыл, ішінде жарықшақ пен көпіршік көрінеді, шетінен жарық өтеді. COLOR.r: 0 түбі, 1 ұшы
uniform vec3 deep : source_color = vec3(.03, .14, .26); uniform vec3 pale : source_color = vec3(.55, .80, .92); uniform float glow = .12;
varying vec3 rp;
void vertex() { rp = VERTEX; }
void fragment() {
	float t = COLOR.r, f = pow(1. - clamp(dot(NORMAL, VIEW), 0., 1.), 2.2); vec3 p = rp + (transpose(mat3(VIEW_MATRIX)) * -VIEW) * .05;          // ішіндегі жарықшақ бетінен тереңірек көрінсін
	float n1 = vnoise(p.xy * 9. + p.z * 7.), n2 = vnoise(p.zy * 23. + p.x * 11.), cr = 1. - smoothstep(0., .05, abs(n1 - .5)), bub = smoothstep(.74, .92, n2), mist = smoothstep(.35, .9, vnoise(p.xz * 4. + p.y * 3.));
	vec3 c = mix(deep, pale, clamp(t * .75 + f * .45 - .05, 0., 1.)); c = mix(c, pale * .95, cr * .35 + bub * .30 + mist * .22); c = mix(c, vec3(.86, .93, .97), smoothstep(.30, .0, t) * .55);          // түбіне қырау қатқан
	ALBEDO = c; ROUGHNESS = mix(.05, .5, smoothstep(.25, .0, t)); SPECULAR = .8; EMISSION = pale * glow * (f + cr * .4 + t * .35); BACKLIGHT = pale * .35; RIM = .4; RIM_TINT = .3;
}
