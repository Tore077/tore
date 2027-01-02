shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, shadows_disabled;
// Мәңгі ағаштың тамырымен жүгірген жарық (world/agash.gd): UV.y түйіннен ұяға дейін 0..1, k жарық жеткен жер
uniform float k = 0.; uniform float len = 30.; uniform vec3 tint = vec3(1., .62, .22);
void fragment() {
	float d = (k - UV.y) * len; if (d < 0.) discard;
	float head = exp(-d * .9), run = pow(.5 + .5 * sin(UV.y * len * 1.4 - TIME * 3.2), 3.);
	float f = pow(clamp(abs(dot(normalize(NORMAL), VIEW)), 0., 1.), 1.4);
	ALBEDO = tint * (.30 + .35 * run + 2.6 * head) * f;
}
