import SwiftUI
import OffloadCore
import OffloadKit

/// Feeling: "everything is held". The date, one sentence about the day, the day's things, the bot's
/// one line, and two ways to put something down (speak, type).
struct HomeView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Namespace private var pops
    @State private var popID: ThingID?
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
        let sections = Home.sections(state, now: now)
        ZStack {
            Theme.background.ignoresSafeArea()

            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    header(state, now: now)
                    if !sections.today.isEmpty {
                        label(String(localized: "section.today"))
                        rows(sections.today, now: now)
                    }
                    if !sections.later.isEmpty {
                        label(String(localized: "section.later"))
                        rows(sections.later, now: now)
                    }
                    if sections.today.isEmpty && sections.later.isEmpty {
                        Text(String(localized: "home.empty"))
                            .font(Theme.body)
                            .foregroundStyle(Theme.fg3)
                            .padding(.top, 24)
                    }
                    BotLineView()
                        .padding(.top, 24)
                }
                .padding(.horizontal, Theme.gutter)
                .padding(.bottom, 24)
            }
            .safeAreaInset(edge: .bottom) { controls }
            .blur(radius: stageOpen || popID != nil ? 16 : 0)
            .allowsHitTesting(!stageOpen && popID == nil)

            if let id = popID, let thing = state[id] {
                Theme.scrim
                    .ignoresSafeArea()
                    .contentShape(Rectangle())
                    .onTapGesture { closePop() }
                    .accessibilityAddTraits(.isButton)
                    .accessibilityLabel(String(localized: "pop.close"))
                PopView(thing: thing, now: now, namespace: pops) { choice in
                    model.send(.choose(id, choice.action))
                    closePop()
                }
                .padding(.horizontal, Theme.gutter)
            }

            if stageOpen {
                StageView()
                    .transition(.opacity.combined(with: .scale(scale: 0.96, anchor: .bottom)))
            }
        }
        .animation(Theme.motion(Theme.scene, reduce: reduceMotion), value: stageOpen)
        .sheet(isPresented: $showSettings) { SettingsView() }
    }

    // MARK: Parts

    private func header(_ state: OffloadState, now: Now) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(Words.dateLine(now))
                    .font(Theme.small)
                    .foregroundStyle(Theme.fg3)
                Spacer()
                Button {
                    showSettings = true
                } label: {
                    Image(systemName: "gearshape")
                        .font(Theme.body)
                        .foregroundStyle(Theme.fg3)
                        .frame(width: 44, height: 44)
                }
                .accessibilityLabel(String(localized: "home.settings"))
            }
            Text(Words.header(Home.header(state, now: now)))
                .font(Theme.display)
                .foregroundStyle(Theme.fg)
                .lineLimit(2)
            Text(Words.dayLine(Home.dayLine(state, now: now), on: now.day))
                .font(Theme.small)
                .foregroundStyle(Theme.fg2)
        }
        .padding(.top, 8)
    }

    private func label(_ text: String) -> some View {
        Text(text)
            .font(Theme.micro)
            .foregroundStyle(Theme.fg3)
            .padding(.top, 24)
            .padding(.bottom, 8)
    }

    private func rows(_ things: [Thing], now: Now) -> some View {
        VStack(spacing: 8) {
            ForEach(things) { t in
                if popID == t.id {
                    Color.clear.frame(height: 60)
                } else {
                    Button { openPop(t.id) } label: { ThingRow(thing: t, now: now) }
                        .buttonStyle(.plain)
                        .matchedGeometryEffect(id: t.id, in: pops)
                }
            }
        }
    }

    private var controls: some View {
        HStack(spacing: 16) {
            Spacer()
            Button {
                model.beginListening(voice: false)
            } label: {
                Image(systemName: "keyboard")
                    .font(Theme.lead)
                    .foregroundStyle(Theme.fg2)
                    .frame(width: 56, height: 56)
                    .background(Theme.surface, in: Circle())
            }
            .accessibilityLabel(String(localized: "home.type"))
            Button {
                model.beginListening(voice: true)
            } label: {
                Image(systemName: "mic.fill")
                    .font(Theme.display)
                    .foregroundStyle(Theme.on)
                    .frame(width: 76, height: 76)
                    .background(Theme.accent, in: Circle())
            }
            .accessibilityLabel(String(localized: "home.speak"))
            Spacer()
        }
        .padding(.vertical, 12)
    }

    private func openPop(_ id: ThingID) {
        withAnimation(Theme.motion(Theme.pop, reduce: reduceMotion)) { popID = id }
    }

    private func closePop() {
        withAnimation(Theme.motion(Theme.popClose, reduce: reduceMotion)) { popID = nil }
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

/// The bot's one line, with "Geri al" while the last placing can be undone.
struct BotLineView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        if let line = model.session.line {
            HStack(alignment: .firstTextBaseline, spacing: 12) {
                Circle().fill(Theme.accent).frame(width: 14, height: 14)
                Text(Words.bot(line))
                    .font(Theme.body)
                    .foregroundStyle(Theme.fg2)
                Spacer(minLength: 0)
                if model.session.canUndo {
                    Button(String(localized: "bot.undo")) { model.send(.undo) }
                        .font(Theme.small)
                        .foregroundStyle(Theme.accent)
                }
            }
        }
    }
}
