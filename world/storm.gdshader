shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, shadows_disabled, unshaded;
#include "res://world/common.gdshaderinc"
// Дауыл қабырғасы: төрт қабат бұлт перде, ішінде найзағай. UV.x айнала (км), UV.y биіктік 0..1, UV2.x қабат
uniform sampler3D shape_map : repeat_enable, filter_linear;
varying vec3 wp; varying float d_;
void vertex() { float t = wind.w; vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz; w.xz += NORMAL.xz * (sin(UV.x * 7. + t * .13 + UV2.x * 2.) * 46. + sin(UV.x * 19. - t * .21) * 18.) * (1. - UV.y * .4); VERTEX = w; wp = w; d_ = distance(CAMERA_POSITION_WORLD, w); }
void fragment() {
	float t = wind.w, y = UV.y, l = UV2.x; vec2 q = vec2(UV.x * 1.0 + t * (.012 + l * .004), y * .62 - t * .010); float a = texture(shape_map, vec3(q * vec2(.9, 1.), l * .23 + t * .003)).r, b = texture(shape_map, vec3(q * vec2(3.1, 2.6) + vec2(t * .02, 0.), l * .41 + .3)).r, c = texture(shape_map, vec3(q * vec2(9., 7.) + vec2(t * .05, 0.), .7)).r; float n = a * .55 + b * .30 + c * .15;
	float hill = vnoise(vec2(UV.x * .42 + t * .004, 3.)) * .6 + vnoise(vec2(UV.x * 1.3 - t * .008, 9.)) * .4; float rag = smoothstep(1., .55, y / mix(.52, 1.05, hill) + (n - .5) * .75), base = smoothstep(.0, .05, y + (b - .4) * .05); float k = smoothstep(.20, .62, n + (1. - y) * .26) * rag * base; float day = clamp(sun_dir.y * 5. + .35, .03, 1.); float lit = smoothstep(.25, .85, y + (n - .5) * .9); vec3 col = mix(vec3(.085, .098, .125), vec3(.47, .50, .56), lit * (.35 + a * .9)); col = mix(col, vec3(.92, .62, .42), lit * .35 * (1. - smoothstep(.05, .35, abs(sun_dir.y))));  col *= day;
	float cell = floor(UV.x * .55), tt = floor(t * .9); float h = hash12(vec2(cell, tt)); float ph = fract(t * .9); float fl = step(.90, h) * (exp(-ph * 9.) + .6 * exp(-max(0., ph - .22) * 14.) * step(.22, ph)); float cx = fract(UV.x * .55) - .25 - .5 * hash12(vec2(cell, tt + 3.)); float zig = cx + (vnoise(vec2(y * 9., tt)) - .5) * .16 + (vnoise(vec2(y * 31., tt + 7.)) - .5) * .05; float bolt = smoothstep(.006, .0005, abs(zig)) * smoothstep(.75, .55, y) * step(1.5, l) * step(l, 2.5); col += vec3(.55, .68, 1.) * fl * (exp(-cx * cx * 26.) * (.5 + n) * .9 * exp(-pow((y - .4) * 2.2, 2.)) + bolt * 5.);
	float near = smoothstep(20., 190., d_); ALBEDO = col; ALPHA = clamp(k * mix(.66, .97, y < .5 ? 1. : .8), 0., 1.) * near * mix(1., .55, smoothstep(5000., 15000., d_));
}
