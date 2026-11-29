#ifdef GL_FRAGMENT_PRECISION_HIGH
precision highp float;
#else
precision mediump float;
#endif
const float W = 390., TAU = 6.2831853;
uniform vec2 uRes, uOrig, uSpan;
#define H (uSpan.y)
float hash(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float vnoise(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * f * (f * (f * 6. - 15.) + 10.);
  float a = hash(i), b = hash(i + vec2(1, 0)), c = hash(i + vec2(0, 1)), d = hash(i + vec2(1, 1)); return mix(mix(a, b, f.x), mix(c, d, f.x), f.y); }
vec2 ptOf(vec2 frag) { vec2 uv = frag / uRes; return uOrig + vec2(uv.x, 1. - uv.y) * uSpan; }

uniform float uT, uSw, uSc, uListen, uThink;
uniform vec3 uSet;
void wv(vec2 p, float t, float ang, float lam, float m, float ph, inout vec2 g, inout vec3 j) {
  vec2 d = vec2(cos(ang), sin(ang)); float k = TAU / lam, w = sqrt(k) * 2.1;
  float a = k * dot(d, p) - w * t + ph, s = sin(a), c = cos(a); g += (m / k) * c * d; j += m * s * vec3(d.x * d.x, d.x * d.y, d.y * d.y); }
void swell(vec2 p, float t, float sc, float m, float beat, inout vec2 g, inout vec3 j) {
  wv(p, t, .35, 310. * sc, m * .34, 0., g, j); wv(p, t, 2.04, 240. * sc, m * .28, 1.7, g, j);
  wv(p, t, 4.36, 410. * sc, m * .22, 4.1, g, j); wv(p, t, 1.13, 175. * sc, m * .16, 2.6, g, j);
  if (beat > 0.) wv(p, t, .43, 283. * sc, m * beat, .9, g, j); }
float det1(vec3 j) { return (1. - j.x) * (1. - j.z) - j.y * j.y; }
vec2 caus2(vec2 p, float t, float sc, float m, float beat) {
  vec2 g = vec2(0.); vec3 j = vec3(0.); swell(p, t, sc, m, beat, g, j);
  vec2 g0 = g, gw = vec2(0.), gc = vec2(0.); vec3 jw = vec3(0.), jc = vec3(0.);
  swell(p - g0, t, sc, m, beat, gw, jw); swell(p - g0 * .9, t, sc * 1.03, m * .9, beat, gc, jc);
  return vec2(1. / max(det1(jw), .15), 1. / max(det1(jc), .15)); }
float local(vec2 p) {   // a thing settling: the light gathers briefly where it happened, then calms (no ring)
  if (uSet.z < 0.) return 1.;
  float age = uSet.z, env = smoothstep(0., .9, age) * exp(-max(age - .9, 0.) / 1.3);
  vec2 d = (p - uSet.xy) / (150. + age * 22.); return 1. + .9 * env * exp(-dot(d, d)); }
void main() {
  vec2 p = ptOf(gl_FragCoord.xy); float ty = p.y / H;
  float sw = uSw * (1. + .3 * uListen) * (1. - .5 * uThink) * local(p), mask = mix(.15, 1., exp(-ty / .2));
  float m = min(.44 * sw, .9), r = 9. + 16. * smoothstep(.1, .6, ty);
  vec2 o = vec2(r, r * .4), o2 = vec2(-o.y, o.x);
  vec2 I = .25 * (caus2(p + o, uT, uSc, m, .2) + caus2(p - o, uT, uSc, m, .2) + caus2(p + o2, uT, uSc, m, .2) + caus2(p - o2, uT, uSc, m, .2));
  vec2 L = vec2(.9 * (I.x - 1.), .45 * (I.y - 1.)) * mask * (1. + .12 * uListen);
  // thinking: the waves settle and the light gathers into one broad pool (a Gaussian: no edge to trace)
  vec2 dd = (p - vec2(205., 175.)) / vec2(200., 150.);
  L = L * (1. - .55 * uThink) + vec2(.2, .06) * uThink * exp(-dot(dd, dd));
  float n1 = vnoise(p / 480. + vec2(uT * .004, 2.7));
  gl_FragColor = vec4(clamp(L * .4 + .35, 0., 1.), .5, n1);
}
