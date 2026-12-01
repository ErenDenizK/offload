    // sun flecks through leaves ("yaprak arası", round 6): each gap in the canopy throws a small round image of
    // the sun on the floor. One flecks per cell of a jittered grid (only the 2 x 2 nearest cells can reach a
    // pixel: the centre keeps a quarter cell from the border, the radius stays under .28 cell), soft edged, a
    // little taller than wide. A leaf passing over the gap dims and returns it slowly (10 to 25 s); the whole
    // canopy sways a few points together, with a slower gust. Broad open patches decide where flecks gather;
    // under closed canopy the floor goes a shade darker. No lines, no sparkle, nothing sharp.
    float t = uT;
    float gust = .6 + .4 * sin(t * .07);
    vec2 sway = vec2(sin(t * .31) + .5 * sin(t * .53 + 1.), cos(t * .23) + .4 * sin(t * .41)) * 4.5 * gust;
    vec2 q = (p + sway) / (62. * uSc), n = floor(q), f = fract(q), s = step(.5, f) * 2. - 1.;
    float fl = 0.;
    for (int k = 0; k < 4; k++) {
      vec2 c = n + vec2(mod(float(k), 2.), floor(float(k) / 2.)) * s;
      vec2 h = h2(c), ctr = c + .25 + .5 * h;
      float r = .13 + .15 * fract(h.x * 7.31 + h.y * 3.17);
      float d = length((q - ctr) * vec2(1., .82)) / r;
      float leaf = smoothstep(-.1, .9, sin(t * (.25 + .38 * h.y) + TAU * h.x));
      fl += smoothstep(1., .2, d) * leaf * (.35 + .65 * fract(h.y * 5.3 + h.x));
    }
    float open = smoothstep(.2, .75, vnoise(p / 210. + vec2(t * .02, -t * .013)) * .65 + vnoise(p / 120. - vec2(t * .016, 4.)) * .35);
    L = vec2(1.1 * fl * (.18 + .82 * open) + .24 * (open - .5) - .04, .26 * (open - .5)) * uSw * mix(.5, 1., exp(-ty / .6));
