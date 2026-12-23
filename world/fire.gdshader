shader_type spatial;
render_mode blend_add, depth_draw_never, cull_disabled, shadows_disabled, unshaded, fog_disabled;
#include "res://world/common.gdshaderinc"
// Барлық от, шам жарқылы: бір ғана MultiMesh. CUSTOM: x түрі (0 жалын, 1 шам), y көлемі, zw түсі.
varying flat vec4 cu; varying flat float sd; varying float dim;
void vertex() {
	cu = INSTANCE_CUSTOM; vec3 o = MODEL_MATRIX[3].xyz; sd = hash12(o.xz * .71); vec3 to = CAMERA_POSITION_WORLD - o; float d = length(to); float night = 1. - clamp(sun_dir.y * 6. + .5, 0., 1.); vec3 r = normalize(INV_VIEW_MATRIX[0].xyz), u = cu.x > .5 ? normalize(INV_VIEW_MATRIX[1].xyz) : vec3(0., 1., 0.); vec3 p; dim = 1.;
	if (cu.x < .5) { p = o + r * VERTEX.x * cu.y * 1.05 + u * (VERTEX.y * 1.35 + 1.0) * cu.y * 1.25; dim = smoothstep(3500., 2500., d); }
	else { float s = cu.y * (.55 + min(d * .0038, 3.2)); p = o + normalize(to) * .35 + (r * VERTEX.x + u * VERTEX.y) * s; dim = night * smoothstep(9000., 5000., d) * smoothstep(1.2, 5., d) * mix(1., .45, clamp(d / 2500., 0., 1.)); }
	if (dim <= .001) p = vec3(0., -1e5, 0.); VERTEX = (inverse(MODEL_MATRIX) * vec4(p, 1.)).xyz;
}
void fragment() {
	vec2 p = UV * 2. - 1.; if (cu.x < .5) { float y = UV.y; float yy = clamp(1. - y, 0., 1.); float t = wind.w * 1.9 + sd * 40.; float n = vnoise(vec2(p.x * 2.4 + sd * 9., yy * 2.6 - t * 1.7)) * .6 + vnoise(vec2(p.x * 5.5, yy * 5.5 - t * 3.1)) * .4; float w = mix(.62, .10, pow(yy, .9)); float k = smoothstep(w, w * .15, abs(p.x + (n - .5) * .9 * yy)) * smoothstep(0., .10, yy) * smoothstep(1., .45, yy + (1. - n) * .55); vec3 c = mix(vec3(1., .20, .02), vec3(1., .78, .32), smoothstep(.2, .95, k + n * .2 - yy * .35)); ALBEDO = c * k * 3.4 * dim; }
	else { float r = length(p); float k = pow(max(0., 1. - r), 3.) * .55 + pow(max(0., 1. - r), 14.) * 2.; float fl = .88 + .12 * sin(wind.w * 7. + sd * 60.); ALBEDO = vec3(1., cu.z, cu.w) * k * dim * fl * .75; }
}
