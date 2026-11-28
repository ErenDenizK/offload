# Kil: theme report (round 2, with one revision pass)

File: `sketches/iskelet/themes/kil.js`. Nothing else edited; scratch in `.shots/kil/`.

## Feeling

Joy you can touch, held calmly. Clay only on what is alive: the bot, the mark under your thumb,
the cream menu, the stage controls, today's piece in the band and share bar. Everything else is a calm,
opaque matte slab with a breath of its own colour, so a single small thing reads as its own thing.

## Background (revised)

The table is soft clay with a palm-sized hollow pressed into its top third: the cup that holds what you
put down. There is no window and no blur wash. The relief is solved live (a 5-point grid at about 30 Hz,
drawn up smooth) and lit by a soft lamp that slowly circles the hollow, so the rim's lit side turns.
Fine tooth and film grain are added per device pixel as one overlay layer.

Reactions:
- **Listening:** the hollow opens and deepens with a breath, and the light warms.
- **Thinking:** the clay is kneaded (the cup wobbles, the strokes move) and the light dims.
- **Stage:** the hollow moves under the words.
- **Pop:** the hollow goes shallow and the light dims.
- **Settle:** a real thumbprint is pressed into the relief and smooths away.
- **Gather:** a softer press.
- **Spread:** a small swell.

Reduced motion draws one still frame per event.

Cost: about 2.5 ms per solve (median) in headless software rendering at 2x. Frames in between do no
work, because the canvas keeps its pixels.

## Stacks (revised)

An open stack's things sit together in a shallow tray pressed under their title, inset 7 px each side.
They are slightly smaller (46 px, 15 px titles, 19 px nubs). Belonging reads at a glance, with no badge
or flag on any row. Closed stacks keep their slab plates:
- **Teslimler:** offset plates, like loose dated slips.
- **Bekleyenler:** a recessed hollow, no plates.
- **Day stacks:** plain and quieter.

## Components, one line each

- **Overview:** rounded bold sentence, cream ink. The top third belongs to the hollow.
- **Rail:** a pressed groove; "now" is an apricot clay bead.
- **Rows:** opaque slabs tinted 6% toward their colour.
- **Mark:** a fat pastel clay nub. It squashes in 110 ms and puffs back with one soft overshoot.
- **Quiet forms**, told apart by their body:
  - No-date: a hairline outline, with uncoloured clay.
  - Done: an imprint, with a pressed colour well and a check.
  - Closed share: an imprint with a half-filled well and the next piece named.
  - Dropped: no imprint, only a short groove.
- **Pinned card:** a larger slab. The band: done days are pressed flat, today is a raised bead, later days are hollows.
- **Pop card:** a clean slab; its kind line opens with a colour bead. The close button is a recessed well.
- **Share bar:** "3 sa" in hollows; today is a raised clay piece; done days are pressed flat.
- **Steps:** the same nubs; done steps are pressed wells with a check.
- **Bot line:** a warm apricot-cream voice.
- **Menu:** one cream clay bar cut with a knife, with 6 px joins. The chosen part stays pressed. The level head is a pressed piece in the same bar.
- **Highlight:** a rolled pastel coil under the words. Each line's piece closes on itself with round ends.
- **Heard rows:** slabs with beads.
- **Stage controls:** dark clay pebbles that squash under the thumb.
- **Bot:** the apricot dumpling.
  - Idle: breathes, blinks, glances toward your touch.
  - Listen: leans in and hums.
  - Think: kneads itself.
  - Speak: chats with a happy squint.
  - Travel: stretches and tilts.
  - Settle and nod: soft squashes. It also squashes when you press it.

## Choice parts: full width

Each part is roomy (54 px) and as wide as the bot's column. Eren liked round 1's roominess, and as cut
pieces of one bar the parts only read as one bubble at full width. The chosen step stays as a shorter,
pressed piece at the top of the same bar.

## Verified

Phone, stage, wide and widths flows pass in a private build. The packed home is 2.09 screens. Zero
console or page errors. Also checked: reduced motion, live theme switching and two instances.

The typed-stage check timed out in 1 of 3 runs under the first, heavier relief. After lightening it,
6 runs in a row passed.

## Could not verify

- SF Pro Rounded: only Inter is installed here.
- Real-device frame rate.
- That the background pauses when hidden: core does this, and the theme runs no loop of its own.

## API gaps

1. No per-stack colour token.
2. No pointer or press input for the bot: I add listeners myself and remove them on destroy.
3. No way to register CSS properties: `CSS.registerProperty('--kil-p')` is called globally for the per-line highlight roll.
4. No bot-size scaling helper.
5. No theme-owned notes view.

## Weakest part

The hollow's left shadow crescent is fairly strong at 1x and crosses behind the date line. It may need
a lighter hand on a real screen. The packed home also sits right at the 2.1 limit.
