// Нағыз фотодан алынған материалдар (tools/world/photo.py). Қабаттары: 0 шөп, 1 қою шөп, 2 қураған шөп, 3 орман, 4 мүкті топырақ, 5 топырақ, 6 қиыршық, 7 құм, 8 қар, 9 жартас, 10 қабат-қабат жар, 11 ақшыл тас, 12 үлкен құз, 13 мүкті құз (алыстан), 14 қара тас, 15 күйген жер
uniform sampler2DArray photo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray photo_n : filter_linear_mipmap_anisotropic, repeat_enable;
const vec3 PMEAN[16] = { vec3(0.3215, 0.2367, 0.1065), vec3(0.0822, 0.0494, 0.0086), vec3(0.4260, 0.3048, 0.2020), vec3(0.2955, 0.1784, 0.0570), vec3(0.1393, 0.1005, 0.0369), vec3(0.3159, 0.1852, 0.0857), vec3(0.2696, 0.2303, 0.1803), vec3(0.2275, 0.1741, 0.1098), vec3(0.3795, 0.3789, 0.3892), vec3(0.2333, 0.1459, 0.0839), vec3(0.2135, 0.0920, 0.0341), vec3(0.4006, 0.3396, 0.2730), vec3(0.3445, 0.2200, 0.1163), vec3(0.1736, 0.1227, 0.0519), vec3(0.0436, 0.0346, 0.0257), vec3(0.1559, 0.1160, 0.0826) };
// Түсі өз орташасына бөлінген: картадағы бояу сақталады, фотодан тек өрнегі мен реңкінің айырмасы келеді. Алыста mipmap оны өзі 1-ге жеткізеді.
vec4 prel(int l, vec2 uv, vec2 dx, vec2 dy) { vec4 t = textureGrad(photo, vec3(uv, float(l)), dx, dy); return vec4(t.rgb / PMEAN[l], t.a); }
vec4 pnrm(int l, vec2 uv, vec2 dx, vec2 dy) { vec4 t = textureGrad(photo_n, vec3(uv, float(l)), dx, dy); return vec4(t.xy * 2. - 1., t.zw); }
