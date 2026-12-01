# Wood world: leaf-shadow texture prompts (T92)

Used as a colourless SHADOW MASK: the image only says where shadow and light fall; colour comes from the world tokens.
Generate with gpt-image, portrait 1024×1536, PNG. One image per density; keep the same wording so the three match.

Shared base:
"Photograph of real tree-leaf shadows cast by low afternoon sun onto a perfectly flat, plain, matte off-white plaster wall, shot straight-on (camera perpendicular to the wall, no perspective). Only the wall and the shadows are in frame: no tree, no leaves, no window, no frame, no furniture, no floor, no objects, no text. Natural optics: shadows of leaves close to the wall are crisp, shadows of leaves farther away are soft and blurred, with small round sun flecks where light passes between leaves. Slender branches with broad deciduous leaves (beech or linden), entering from the upper left and reaching diagonally toward the lower right. Black-and-white photograph, neutral grey tones, even exposure, no vignette, no colour cast, fine grain, high resolution."

1. Sparse (Fidan): base + "Very sparse: a single thin twig with about eight leaves in the upper left third; at least 70% of the wall is evenly lit and empty."
2. Medium (Dal): base + "Medium density: two or three branches with leaves covering about 40% of the wall, most of them in the upper two thirds; clear open lit areas remain."
3. Full (Koru): base + "Dense canopy: overlapping layers of leaf shadow covering about 75% of the wall, with many small bright sun flecks breaking through; still clearly readable as leaves, not a dark blur."
