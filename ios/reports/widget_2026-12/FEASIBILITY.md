# Widget on the Personal Team: feasibility (2026-12-10)

**Feasible, without an App Group.**

## What the Personal Team allows
- **A widget extension: yes.** It is an app extension with its own App ID (`com.erendenizk.offload.widget`). It
  needs no special capability. A free team may register 10 App IDs per 7 days, and its profiles last 7 days;
  the app's own profile already lives by that (the one on this Mac expires 16 Dec).
- **App Groups: no.** Xcode refuses the capability for personal teams ("Personal development teams ... do not
  support the App Groups capability"). Apple's capability table did not render its marks for me. This is
  Xcode's known behaviour, not tried here: trying would register an App ID on Eren's account.
- **Keychain sharing: yes, verified.** The app's current profile on this Mac grants
  `keychain-access-groups = GHN938MQW4.*`, a team wildcard.

## How the app shares its snapshot
- **Where it goes.** On every save, the app writes one small read-only copy as a Keychain item in a shared
  group, `$(AppIdentifierPrefix)com.erendenizk.offload.shared`. The item is this-device-only, never synced, and
  readable after the first unlock, so the widget can read it while the phone is locked.
- **Who can read it.** The widget's entitlement lists only that shared group, so the widget can read only that
  item. The Claude key stays in the app's own default group, out of the widget's reach.
- **What it holds.** Only what the deadline strip shows: the next few deadlines, each with its title, area,
  day and hour, plus the world's id and fullness so the widget can draw the world's tones.
- **What it never holds:** the key, the trace, the cost log, the queue, or transcripts.
- **When it moves to an App Group.** With the paid membership, the same copy moves to an App Group file. This
  is a one-file change (`WidgetShare`).

## One change to the install path
`install_phone.sh` sets `PRODUCT_BUNDLE_IDENTIFIER` on the command line, and that override applies to every
target, so the widget would get the app's own id and signing would fail. The script now sets a base,
`OFFLOAD_BUNDLE_ID`: the app uses it as is, the widget uses it plus `.widget`. This cannot be checked on a
device until the phone is reachable, and it registers one new App ID on Eren's account at the first install.
