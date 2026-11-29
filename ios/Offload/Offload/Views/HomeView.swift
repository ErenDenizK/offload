import SwiftUI
import OffloadCore
import OffloadKit

/// Feeling: "everything is held". The date, one sentence about the day, the day's things, the bot's
/// one line, and two ways to put something down (speak, type).
struct HomeView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var showSettings = false

    private var stageOpen: Bool {
        switch model.session.phase {
        case .idle, .placing: return false
        default: return true
        }
    }

    var body: some View {
        let now = model.now
        let state = model.session.state
        ZStack {
            LightView().ignoresSafeArea()

            // The ported home (Home/HomeScreen): fills the device; header at 35 % of the usable height.
            GeometryReader { geo in
                // Outcomes go through the kit's Session (the core applies them; Geri al undoes). No dock on the home
                // (the goldens): the bot at rest is the way in; the stage carries the keyboard and mic controls.
                HomeWithPop(data: HomeData(state, now: now), state: state, height: geo.size.height,
                            choose: { id, action in
                                // The outcome re-lays the list on the settle spring (rows move, appear, leave).
                                withAnimation(Tokens.Motion.animation(Tokens.Motion.settle)) { model.send(.choose(id, action)) }
                            },
                            onBot: { model.beginListening(voice: true) },
                            onBotLong: { showSettings = true })
            }
            .overlay(alignment: .bottomTrailing) {
                // The bot's one line floats above the resting bot (Surfaces.botSay: its right edge and its bottom at
                // the frame's distances from the screen edges).
                let f = Tokens.Layout.frame, s = Tokens.Surfaces.botSay, o = s.origin ?? .zero
                BotLineView()
                    .padding(.leading, Tokens.Space.gutter)
                    .padding(.trailing, f.width - o.x - s.size[0].pt)
                    .padding(.bottom, -o.y - s.size[1].pt)
            }
            .overlay(alignment: .topTrailing) {
                // TEMP (until Eren picks the real entry, BUILD_LOG open questions): a quiet glyph at the top-right.
                Button { showSettings = true } label: {
                    Image(systemName: "gearshape")
                        .font(Tokens.Text.rowMeta.font)
                        .foregroundStyle(Tokens.Surfaces.headerDate.text!.resolve(Tokens.Palette.fg3).color)
                        .frame(width: Tokens.Surfaces.ctl.size[0].pt, height: Tokens.Surfaces.ctl.size[1].pt)
                        .contentShape(Rectangle())
                }
                .padding(.trailing, Tokens.Space.gutter - (Tokens.Surfaces.ctl.size[0].pt - Tokens.TypeScale.body) / 2)
                .accessibilityLabel(String(localized: "home.settings"))
            }
            .blur(radius: stageOpen ? Tokens.Blur.scrim : 0)
            .allowsHitTesting(!stageOpen)

            if stageOpen {
                StageView()
                    .transition(.opacity.combined(with: .scale(scale: 0.96, anchor: .bottom)))
            }
        }
        .animation(Theme.motion(Theme.scene, reduce: reduceMotion), value: stageOpen)
        .sheet(isPresented: $showSettings) { SettingsView() }
    }

}

/// One thing: its area colour, its title, a quiet detail line (area · time · deadline).
struct ThingRow: View {
    let thing: Thing
    let now: Now

    private var closed: Bool {
        thing.state != .open || thing.work?.share(on: now.day)?.status == .closed
    }

    var body: some View {
        HStack(spacing: 14) {
            Circle()
                .fill(closed ? Theme.color(thing.area).opacity(0.35) : Theme.color(thing.area))
                .frame(width: 18, height: 18)
                .overlay {
                    if closed {
                        Image(systemName: "checkmark").font(Theme.micro).foregroundStyle(Theme.on)
                    }
                }
            VStack(alignment: .leading, spacing: 3) {
                Text(verbatim: thing.title)
                    .font(Theme.body)
                    .foregroundStyle(closed ? Theme.fg3 : Theme.fg)
                    .multilineTextAlignment(.leading)
                Text(Words.detail(Home.detail(thing, now: now), now: now))
                    .font(Theme.small)
                    .foregroundStyle(Theme.fg3)
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .frame(minHeight: 60)
        .background(closed ? Theme.ink.opacity(0.4) : Theme.surface, in: RoundedRectangle(cornerRadius: Theme.rThing, style: .continuous))
        .contentShape(RoundedRectangle(cornerRadius: Theme.rThing, style: .continuous))
    }
}

/// The bot's one line in its bubble (Surfaces.botSay), with "Geri al" while the last placing can be undone.
struct BotLineView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        if let line = model.session.line {
            let s = Tokens.Surfaces.botSay
            HStack(alignment: .firstTextBaseline, spacing: s.padding[1]) {
                Text(Words.bot(line))
                    .modifier(TextRoleModifier(role: Tokens.Text.sayFloat))
                    .foregroundStyle(s.text!.resolve(Tokens.Palette.fg).color)
                    .fixedSize(horizontal: false, vertical: true)
                if model.session.canUndo {
                    Button(String(localized: "bot.undo")) { withAnimation(Tokens.Motion.animation(Tokens.Motion.settle)) { model.send(.undo) } }
                        .modifier(TextRoleModifier(role: Tokens.Text.sayFloat))
                        .foregroundStyle(Tokens.Palette.accent.color)
                }
            }
            .padding(EdgeInsets(top: s.padding[0], leading: s.padding[3], bottom: s.padding[2], trailing: s.padding[1]))
            .background(Plate(surface: s))
            .transition(.opacity.combined(with: .scale(scale: Tokens.Press.scale, anchor: .bottomTrailing)))
        }
    }
}
