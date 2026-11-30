// The background light and the surface (design_spec §6): Kil's two WebGL passes, ported line by line from
// design/reference/assets/light_pass.frag.glsl and composite_pass.frag.glsl. Coordinates: Metal's position is
// top-left, so ptOf uses uv as is (GLSL flipped it); textures are top-left too, so the same uv samples them.
#include <metal_stdlib>
using namespace metal;

constant float W = 390., TAU = 6.2831853;

struct VOut { float4 position [[position]]; };

vertex VOut lightVertex(uint vid [[vertex_id]]) {
    float2 p = float2((vid << 1) & 2, vid & 2);          // full-screen triangle
    VOut o; o.position = float4(p * 2. - 1., 0., 1.); return o;
}

static float hash(float2 p) { p = fract(p * float2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
static float vnoise(float2 p) { float2 i = floor(p), f = fract(p); f = f * f * f * (f * (f * 6. - 15.) + 10.);
  float a = hash(i), b = hash(i + float2(1, 0)), c = hash(i + float2(0, 1)), d = hash(i + float2(1, 1)); return mix(mix(a, b, f.x), mix(c, d, f.x), f.y); }

struct LightU { float2 uRes, uOrig, uSpan; float uT, uSw, uSc, uListen, uThink, uSetGain; float3 uSet; };
struct CompU { float2 uRes, uOrig, uSpan; float uT, uMat, uWarm; float3 cTop, cMid, cDeep, cLight0, cGlow, cSpkA, cSpkB; float uAlpha; };

static float2 ptOf(float2 frag, float2 uRes, float2 uOrig, float2 uSpan) { float2 uv = frag / uRes; return uOrig + uv * uSpan; }

static void wv(float2 p, float t, float ang, float lam, float m, float ph, thread float2& g, thread float3& j) {
  float2 d = float2(cos(ang), sin(ang)); float k = TAU / lam, w = sqrt(k) * 2.1;
  float a = k * dot(d, p) - w * t + ph, s = sin(a), c = cos(a); g += (m / k) * c * d; j += m * s * float3(d.x * d.x, d.x * d.y, d.y * d.y); }
static void swell(float2 p, float t, float sc, float m, float beat, thread float2& g, thread float3& j) {
  wv(p, t, .35, 310. * sc, m * .34, 0., g, j); wv(p, t, 2.04, 240. * sc, m * .28, 1.7, g, j);
  wv(p, t, 4.36, 410. * sc, m * .22, 4.1, g, j); wv(p, t, 1.13, 175. * sc, m * .16, 2.6, g, j);
  if (beat > 0.) wv(p, t, .43, 283. * sc, m * beat, .9, g, j); }
static float det1(float3 j) { return (1. - j.x) * (1. - j.z) - j.y * j.y; }
static float2 caus2(float2 p, float t, float sc, float m, float beat) {
  float2 g = float2(0.); float3 j = float3(0.); swell(p, t, sc, m, beat, g, j);
  float2 g0 = g, gw = float2(0.), gc = float2(0.); float3 jw = float3(0.), jc = float3(0.);
  swell(p - g0, t, sc, m, beat, gw, jw); swell(p - g0 * .9, t, sc * 1.03, m * .9, beat, gc, jc);
  return float2(1. / max(det1(jw), .15), 1. / max(det1(jc), .15)); }
static float local(float2 p, float3 uSet, float gain) {
  if (uSet.z < 0.) return 1.;
  float age = uSet.z, env = smoothstep(0., .9, age) * exp(-max(age - .9, 0.) / 1.3);
  float2 d = (p - uSet.xy) / (150. + age * 22.); return 1. + gain * env * exp(-dot(d, d)); }

fragment float4 lightPass(VOut in [[stage_in]], constant LightU& u [[buffer(0)]]) {
  float H = u.uSpan.y;
  float2 p = ptOf(in.position.xy, u.uRes, u.uOrig, u.uSpan); float ty = p.y / H;
  float sw = u.uSw * (1. + .3 * u.uListen) * (1. - .5 * u.uThink) * local(p, u.uSet, u.uSetGain), mask = mix(.15, 1., exp(-ty / .2));
  float m = min(.44 * sw, .9), r = 9. + 16. * smoothstep(.1, .6, ty);
  float2 o = float2(r, r * .4), o2 = float2(-o.y, o.x);
  float2 I = .25 * (caus2(p + o, u.uT, u.uSc, m, .2) + caus2(p - o, u.uT, u.uSc, m, .2) + caus2(p + o2, u.uT, u.uSc, m, .2) + caus2(p - o2, u.uT, u.uSc, m, .2));
  float2 L = float2(.9 * (I.x - 1.), .45 * (I.y - 1.)) * mask * (1. + .12 * u.uListen);
  float2 dd = (p - float2(205., 175.)) / float2(200., 150.);
  L = L * (1. - .55 * u.uThink) + float2(.2, .06) * u.uThink * exp(-dot(dd, dd));
  float n1 = vnoise(p / 480. + float2(u.uT * .004, 2.7));
  return float4(clamp(L * .4 + .35, 0., 1.), .5, n1);
}

// Water's curved caustic light ("kıvrık ağ"), ported line by line from design/reference/assets/light_curved.glsl
// (GLSL mat2 and Metal float2x2 are both column-major, so the matrices read the same). The sketch's curved light does
// not answer listening or a thing settling; native choice (Worlds step 4, lead 2026-11-30: "carry your LightInputs
// over"): the strength takes the seafloor light's own factors, × (1 + .3 listen) and the local settle gain, and the
// thinking pool is the GLSL's own.
fragment float4 lightPassCurved(VOut in [[stage_in]], constant LightU& u [[buffer(0)]]) {
  float H = u.uSpan.y;
  float2 p = ptOf(in.position.xy, u.uRes, u.uOrig, u.uSpan); float ty = p.y / H;
  float t = u.uT * .3;
  float2 q = float2x2(.83, -.56, .56, .83) * p / (100. * u.uSc);
  q += .55 * float2(vnoise(q * .5 + float2(t * .2, 1.7)), vnoise(q * .5 + float2(4.3, -t * .18))) - .275;
  float a = vnoise(q + float2(t * .25, -t * .1)) * .66 + vnoise(q * 2.03 + float2(-t * .2, t * .3) + 5.) * .34;
  float b = vnoise(float2x2(.6, -.8, .8, .6) * q * 1.3 + float2(t * .15, 2.)) * .66 + vnoise(q * 2.6 - t * .25 + 9.) * .34;
  float w = mix(.014, .03, vnoise(q * .6 + t * .1));
  float r1 = exp(-abs(a - .5) / w), r2 = exp(-abs(b - .5) / (w * 1.2));
  float net = r1 * .75 + r2 * .5 + r1 * r2 * .8 + .14 * exp(-abs(a - .5) / (w * 5.));
  float br = .86 + .14 * sin(u.uT * .21 + vnoise(q * .2) * 4.);
  float patch = smoothstep(.15, .85, vnoise(p / 250. + float2(u.uT * .018, -u.uT * .011)) * .7 + vnoise(p / 140. - float2(u.uT * .014, 2.)) * .45);
  float sw = u.uSw * (1. + .3 * u.uListen) * local(p, u.uSet, u.uSetGain);
  float2 L = float2(1.1 * (net * (.25 + .95 * patch) - .2), .4 * (r2 - .15) + .25 * (patch - .5)) * sw * br * mix(.45, 1., exp(-ty / .5));
  float2 dd = (p - float2(205., 175.)) / float2(200., 150.);
  L = L * (1. - .55 * u.uThink) + float2(.2, .06) * u.uThink * exp(-dot(dd, dd));
  float n1 = vnoise(p / 480. + float2(u.uT * .004, 2.7));
  return float4(clamp(L * .4 + .35, 0., 1.), .5, n1);
}

fragment float4 compositePass(VOut in [[stage_in]], constant CompU& u [[buffer(0)]],
                              texture2d<float> uL [[texture(0)]], texture2d<float> uTile [[texture(1)]]) {
  constexpr sampler linearClamp(filter::linear, address::clamp_to_edge);
  constexpr sampler nearestRepeat(filter::nearest, address::repeat);
  float H = u.uSpan.y;
  float3 cLight = mix(u.cLight0, float3(1., .78, .56), u.uWarm * .45);
  float2 frag = in.position.xy;
  float2 p = ptOf(frag, u.uRes, u.uOrig, u.uSpan), uv = frag / u.uRes; float ty = p.y / H;
  float4 l = uL.sample(linearClamp, uv); float2 L = (l.rg - .35) / .4;
  float4 T = uTile.sample(nearestRepeat, frag / 512.);
  float3 b = mix(u.cTop, mix(u.cMid, u.cTop, .35), smoothstep(0., .3, ty)); b = mix(b, u.cMid, smoothstep(.3, .6, ty)); b = mix(b, u.cDeep, smoothstep(.6, 1., ty));
  float2 s1 = (p - float2(270., -40.)) / float2(330., 250.), s2 = (p - float2(40., 240.)) / float2(280., 230.);
  b += cLight * .13 * exp(-dot(s1, s1)) + u.cGlow * .07 * exp(-dot(s2, s2));
  float3 Lc = cLight * L.x + u.cGlow * L.y; float la = clamp(L.x * 1.6, 0., 1.), tooth = T.r - .5, grain = T.g - .5;
  float3 col;
  if (u.uMat < 1.5) { col = b + Lc * (1. - b * .6); col *= 1. + tooth * (.14 + .07 * la); }
  else if (u.uMat < 2.5) { col = b + Lc * (1. - b * .6); col *= 1. + grain * (.16 + .3 * la);
    float3 sc = mix(u.cSpkA, u.cSpkB, step(.5, T.a)); /* the world's speck colours (sketch cSpkA, cSpkB) */ col += sc * T.b * (.05 + .65 * la) * (1. - smoothstep(.1, .7, ty) * .85); }
  else { float3 bd = b * .9; col = bd + Lc * (1. - bd * .6) + cLight * pow(la, 1.6) * .3; col *= 1. + grain * (.1 + .4 * la); }
  float e = smoothstep(.26, 1., ty); col = mix(col, u.cDeep, .62 * e * e * (3. - 2. * e));
  col += (hash(frag) - .5) / 255.;
  return float4(max(col, 0.), u.uAlpha);   /* uAlpha: the second picture of a change of world (Worlds step 5) */
}
