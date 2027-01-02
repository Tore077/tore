shader_type spatial;
render_mode depth_draw_opaque;
#include "res://world/common.gdshaderinc"
uniform sampler2DArray bark : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray bark_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D light_map : filter_linear, repeat_disable;
uniform float layer = 0.; uniform vec2 fade = vec2(0., 80.);
varying flat vec4 cu; varying vec3 kp; varying float sh_; varying float dap_; varying float dd; varying vec3 wn;
void vertex() { cu = INSTANCE_CUSTOM; vec3 o = MODEL_MATRIX[3].xyz; float t = wind.w; vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz; float g = sin(t * .9 + o.x * .06 + o.z * .05) * .5 + sin(t * 2.1 + o.x * .11) * .3; w.xz += wind.xy * (g * .55 + .3) * COLOR.r * (.4 + wind.z * 2.2); VERTEX = (inverse(MODEL_MATRIX) * vec4(w, 1.)).xyz; dd = distance(CAMERA_POSITION_WORLD, o); dap_ = dd < 90. ? dapple(w) * (1. - smoothstep(60., 90., dd)) : 0.; kp.xy = world_uv(o.xz); wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.)).xyz); vec3 a = abs(NORMAL.y) < .95 ? vec3(0., 1., 0.) : vec3(1., 0., 0.); TANGENT = normalize(cross(a, NORMAL)); BINORMAL = normalize(cross(NORMAL, TANGENT)); }
void fragment() {
	float h = hash12(FRAGCOORD.xy); if (dd > fade.y - 8. && h < (dd - fade.y + 8.) / 8.) discard; if (dd < fade.x && h > (dd - fade.x + 8.) / 8.) discard;
	vec4 c = texture(bark, vec3(UV, layer)); vec3 a = c.rgb * vec3(1.28, 1.14, .98); if (int(cu.z + .5) == 8) a *= .16; a = mix(a, a * vec3(.62, .85, .42), smoothstep(.2, .9, wn.y + .3) * .5); if (int(cu.z + .5) == 7) a = mix(a, vec3(.86, .9, .95), smoothstep(.45, .8, wn.y));
	ALBEDO = a; NORMAL_MAP = texture(bark_n, vec3(UV, layer)).rgb; NORMAL_MAP_DEPTH = 1.3; ROUGHNESS = .92; SPECULAR = .2; AO = c.a; sh_ = sun_open(texture(light_map, kp.xy).rg) * cloud_shade((kp.xy - .5) * WORLD);
}
void light() { DIFFUSE_LIGHT += LIGHT_COLOR * (LIGHT_IS_DIRECTIONAL ? max(ATTENUATION * sh_, dap_ * 1.5) : ATTENUATION) * clamp(dot(NORMAL, LIGHT), 0., 1.) / PI; }
