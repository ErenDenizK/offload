# The deadline widget (2026-12-10), for the lead to read; not on the phone

`small_and_medium.jpg` (and the two full PNGs): the small and medium widget on the simulator's home screen, with the
light sample. They show what the home's deadline strip shows: the leaf, the hour on the day itself or the days left,
the area, the title, in the stone world's tones. No count, nothing red, nothing past. A tap opens the app (checked
by `WidgetShotUITests`). With nothing ahead it says the strip's own line ("Bu hafta teslim yok.").

## How it is built
- `OffloadWidget/` (target OffloadWidget, an app extension) draws from the app's copy. `Shared/WidgetShare.swift`,
  in both targets, holds the copy's type and the shared Keychain item (FEASIBILITY.md). `Offload/Platform/WidgetFeed.swift`
  writes it after each save: the next six deadlines, worded by the app ("23:59", "5 gün"), and the tones sampled
  from the home's own plates (the strip card on its box, the leaf), so the widget draws no palette of its own.
- The widget turns the days at midnight by itself (a timeline of the next seven midnights). The words for "n gün"
  come from the app, so they follow its language.
- The leaf here is a plain rounded shape, not the app's leaf path; the type is the system's.

## Off by default (the lead's condition)
- `OFFLOAD_WITH_WIDGET` (build setting, default NO) turns on the app's shared group, its Keychain entitlement and the
  embed step. The `Offload` scheme does not build the widget; `OffloadWithWidget` builds it first.
- `install_phone.sh` is unchanged and stays app-only: checked by an unsigned device build in a fresh folder (no
  PlugIns, empty share group, bundle id com.erendenizk.offload).
- `install_phone_widget.sh` is the later install with the widget. Not run: it registers the App ID
  `com.erendenizk.offload.widget` on Eren's account, which waits for his yes.
- Shoot again: build `OffloadWithWidget` with OFFLOAD_WITH_WIDGET=YES, then run `WidgetShotUITests` (WIDGET_OUT,
  WIDGET_SIZE small|medium, WIDGET_ARGS) with the same setting; uninstall the app first to clear old widgets.
