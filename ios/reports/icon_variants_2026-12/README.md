# App icon variants (queue 15), for the lead to read before they ship

Not in the app yet: `AppIcon-Dark.png`, `AppIcon-Tinted.png` and `Contents.json` here are the asset-catalog files,
ready to copy into `Offload/Assets.xcassets/AppIcon.appiconset/` once approved. `actool` compiles them without a
warning (iOS 26).

- **Any**: the shipped icon, unchanged.
- **Dark**: the same bot, drawn by the icon sketch's own code (`sketches/icon/index.html`: `bot()` with the pick,
  stone palette), with the ground left out (transparent) so iOS lays its own dark ground behind it.
- **Tinted**: the sketch's own grey palette for tint (`pal(..., 'tint')`), the bot only, grey with alpha; iOS
  colours it with the person's tint.

Rendered from the sketch's SVG (Quick Look, transparency recovered by rendering on black and on white). No new
drawing. `variants.jpg` shows the three as iOS would roughly show them (dark ground and a warm tint are my
approximations, not the system's own); `variants_small.jpg` at home-screen size.
