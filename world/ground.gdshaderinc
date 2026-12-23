// Биіктік картасын оқу (жер, шөп, тасқа ортақ)
uniform sampler2D height_map : filter_nearest, repeat_disable;
float h_texel(ivec2 p) { vec4 t = texelFetch(height_map, clamp(p, ivec2(0), ivec2(6599, 3199)), 0); return (t.r + t.a * 256.) * 255. / 32. - 256.; }
float h_at(vec2 w) { vec2 q = (w + WORLD * .5) / 5. - .5; vec2 f = fract(q); ivec2 i = ivec2(floor(q)); return mix(mix(h_texel(i), h_texel(i + ivec2(1, 0)), f.x), mix(h_texel(i + ivec2(0, 1)), h_texel(i + ivec2(1, 1)), f.x), f.y); }
vec3 h_normal(vec2 w) { return normalize(vec3(h_at(w - vec2(3., 0.)) - h_at(w + vec2(3., 0.)), 6., h_at(w - vec2(0., 3.)) - h_at(w + vec2(0., 3.)))); }
