# §99 closed eyes — sim frames, 12 Dec 2026

The eyes are drawn by `Home/EyeShape.swift`: one path of four cubics through three keys (open, half, closed), piecewise
linear in closure k. The numbers are those in `sketches/bot_reactions/NOTES.md` "Eyes". The open key is the round 7
ellipse. The squeezed ellipse is gone.

- `blink_hosnut_60fps.png`: one blink on the home at 60 fps (Hoşnut, the default for blinks and the squint). The eye
  closes to a ∩ band. The catch light is covered by the lid and clipped by the eye's path, then comes back; it is never
  switched off. The blink is about 8 frames: 70 ms down, 20 ms held, 100 ms up, each a smoothstep, closing from where
  the eye is held.
- `asleep_kilizi.jpg`: the first run's sleeping bot (Kil izi, the default for sleep): a groove in the clay's shade with
  a lit lip below.
- `sleep_kilizi_to_wake_10fps.png`: the first run's tap to wake, 10 fps. The groove turns back into ink as the eye
  opens.

How it is wired:
- The rig keeps the eye's held openness (mood × the thinking lid) and the blink's closure apart:
  k = kh + (1 − kh) · b.
- The sleep shape holds from the moment the eyes are held shut (a mood with no blinks: asleep) until they are fully
  open again, so the shape never swaps while the eye is closed.
- Asleep's openness is now 0 (it was 0.06).
- Developer page: "Kırpma, kısma" and "Uyku", each Hoşnut / Kapak / Kil izi (`debug.eyeBlink`, `debug.eyeSleep`).

Not yet: the 4.6 s falling asleep and the 2.6 s waking choreographies in NOTES. The app has no falling asleep yet. The
waking today is the first run's mood change, which opens in about 0.3 s. Both belong to §100's waking.
