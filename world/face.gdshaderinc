// Беттің қалыптары (tools/world/people.py: morphs). Салмағын WRig.blink() береді.
// lids: көзі жұмулы, purse: ерні дөңгелек, face: x сөйлеген ауыз, y күлкі, z мұң, w қабағы түюлі (кері болса таңданған). skull: бас сүйегінің бұрылуы
uniform float lids = 0.; uniform float purse = 0.; uniform vec4 face = vec4(0.); uniform mat3 skull = mat3(1.);
vec3 mimic(vec3 shut, vec4 a, vec4 b, vec4 c, vec4 d) { return skull * ((shut - .5) * .04 * lids + a.xyz * face.x + b.xyz * face.y + c.xyz * face.z + d.xyz * face.w + vec3(a.w, b.w, c.w) * purse); }
bool still() { return lids == 0. && purse == 0. && face == vec4(0.); }
