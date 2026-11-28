# iOS 26 platform: what it offers and what it limits (for Offload design)

Date: 2026-11-28. Audience: design lead. Tags: **[V]** = Verified (I read it in an Apple primary source, linked below). **[U]** = Unverified (my inference, memory, or a third-party report).
Context: iOS 27 shipped in September 2026. Offload targets iOS 26, so anything marked "iOS 27" is out of reach unless we raise the minimum OS.

## What this means for our design

1. **The bot's separate circle is not a native slot on iOS 26.** The only native detached trailing circle is the **search** tab, and it always opens a search field in place of the bar [V]. A real `.prominent` slot exists only from iOS 27 [V], and it is still a *tab*, not an action. So the "bot home" circle, the bar re-centering when the bot leaves, and the bot flying out of it all have to be **custom-built with `glassEffect`** [U]. Sketch them as custom work.
2. **Glass belongs to the navigation layer only.** Bar, bot home, maybe one floating control. Task cards, the header and the lyric stage use standard materials or plain fills, not Liquid Glass [V]. Never put glass on glass [V]. Tint only the single primary action [V].
3. **Our moving, grainy background is good for glass, but legibility is our job.** Use the **regular** variant [V]. Users can switch glass to "Tinted" (more opaque) in iOS 26.1+, and Reduce Transparency makes it frostier [V]. Design every glass element so it still looks right when frosted or opaque.
4. **Budget the shader.** A full-screen animated shader under glass at 120 Hz is a battery cost Apple gives no number for [U]. Design the light to read well at a low frame rate. Design a "still" state for idle, Low Power Mode and Reduce Motion [V for the APIs].
5. **The bot's flight is custom motion, not a system transition.** Springs keep their velocity when retargeted, so the flight can be interrupted [V]. Zoom transitions only work for navigation pushes and sheets [V]. Docking to list rows needs geometry anchors [U].
6. **One-tap recording from outside the app is not guaranteed.** A Control or the Action Button can reliably **open the app straight into the listening stage** [V]. Recording while the phone stays locked (like Voice Memos) is unproven for third-party apps [U].
7. **Haptics are muted during microphone recording unless we opt in** [V for the API]. The silent switch mutes our sounds when we use the `ambient` audio category [V]. This matches the brief's "haptics carry it when silent". Haptics during listening must be tested on device.
8. **Lyric-style per-word animation is feasible** with `TextRenderer` [V]. Reduce Motion needs a fade-only version. Turkish glyphs are almost certainly covered, but a device test is still owed [U].

## Findings

**1. Liquid Glass.** `glassEffect` defaults to `.regular` in a Capsule. `.tint()` and `.interactive()` are available. `GlassEffectContainer` gives "best rendering performance" and lets shapes blend; its `spacing` controls when shapes merge. `glassEffectID` with a Namespace morphs shapes (`matchedGeometry`), and `materialize` is for distant ones. `glassEffectUnion` merges separate views. Apple warns that "too many effects… can degrade performance; limit the use… onscreen at the same time." [V]
HIG: glass is for "controls and navigation", and you should not "use Liquid Glass in the content layer". Use it "sparingly". Use clear glass only over rich media, with a 35% dimming layer if the content is bright. [V]
WWDC25-219: "always avoid glass on glass". Regular adapts, while clear "does not have adaptive behaviors". Small glass elements flip light/dark based on what is behind them. "Tinting should only be used to bring emphasis to primary elements." [V]
So small glass can flicker between its light and dark looks when a bright light band passes under it [U]. Keep the light wave darker under the bar area.

**2. Tab bar.**
- Native [V]: a floating glass bar. `tabBarMinimizeBehavior` (`.onScrollDown`/`.onScrollUp`, iPhone only). `tabViewBottomAccessory` sits above the bar and goes inline when the bar minimizes; it can be hidden dynamically since **iOS 26.1** (`isEnabled:`). HIG: accessories are for persistent features, "avoid placing screen-specific actions here". Tab bars are "to support navigation, not to provide actions". `Tab(role: .search)` sits apart at the trailing end and replaces the bar with a search field. `.prominent` (separate trailing tab) is **iOS 27+**.
- Workaround [U, third-party FabBar README]: abusing `.search` as an action button "lies to the system", VoiceOver reads it as a tab, it causes race conditions, and it can't be tinted. Custom bars that copy the native one depend on UIKit internals that can break.
- Risk: a **fully custom bar** gives us the re-centering and bot morph. In return we own accessibility, the iPad fallback, and drift from how the system looks in later releases [U]. A **native bar + custom floating bot circle** keeps system behaviour, but the bar will not re-center for us. The bar is centered, so a trailing circle unbalances it [U].
- Forums report bugs in 26.x around accessory visibility and state [U].

**3. Concentricity.** `ConcentricRectangle` (iOS 26) computes each corner from the container shape (the device or a `containerShape`). It offers `.concentric(minimum:)` for a fallback, plus `.fixed` and squared corners [V]. WWDC25-356 describes three shapes: fixed, capsule, concentric. On phones it recommends "a capsule with extra margin" near screen edges [V]. Cards inside a glass sheet can nest correctly without hand-tuned radii [V].

**4. Procedural backgrounds.** `Shader` has `colorEffect`, `distortionEffect` and `layerEffect`, and runs "for every single pixel" on the GPU. `MeshGradient` is suited to "a dynamic background". There is also `Shader.compile(as:)` to precompile shaders [V].
`TimelineView(.animation(minimumInterval:paused:))` lets us cap the update rate and pause the animation [V]. In Low Power Mode the system cuts CPU/GPU, and Apple says to "reduce activity" [V]. Going above 60 Hz on iPhone ProMotion needs the `CADisableMinimumFrameDurationOnPhone` opt-in for custom display-link animation [U, secondary reports of Apple's doc].
Apple publishes no figures for full-screen shaders under glass [U]. Mitigations: render the light at 15–30 fps, since slow light doesn't need 120 Hz [U]. Pause when idle, backgrounded, under Reduce Motion, or in Low Power Mode. Make grain a static noise texture, not one regenerated every frame [U]. Profile with Instruments.

**5. Motion.** Springs preserve velocity when retargeted and are SwiftUI's default. A bounce above about 0.4 "may feel too exaggerated" [V]. `KeyframeAnimator` is trigger-driven, and its content closure runs every frame [V]. How it behaves when interrupted mid-flight is not documented [unanswered]. `matchedTransitionSource` is the source for navigation zoom transitions only [V].
For bot flight: one bot view in an overlay, positioned from row anchors (`anchorPreference`/`GeometryReader`), animated with springs. Use `PhaseAnimator`/`KeyframeAnimator` only for in-place gestures like a nod or squash [U]. HIG: "let people cancel motion" and "avoid adding motion to UI interactions that occur frequently" [V].

**6. Haptics and sound.** `sensoryFeedback` offers only fixed types (impact weight/flexibility + intensity, success, start/stop…) [V]. Custom textures need Core Haptics/AHAP, which can include audio events in sync and can share the `AVAudioSession` [V]. `setAllowHapticsAndSystemSoundsDuringRecording` exists, and haptics are off while recording by default [V for the API, U for the default].
The `ambient` category is silenced by the Ring/Silent switch [V]. Haptics still play when the phone is silent unless the user turned System Haptics off [U]. HIG: match haptic sharpness to the animation and avoid overuse [V].

**7. Text.** `TextRenderer` (iOS 17+) can access lines, runs and glyphs. `TextAttribute` marks words, and it combines with transitions for per-line/per-word animation [V]. No built-in "lyrics" effect exists [U].
SF Pro (and its rounded variant): "over 150 languages across Latin, Greek, and Cyrillic". New York: "supports Latin, Greek, and Cyrillic" [V]. Turkish is not named for either font, so ğ ş ç ö ü ı İ is likely but **must be tested on device** [U]. Uppercasing needs a Turkish locale (i→İ) [U].

**8. Entry points.** Controls (WidgetKit) work in Control Center, on the Lock Screen and on the Action Button. An `OpenIntent` control launches the app [V]. `AudioRecordingIntent` must start and keep a Live Activity, or "the audio recording stops" [V]. Forum reports say recording fails to start from a locked device (iOS 26), with no Apple answer [U]. Lock Screen widgets: tapping opens the app [U].
iOS 27 adds `supportedModes` (foreground/background) [V]. Plan: one tap opens the app straight into listening. Treat a locked-phone background start as an experiment.

**9. Accessibility.** Glass adapts automatically [V]:
- Reduce Transparency: frostier glass.
- Increase Contrast: black/white glass with borders.
- Reduce Motion: no elastic glass.

The HIG says Reduce Motion should cut zoom, scaling and peripheral motion. Use fades instead of x/y/z moves. "Avoid animating into and out of blurs", which affects our choice screen [V]. Contrast must be 4.5:1 for text up to 17 pt [V]. Support text enlarged to at least 200% [V]. Minimum tap target is 44×44 pt [V].

## Sources
- Applying Liquid Glass to custom views: https://developer.apple.com/documentation/swiftui/applying-liquid-glass-to-custom-views
- glassEffect(_:in:): https://developer.apple.com/documentation/swiftui/view/glasseffect(_:in:)
- HIG Materials: https://developer.apple.com/design/human-interface-guidelines/materials
- HIG Tab bars: https://developer.apple.com/design/human-interface-guidelines/tab-bars
- HIG Motion: https://developer.apple.com/design/human-interface-guidelines/motion
- HIG Accessibility: https://developer.apple.com/design/human-interface-guidelines/accessibility
- HIG Playing haptics: https://developer.apple.com/design/human-interface-guidelines/playing-haptics
- WWDC25 219 Meet Liquid Glass: https://developer.apple.com/videos/play/wwdc2025/219/
- WWDC25 323 Build a SwiftUI app with the new design: https://developer.apple.com/videos/play/wwdc2025/323/
- WWDC25 356 Get to know the new design system: https://developer.apple.com/videos/play/wwdc2025/356/
- WWDC24 10151 Create custom visual effects with SwiftUI: https://developer.apple.com/videos/play/wwdc2024/10151/
- WWDC23 10158 Animate with springs: https://developer.apple.com/videos/play/wwdc2023/10158/
- SwiftUI updates (TabRole.prominent, iOS 27): https://developer.apple.com/documentation/updates/swiftui
- TabRole.search: https://developer.apple.com/documentation/swiftui/tabrole/search
- TabRole.prominent: https://developer.apple.com/documentation/swiftui/tabrole/prominent
- tabViewBottomAccessory(isEnabled:content:): https://developer.apple.com/documentation/swiftui/view/tabviewbottomaccessory(isenabled:content:)
- TabBarMinimizeBehavior: https://developer.apple.com/documentation/swiftui/tabbarminimizebehavior
- ConcentricRectangle: https://developer.apple.com/documentation/swiftui/concentricrectangle
- TimelineSchedule.animation(minimumInterval:paused:): https://developer.apple.com/documentation/swiftui/timelineschedule/animation(minimuminterval:paused:)
- isLowPowerModeEnabled: https://developer.apple.com/documentation/foundation/processinfo/islowpowermodeenabled
- KeyframeAnimator: https://developer.apple.com/documentation/swiftui/keyframeanimator
- matchedTransitionSource: https://developer.apple.com/documentation/swiftui/view/matchedtransitionsource(id:in:)
- SensoryFeedback: https://developer.apple.com/documentation/swiftui/sensoryfeedback
- Playing a custom haptic pattern from a file: https://developer.apple.com/documentation/corehaptics/playing-a-custom-haptic-pattern-from-a-file
- setAllowHapticsAndSystemSoundsDuringRecording: https://developer.apple.com/documentation/avfaudio/avaudiosession/setallowhapticsandsystemsoundsduringrecording(_:)
- AVAudioSession.Category.ambient: https://developer.apple.com/documentation/avfaudio/avaudiosession/category-swift.struct/ambient
- TextRenderer: https://developer.apple.com/documentation/swiftui/textrenderer
- Apple Fonts: https://developer.apple.com/fonts/
- Controls refinements (Action button, OpenIntent): https://developer.apple.com/documentation/widgetkit/adding-refinements-and-configuration-to-controls
- AudioRecordingIntent: https://developer.apple.com/documentation/appintents/audiorecordingintent
- App Intents updates: https://developer.apple.com/documentation/updates/appintents
- Forum, AudioRecordingIntent on Lock Screen (iOS 26, unanswered): https://developer.apple.com/forums/thread/836958
- Forum, tabViewBottomAccessory 26.1 issues: https://developer.apple.com/forums/thread/806373
- FabBar (third-party, search-role workaround issues): https://github.com/ryanashcraft/fabbar
- iOS 26.1 Liquid Glass "Tinted" setting (TechCrunch): https://techcrunch.com/2025/10/20/apple-will-let-users-roll-back-the-liquid-glass-look-with-new-tinted-option
- ProMotion opt-in (secondary): https://appleinsider.com/articles/21/09/25/apple-tells-developers-how-to-use-120hz-promotion-for-iphone-13-pro
