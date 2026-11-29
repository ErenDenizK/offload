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

uniform sampler2D uL, uTile;
uniform float uT, uMat, uWarm;
uniform vec3 cTop, cMid, cDeep, cLight0, cGlow;
void main() {
  // light warmth (owner's slider): from the current light toward a warmer apricot, never toward plum
  vec3 cLight = mix(cLight0, vec3(1., .78, .56), uWarm * .45);
  vec2 p = ptOf(gl_FragCoord.xy), uv = gl_FragCoord.xy / uRes; float ty = p.y / H;
  vec4 l = texture2D(uL, uv); vec2 L = (l.rg - .35) / .4; float n1 = l.a;
  vec4 T = texture2D(uTile, gl_FragCoord.xy / 512.);
  vec3 b = mix(cTop, mix(cMid, cTop, .35), smoothstep(0., .3, ty)); b = mix(b, cMid, smoothstep(.3, .6, ty)); b = mix(b, cDeep, smoothstep(.6, 1., ty));
  vec2 s1 = (p - vec2(270., -40.)) / vec2(330., 250.), s2 = (p - vec2(40., 240.)) / vec2(280., 230.);
  b += cLight * .13 * exp(-dot(s1, s1)) + cGlow * .07 * exp(-dot(s2, s2));
  // the floor (Zemin, light2): 1 flat clay, its even tooth everywhere with a trace more where the light
  // falls (so nothing looks bare in the dark); 2 sea sand; 5 velvet
  vec3 Lc = cLight * L.x + cGlow * L.y; float la = clamp(L.x * 1.6, 0., 1.), tooth = T.r - .5, grain = T.g - .5;
  vec3 col;
  if (uMat < 1.5) { col = b + Lc * (1. - b * .6); col *= 1. + tooth * (.14 + .07 * la); }
  else if (uMat < 2.5) { col = b + Lc * (1. - b * .6); col *= 1. + grain * (.16 + .3 * la);
    vec3 sc = mix(vec3(1., .82, .64), vec3(.8, .72, 1.), step(.5, T.a)); col += sc * T.b * (.05 + .65 * la) * (1. - smoothstep(.1, .7, ty) * .85); }
  else { vec3 bd = b * .9; col = bd + Lc * (1. - bd * .6) + cLight * pow(la, 1.6) * .3; col *= 1. + grain * (.1 + .4 * la); }
  float e = smoothstep(.26, 1., ty); col = mix(col, cDeep, .62 * e * e * (3. - 2. * e));
  col += (hash(gl_FragCoord.xy) - .5) / 255.;
  gl_FragColor = vec4(max(col, 0.), 1.);
}
