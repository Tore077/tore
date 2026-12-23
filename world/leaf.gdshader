shader_type spatial;
render_mode cull_disabled, depth_draw_opaque;
#include "res://world/common.gdshaderinc"
#include "res://world/tint.gdshaderinc"
uniform sampler2DArray leaves : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D light_map : filter_linear, repeat_disable;
uniform float layer = 0.; uniform vec2 fade = vec2(0., 80.);
varying flat vec4 cu; varying vec3 kp; varying float sh_; varying float dd; varying flat float rnd;
void vertex() {
	cu = INSTANCE_CUSTOM; vec3 o = MODEL_MATRIX[3].xyz; rnd = fract(o.x * .37 + o.z * .73); float t = wind.w; vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz; float g = sin(t * .9 + o.x * .06 + o.z * .05) * .5 + sin(t * 2.1 + o.x * .11) * .3; float f = sin(t * 5.3 + COLOR.g * 40. + w.y * .8);
	w.xz += wind.xy * (g * .55 + .3) * COLOR.r * (.4 + wind.z * 2.2); w += vec3(f, f * .6, -f) * .05 * (.4 + wind.z) * COLOR.r; VERTEX = (inverse(MODEL_MATRIX) * vec4(w, 1.)).xyz; dd = distance(CAMERA_POSITION_WORLD, o); kp.xy = world_uv(o.xz);
}
void fragment() {
	vec4 c = texture(leaves, vec3(UV, layer)); float h = hash12(FRAGCOORD.xy); if (dd > fade.y - 14. && h < (dd - fade.y + 14.) / 14.) discard; if (dd < fade.x && h > (dd - fade.x + 14.) / 14.) discard; if (c.a < .42) discard;
	vec3 a = leaf_tint(c.rgb, cu.z, rnd) * mix(.45, 1.08, COLOR.b); vec3 n = NORMAL; if (int(cu.z + .5) == 7) { vec3 wn = (INV_VIEW_MATRIX * vec4(n, 0.)).xyz; a = mix(a, vec3(.86, .90, .95), smoothstep(-.25, .35, wn.y + (c.g - .3) * .8) * .92); }
	ALBEDO = a; NORMAL = n; ROUGHNESS = .72; SPECULAR = .22; AO = mix(.35, 1., COLOR.b); AO_LIGHT_AFFECT = .3; sh_ = sun_open(texture(light_map, kp.xy).rg) * cloud_shade((kp.xy - .5) * WORLD);
}
void light() {
	float nl = dot(NORMAL, LIGHT), s = LIGHT_IS_DIRECTIONAL ? sh_ : 1.; vec3 l = LIGHT_COLOR * ATTENUATION * s; float back = pow(clamp(dot(-VIEW, LIGHT), 0., 1.), 5.);
	DIFFUSE_LIGHT += l * (clamp(nl * .7 + .3, 0., 1.) + vec3(.65, .85, .25) * (clamp(-nl, 0., 1.) * .28 + back * .55)) / PI;
	vec3 h = normalize(VIEW + LIGHT); SPECULAR_LIGHT += l * ggx(clamp(dot(NORMAL, h), 0., 1.), .6) * .012 * clamp(nl, 0., 1.);
}
