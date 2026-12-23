// Жапырақ реңктері: rgb және өз түсін қаншалық алмастыратыны
const vec4 TINT[10] = { vec4(1., 1., 1., 0.), vec4(.62, .70, .52, 0.), vec4(.52, .66, .20, .85), vec4(1.05, .98, .72, 0.), vec4(.30, .52, .38, .42), vec4(.86, .52, .74, .82), vec4(.64, .56, .30, .7), vec4(.52, .62, .56, .35), vec4(.16, .14, .13, 1.), vec4(.85, 1.08, .55, 0.) };
vec3 leaf_tint(vec3 c, float id, float r) { vec4 t = TINT[clamp(int(id + .5), 0, 9)]; float l = dot(c, vec3(.35, .55, .1)); return mix(mix(vec3(l), c, .82) * t.rgb, vec3(l) * t.rgb * 1.9, t.a) * mix(.62, 1.02, r); }
