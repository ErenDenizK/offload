# Plain theme references: voice presence visuals, Liquid Glass, accent colour

Date: 2026-12-09. Web research for the PLAIN theme (native iOS 26 look, follows phone light/dark, components take the bot's colour, user can change bot colour and shape).

## Read this first: how reliable this file is

The research sandbox could only open developer.apple.com and github.com. Every other site (openai.com, community.openai.com, help.openai.com, techcrunch.com, x.ai, 9to5mac, codepen, dribbble, 60fps.design, interfacelineage.com, medium, dev.to) failed to resolve when fetched. So:

- Section 4 (Liquid Glass) and the Apple half of section 5 were read on Apple's own pages. Solid.
- Sections 1 to 3 rest on web search result summaries (titles, URLs and snippets only) and on GitHub recreations that I could open. Where a claim comes from a search summary and I did not open the page, it is marked "(search summary, page not opened)". Treat those as leads to verify by eye on a phone, not as facts.
- Nothing here is an OpenAI or xAI statement about their own design unless stated. I found no OpenAI or xAI design write-up at all.
- Images: only 1 usable image could be downloaded (see Images). Apple's and OpenAI's image hosts were blocked.

---

## 1. ChatGPT voice mode visuals

### What is confirmed by a source I could see

Nothing from OpenAI's own pages. Everything below is secondary and unopened.

| Generation | What sources say | Source | Status |
|---|---|---|---|
| First voice mode (2024 showcase) | Animated black dots. TechCrunch's headline calls it "ChatGPT's new face is a black hole". | https://techcrunch.com/2024/05/13/chatgpts-new-face-is-a-black-hole | Headline and snippet only (search summary, page not opened) |
| Advanced Voice (Sept 2024) | Represented by "a blue animated sphere" instead of the black dots. A help-related snippet says it shows flowing blue and white instead of the standard inky black. | https://techcrunch.com/2024/09/24/openai-rolls-out-advanced-voice-mode-with-more-voices-and-a-new-look | Search summary, page not opened |
| Voice inside the chat (Nov 2025) | OpenAI moved ChatGPT Voice "right inside" the chat, no separate screen. No visual details found. | https://techcrunch.com/2025/11/25/chatgpts-voice-mode-is-no-longer-a-separate-interface/ | Search summary, page not opened |

### The "white dots" the owner remembers

I could not confirm the four or five white dots as a documented design. The sources I saw say black dots (2024 showcase). Other lines in the search summaries:

- A frame-by-frame breakdown of the iOS app (60fps.design, https://60fps.design/shots/chatgpt-listening) is summarised as: while the assistant listens, the circle gently pulses and a small waveform animates at the bottom. When processing or speaking, the central white shape morphs into a cloud-like blob and then into four vertical pill-shaped bars. (search summary, page not opened). This matches the owner's memory of dots that become bars, and shows white, but it describes one app build and I cannot say which.
- An analyst reading of the older orb: a palette shift (warmer when listening, cooler when generating, brighter when interrupted) encodes phase. It is the analyst's reading, not OpenAI's statement. Source: https://interfacelineage.com/chatgpt-advanced-voice-mode (search summary, page not opened).
- A DEV Community post on "ChatGPT Dots" by a Rive animator lists states idle, listening, processing, working, speaking, awaiting approval, complete, error. It is advice on building such an assistant, not documentation of OpenAI's code. https://dev.to/uianimation/chatgpt-dots-by-openai-building-expressive-ai-assistants-with-rive-animation-2m7g (search summary, page not opened).
- A MindStudio article says "Dots" is OpenAI's name for a voice-first interface built around one animated dot. It looks unreliable; verify before use. https://www.mindstudio.ai/blog/chatgpt-credit-card-dots-updates

### Per-state motion, amplitude, timing

- Idle, listening, thinking, speaking per version: only the thin summaries above. Not found as a measured spec.
- How amplitude drives it for ChatGPT itself: not found.
- Timing numbers measured from ChatGPT: not found.
- Recreations of the blue fluid orb (voice picker screen) exist; one is catalogued at https://adithyavis.github.io/awesome-mobile-app-animations/docs/animations/chatgpt-voice-profiles. Its summary (search summary, page not opened) describes a per-frame time loop with a speed multiplier and a swipe boost that ramps up and decays. No numbers seen.

### Documented mechanics from open-source "voice orb" libraries (these I opened)

These are not ChatGPT, but they document the common recipe that ChatGPT-style visuals use, with real numbers.

- orb-ui (https://github.com/exprmntl/orb-ui): six states `idle`, `connecting`, `listening`, `thinking`, `speaking`, `error`. Input volume is used only while listening, output volume only while speaking. Themes: radial (input-reactive rim, output-reactive twist), cloud (sphere that scales inversely while listening and moves faster while speaking), circle (pulse follows volume), bars (five bars). Example override values in its README: `activityRiseMs: 80`, `activityFallMs: 180`, `responseExponent: 0.9`. Those are sample overrides, not defaults.
- react-ai-voice-visualizer (https://github.com/chevgan/react-ai-voice-visualizer): states `idle`, `listening`, `thinking`, `speaking`. Idle ring has a "breathing animation". Volume is RMS on a 0 to 1 scale. Smoothing: `smoothFactor = 1 - pow(0.05, deltaTime / 16.67)` then lerp to the target. Analyser smoothing time constant default 0.8. Bands split at 0 to 300 Hz, 300 to 2000 Hz, above 2000 Hz.
- Search summary on orb recreations in general: raw amplitude jitters and an orb that twitches reads as broken, so smooth it over several frames (search summary, page not opened; see also the Medium post https://medium.com/@therealmilesjackson/building-a-voice-reactive-orb-in-react-audio-visualization-for-voice-assistants-2bee12797b93).

---

## 2. Grok voice mode and "Grokbot"

Plainly: I found no reliable material on Grok's voice-mode visual. No xAI page, no teardown.

What I did find:

- The App Store listing describes Voice Mode in words only (talk to Grok, conversational replies, Live Camera). No visual description. https://apps.apple.com/us/app/grok/id6670324846
- MacRumors, April 2025: voice mode and Grok Vision came to the iOS app. Text only. https://www.macrumors.com/2025/04/23/grok-ai-vision-voice-features-ios-app/ (search summary, page not opened).
- Companions (animated 3D avatars, usable in voice mode) were reported by Mezha. These are characters, not the plain orb. https://mezha.ua/en/news/grok-ai-companions-303369/ (search summary, page not opened).
- A third-party design shot describes a Grok voice listening state as a teal to blue gradient that flows and pulses across the bottom input bar, not an orb. https://60fps.design/shots/grok-voice-gradient-animation (search summary, page not opened, about 643 days old, unverified).
- A bot mark on x.ai/bot ("Message Bots like teammates"). A developer recreated it in React Native Skia: https://github.com/ngocdevv/grok-bot-emoji. This is a recreation by a third party, not xAI code, and the page does not say it is the voice-mode visual. This could be what the owner calls "Grokbot", but that link is unconfirmed. What the recreation's source (which I opened) shows:
  - A white body shape with two near-black eye paths (`#1a1a1a`), two small white orbiting particles. Transparent canvas, no gradient in the scene file.
  - 25 eye poses, each a pair of outlines. 11 named expressions plus `natural`. Each expression has an accent colour (natural `#8ec5ff`, happy `#f3d36a`, surprised `#b79cff`, focused `#72d7c0`, curious `#72b9ff`, sleepy `#aaa9ce`, skeptical `#f0a36b`, angry `#ff7a6e`, confused `#c48cff`, sad `#7fa4c9`, playful `#f48ec7`, shy `#d9a1bd`) and a range of seconds between pose changes (for example happy 2.5 to 4.5 s, sleepy 4 to 8 s, playful 1.5 to 3 s).
  - Timing constants: expression morph 320 ms with easing `bezier(0.77, 0, 0.175, 1)`; pose morph 0.72 s; eye cycle 13.6 s; body sway periods about 18.29 s (x), 7.835 s (y), 13.71 s (rotation) with rotation amplitude about 1.98 degrees; orbit speed 1.55 with radii 148 by 56 (screen units); particle opacity 0.685 to 1.0.
  - It honours Reduce Motion.
  - Reading of the principle (mine, from the numbers): a plain shape stays alive through slow, desynchronised drift (three body periods that do not line up) and rare, irregular expression changes. The colour carries the mood, the shape stays the same.
- Hume and others: see section 3.

---

## 3. Other minimal "presence" visuals (principle only)

All from search summaries, pages not opened, except where noted.

- **Siri, iOS 18 and later (edge glow).** Apple replaced the central orb with a coloured glow around the screen edge that reacts to voice while the screen stays usable (https://9to5mac.com/2024/11/03/new-apple-intelligence-siri-looks-different-works-the-same/). Principle: presence can live at the edge, not in the middle, so the content stays visible. The glow only appears with Apple Intelligence; older devices keep the classic orb (https://www.slashgear.com/1865686/iphone-glowing-around-edges-reason/).
- **Gemini Live.** Google was reported to be testing a redesigned waveform at the bottom of the screen with a speaker button to mute output (https://androidauthority.com/gemini-live-redesign-apk-teardown-3721755). An APK teardown, not live, unconfirmed. No official design documentation found. Principle: a bottom-anchored wave keeps the screen centre free.
- **Pi (Inflection).** Only marketing material found: the agency campaign shows a green cursor that reacts to each question and stretches as if yawning (https://creativepool.com/akqa/projects/hey-pi-for-inflection-ai/who-liked). Not the shipped app UI. Principle: a tiny, single, friendly mark can be enough personality.
- **Hume EVI.** No orb description found. Its docs say the EVI API access ends November 13, 2026 (https://dev.hume.ai/docs/speech-to-speech-evi/overview), so it may be gone. Not found for visuals.
- **Perplexity voice.** Not found.

---

## 4. Apple Liquid Glass in iOS 26 (read on developer.apple.com)

### What it is

- Apple, Applying Liquid Glass to custom views: "Liquid Glass is a material that blurs content behind it, reflects color and light of surrounding content, and reacts to touch and pointer interactions in real time. Standard components in SwiftUI use Liquid Glass." https://developer.apple.com/documentation/swiftui/applying-liquid-glass-to-custom-views
- Apple, Adopting Liquid Glass: the material "forms a distinct functional layer for controls and navigation elements." If an app uses standard SwiftUI, UIKit or AppKit components, it picks up the new look by building with the latest SDK. https://developer.apple.com/documentation/technologyoverviews/adopting-liquid-glass
- Opt-out key mentioned there: `UIDesignRequiresCompatibility` (Info.plist), to ship with the new SDK but keep the old look.

### SwiftUI API names (exact, confirmed on Apple pages)

- `glassEffect(_ glass: Glass = .regular, in shape: some Shape = DefaultGlassEffectShape()) -> some View`. Default is the `regular` variant in a `Capsule`. Availability iOS 26.0. Anchors to the view's bounds, padding included. https://developer.apple.com/documentation/swiftui/view/glasseffect(_:in:)
- `Glass` struct: `static var regular`, `static var clear`, `static var identity` (content unaffected, as if no effect), `func tint(Color?) -> Glass`, `func interactive(Bool) -> Glass`. https://developer.apple.com/documentation/swiftui/glass
- Apple's own examples: `.glassEffect()`, `.glassEffect(in: .rect(cornerRadius: 16.0))`, `.glassEffect(.regular.tint(.orange).interactive())`.
- `GlassEffectContainer` (example `GlassEffectContainer(spacing: 40.0)`). Apple: use it when applying glass to several views "to achieve the best rendering performance"; it lets effects blend and morph. Larger spacing makes shapes merge sooner. https://developer.apple.com/documentation/swiftui/glasseffectcontainer
- `glassEffectID(_:in:)` (with `@Namespace`) for morphing between shapes in a container; `glassEffectUnion(id:namespace:)` to merge several views into one glass shape at rest; `GlassEffectTransition` with `matchedGeometry` (default for nearby) and `materialize` (for farther apart); `glassEffectTransition(_:)`.
- Button styles (Adopting Liquid Glass page): `PrimitiveButtonStyle/glass`, `glassProminent`, `glass(_:)`. Used as `.buttonStyle(.glass)` and `.buttonStyle(.glassProminent)` (the dot-syntax usage appears in the WWDC25 session notes below).
- UIKit equivalents named there: `UIGlassEffect`, `UIButton.Configuration.glass()`, `prominentGlass()`, `clearGlass()`, `prominentClearGlass()`. AppKit: `NSGlassEffectView`.
- Related: `scrollEdgeEffectStyle(_:for:)`, `safeAreaBar(edge:alignment:spacing:content:)`, `tabBarMinimizeBehavior(.onScrollDown)`, `ConcentricRectangle`, `backgroundExtensionEffect()`.

### Light and dark, and accessibility settings

From WWDC25 "Meet Liquid Glass" (session 219, https://developer.apple.com/videos/play/wwdc2025/219/; text as extracted by a summariser, so quotes are approximate until checked against the transcript):

- Each layer "continuously adapts based on what's behind it". Small elements (nav bars, tab bars) flip between light and dark with the background. Larger elements (menus, sidebars) adapt but do not flip, because the area is too large.
- Symbols and glyphs on the glass flip to keep contrast.
- Two variants, Regular and Clear, which "should never be mixed". Regular is the default and works over any content. Clear is permanently more transparent, needs a dimming layer, and is only for media-rich backgrounds with bold bright content on top.
- Accessibility: Reduced Transparency makes glass "frostier"; Increased Contrast makes elements mostly black or white with a contrasting border; Reduced Motion lowers effect intensity and disables elastic properties. These apply automatically to the system material.
- The Adopting Liquid Glass page confirms people can choose a preferred Liquid Glass look in Settings and that reduce-transparency and reduce-motion settings "can remove or modify certain effects"; it tells developers to test custom elements, colours and animations under those settings.
- The exact SwiftUI environment key names for reading these settings (for example accessibilityReduceTransparency) were not confirmed on the pages I read. Unconfirmed.

### Where to use it and where not (Apple's own words)

- Adopting Liquid Glass: "Avoid overusing Liquid Glass effects. If you apply Liquid Glass effects to a custom control, do so sparingly... Limit these effects to the most important functional elements in your app."
- Same page: "Reduce your use of custom backgrounds in controls and navigation elements", because they can interfere with the material and with the scroll edge effect.
- Same page: avoid "overcrowding or layering Liquid Glass elements on top of each other".
- Same page: "Be judicious with your use of color in controls and navigation so they stay legible. If you do apply color to these elements, leverage system colors, or define a custom color with light and dark variants, and an increased contrast option for each variant."
- WWDC25 219 (summary): reserve glass for the navigation layer that floats above content; keep content-layer items (a table view) out of glass; "always avoid glass on glass"; on top of glass, use fills, transparency and vibrancy rather than more glass; avoid intersections of content and glass in steady states.
- WWDC25 323 "Build a SwiftUI app with the new design" (https://developer.apple.com/videos/play/wwdc2025/323/; summary): tint "only ... to convey meaning and not just for visual effect"; glass cannot sample other glass, so nearby glass elements belong in one `GlassEffectContainer`; `interactive()` for custom controls on iOS.
- Performance (custom views page): "Creating too many Liquid Glass effect containers and applying too many effects to views outside of containers can degrade performance. Limit the use of Liquid Glass effects onscreen at the same time."

### Liquid Glass colour, HIG (https://developer.apple.com/design/human-interface-guidelines/color)

- "By default, Liquid Glass has no inherent color, and instead takes on colors from the content directly behind it. You can apply color to some Liquid Glass elements, giving them the appearance of colored or stained glass."
- "Apply color sparingly to the Liquid Glass material... reserve it for elements that truly benefit from emphasis, such as status indicators or primary actions. To emphasize primary actions, apply color to the background rather than to symbols or text." The HIG shows a toolbar where every button has a blue glass background as incorrect, and only Done tinted as correct. "Refrain from adding color to the background of multiple controls."
- "Even if your app ships in a single appearance mode, provide both light and dark colors to support Liquid Glass adaptivity in these contexts."

---

## 5. Accent colour that tints components in light and dark

### Apple's own principle (HIG Color, confirmed)

- "Make sure all your app's colors work well in light, dark, and increased contrast contexts... If you define a custom color, make sure to supply light and dark variants, and an increased contrast option for each variant that provides a significantly higher amount of visual differentiation."
- System colours already do this. Example from Apple's table: Yellow is (255,204,0) in light, (255,214,0) in dark, and (161,106,0) in light increased contrast. Blue is (0,136,255) light and (0,145,255) dark. So the same hue is shifted per context, not reused.
- "If your app lets people choose colors, prefer system-provided color controls where available" (`ColorPicker`), so people can save colours they use across apps.
- "Avoid relying solely on color to differentiate between objects, indicate interactivity, or communicate essential information."
- macOS: an app accent colour is applied while the system accent setting is "multicolor"; if the person picks a specific system accent, it replaces the app's. That is a free-picker-versus-system-palette precedent.
- Apple's example images show the Done button with a yellow Liquid Glass background: the label is white in default contrast and black in increased contrast, and the yellow is darker in increased contrast. So label colour flips by contrast, not just the fill.

### Other sources (search summaries, pages not opened)

- Microsoft Windows: accent colours are generated and tuned for contrast in light and dark; if people pick their own colour, keep elements distinguishable whatever the accent (https://learn.microsoft.com/windows/apps/design/style/color).
- Atlassian notes yellow accent tokens tend to turn brown when darkened to meet contrast (https://atlassian.design/foundations/color-new/accents).
- WCAG numbers (3:1 for UI component boundaries, 4.5:1 for body text) came from a Chrome guidance page and are standard WCAG AA; I did not verify them on the W3C site.
- Named third-party apps with an accent picker (for example Notion, Things, Bear): not found in this research. Not claimed.

### Limited palette versus free picker (my reading, labelled as opinion)

Fact: Apple's system gives a fixed set of colours, each with defined light, dark and increased-contrast values, and also offers a free `ColorPicker`. A free picker means the app must derive its own light, dark and high-contrast variants, because Apple's guidance asks for all three. Opinion: a curated palette (with a free option only if the app computes safe variants and clamps lightness) is the lower-risk route for a theme that must stay legible on glass.

---

## Images (downloaded, scratchpad only, not in the repository)

Folder: /tmp/claude-0/-home-user-offload/1b0455f2-308c-503e-97eb-695e0bc81473/scratchpad/refs/

1. `orb-ui_social-preview_exprmntl.png` (1200 by 630). Source: https://raw.githubusercontent.com/exprmntl/orb-ui/main/demo/public/og-image-v3.png (README of https://github.com/exprmntl/orb-ui). Shows a soft violet-to-pale-lavender cloud-textured sphere on near-black, one example of the "cloud" theme of a third-party voice orb library. It is not ChatGPT, Grok or Apple.

No other images: Apple's documentation images are served from a blocked host, and the ChatGPT, Grok and design-gallery pages were unreachable. A first attempt at two GitHub images for the Grok-bot recreation returned only a generic Expo placeholder icon, so those were deleted. To get real ChatGPT or Grok stills, someone has to screen-record the apps on a phone.

---

## Principles we could take

1. A calm presence has few states and each state changes one thing (size, position or speed), as in orb-ui's six states (section 1) and the Rive post's state list.
2. Colour belongs to the character, motion belongs to the state: Grok-bot recreation gives each expression an accent colour while the shape stays one body (section 2).
3. Stay alive when idle with slow, out-of-sync drift (three body periods of roughly 18 s, 8 s and 14 s in the Grok-bot recreation) and a breathing idle ring (react-ai-voice-visualizer).
4. Smooth amplitude: raw levels twitch. Use a delta-time smoothing factor and a fast rise, slower fall (activityRiseMs 80, activityFallMs 180 as sample values in orb-ui).
5. Use input level only while listening and output level only while speaking, so the bot never reacts to the wrong voice (orb-ui).
6. Glass belongs on the controls layer, the bot and content stay out of it (Apple, WWDC25 219 and Adopting Liquid Glass).
7. Group any custom glass in one `GlassEffectContainer`, and keep few glass elements on screen (Apple custom-views page).
8. Tint only the primary action's background, not every control (HIG Color, WWDC25 219 and 323).
9. Define the bot colour as a light, dark and increased-contrast triple, and flip the label colour by contrast, as Apple does for yellow (HIG Color).
10. Use `ColorPicker` or a curated set, derive the variants in code, and never carry meaning in colour alone (HIG Color inclusive colour).

## What not to take

- Do not copy a specific ChatGPT or Grok look. The dots, the blue sphere and the Grok mark are their brands, and my evidence for how they behave is thin (summaries only).
- Do not take Siri's edge glow as a bot visual: it is a system-level effect tied to Apple Intelligence.
- Do not use `Glass.clear` for the plain theme: Apple limits it to media-rich backgrounds with a dimming layer.
- Do not tint every glass control with the bot colour (explicitly shown as incorrect in the HIG).
- Do not stack glass on glass, and do not put glass behind the bot character itself.
- Do not use cloud or noise shader orbs from the libraries as-is: heavy, and they carry the "AI orb" cliche the owner wants to avoid.
- Do not rely on any number in sections 1 to 3 as an OpenAI or xAI fact. Only the library numbers (orb-ui, react-ai-voice-visualizer, grok-bot-emoji) were read in source, and they describe those libraries.
