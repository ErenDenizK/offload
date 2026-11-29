import SwiftUI
import OffloadKit
import OffloadCore

/// Feeling: being listened to. The stage comes over the blurred home; the words appear as he says
/// them; nothing he said is lost, whatever happens next.
struct StageView: View {
    @Environment(AppModel.self) private var model
    @FocusState private var fieldFocused: Bool
    @State private var draft = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            conversationLines
            status
            words
            if model.speechDownloading {
                Text(String(localized: "speech.downloading")).font(Theme.small).foregroundStyle(Theme.fg3)
            }
            if let problem = model.speechProblem {
                Text(Words.speech(problem))
                    .font(Theme.small)
                    .foregroundStyle(Theme.fg3)
            }
            Spacer(minLength: 0)
            actions
        }
        .padding(Theme.gutter)
        .padding(.top, 24)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(Theme.scrim.ignoresSafeArea())
        .onChange(of: model.typing, initial: true) { fieldFocused = model.typing }
        .onChange(of: phaseWords, initial: true) {
            // While he types, the field is the source; the stream only echoes it back.
            if case .listening = model.session.phase, model.typing { return }
            draft = phaseWords
        }
    }

    private var phaseWords: String {
        switch model.session.phase {
        case .listening(let w), .thinking(let w), .notPlaced(let w, _), .held(let w, _): return w
        case .unclear(let w, _, _), .dateQuestion(let w, _): return w
        case .proposal(let p): return p.words
        case .assistant(let t): return t.words
        case .idle, .placing: return ""
        }
    }

    private var editable: Bool {
        switch model.session.phase {
        case .listening: return model.typing
        case .notPlaced, .unclear: return true
        default: return false
        }
    }

    @ViewBuilder private var status: some View {
        switch model.session.phase {
        case .listening:
            Text(model.typing ? String(localized: "stage.typing") : String(localized: "stage.listening"))
                .font(Theme.small).foregroundStyle(Theme.fg3)
        case .thinking:
            HStack(spacing: 8) {
                ProgressView().tint(Theme.fg3)
                Text(String(localized: "stage.thinking")).font(Theme.small).foregroundStyle(Theme.fg3)
            }
        case .held, .notPlaced, .unclear:
            if let line = model.session.line {
                Text(Words.bot(line)).font(Theme.body).foregroundStyle(Theme.fg2)
            }
        case .dateQuestion(_, let ask):
            Text(Words.dateQuestion(ask)).font(Theme.body).foregroundStyle(Theme.fg2)
        case .proposal(let p):
            // The card: the one line, then what changes, each in one plain row.
            VStack(alignment: .leading, spacing: 8) {
                Text(proposalLine(p)).font(Theme.body).foregroundStyle(Theme.fg2)
                ForEach(Array((p.draft?.effect.rows ?? []).prefix(5).enumerated()), id: \.offset) { _, row in
                    Text(effectRow(row)).font(Theme.small).foregroundStyle(Theme.fg3)
                }
            }
        case .assistant(let t):
            Text(t.text ?? String(localized: "assistant.fallback")).font(Theme.body).foregroundStyle(Theme.fg2)
        case .idle, .placing:
            EmptyView()
        }
    }

    /// The last two lines of the short conversation, above the current turn.
    @ViewBuilder private var conversationLines: some View {
        let lines = Array(model.session.log.dropLast(currentTurnLines).suffix(2))
        if showsConversation && !lines.isEmpty {
            VStack(alignment: .leading, spacing: 4) {
                ForEach(Array(lines.enumerated()), id: \.offset) { _, line in
                    Text(verbatim: line.text ?? String(localized: "assistant.fallback"))
                        .font(Theme.small)
                        .foregroundStyle(line.fromUser ? Theme.fg3 : Theme.fg2)
                }
            }
        }
    }

    private var showsConversation: Bool {
        switch model.session.phase {
        case .proposal, .assistant, .listening, .thinking: return true
        default: return false
        }
    }

    /// The current turn's own words and line are shown below; the log above shows what came before.
    private var currentTurnLines: Int {
        switch model.session.phase {
        case .proposal(let p):
            if case .assistant = p.source { return 2 }
            return 0
        case .assistant: return 2
        default: return 0
        }
    }

    private func proposalLine(_ p: Session.Proposal) -> String {
        switch p.source {
        case .assistant(let line): return line ?? String(localized: "proposal.template")
        case .gate: return String(localized: "proposal.template")
        case .offer(.dayDoesNotFit(let title)): return String(localized: "offer.dayDoesNotFit \(title)")
        case .offer(.deadlineDoesNotFit(let title)): return String(localized: "offer.deadline \(title)")
        case .offer(.passedWhileAway(let title)): return String(localized: "offer.passed \(title)")
        }
    }

    private func effectRow(_ row: EffectRow) -> String {
        let now = model.now
        switch row.change {
        case .added: return String(localized: "effect.added \(row.title)")
        case .closed: return String(localized: "effect.closed \(row.title)")
        case .dropped: return String(localized: "effect.dropped \(row.title)")
        case .reopened: return String(localized: "effect.reopened \(row.title)")
        case .when(_, let to):
            switch to {
            case .day(let d, let part): return String(localized: "effect.moved \(row.title) \(Words.moment(Moment(d, part: part), now: now))")
            case .time(let d, let t): return String(localized: "effect.moved \(row.title) \(Words.moment(Moment(d, time: t), now: now))")
            case .none, .weekly: return String(localized: "effect.edited \(row.title)")
            }
        case .deadline(_, let to):
            guard let to else { return String(localized: "effect.edited \(row.title)") }
            return String(localized: "effect.deadline \(row.title) \(Words.moment(Moment(to.day, time: to.time), now: now))")
        case .shares: return String(localized: "effect.shares \(row.title)")
        case .edited: return String(localized: "effect.edited \(row.title)")
        }
    }

    @ViewBuilder private var words: some View {
        if editable {
            TextField(String(localized: "stage.typePrompt"), text: $draft, axis: .vertical)
                .font(Theme.lyric)
                .foregroundStyle(Theme.fg)
                .focused($fieldFocused)
                .onChange(of: draft) {
                    if case .listening = model.session.phase { model.type(draft) }
                }
        } else {
            Text(verbatim: phaseWords.isEmpty ? "…" : phaseWords)
                .font(Theme.lyric)
                .foregroundStyle(Theme.fg)
                .frame(maxWidth: .infinity, alignment: .leading)
                .animation(Theme.quick, value: phaseWords)
        }
    }

    @ViewBuilder private var actions: some View {
        switch model.session.phase {
        case .listening:
            HStack(spacing: 12) {
                button(String(localized: "stage.cancel"), primary: false) { model.cancelListening() }
                if !model.typing {
                    Button { model.switchToTyping() } label: {
                        Image(systemName: "keyboard").font(Theme.lead).foregroundStyle(Theme.fg2).frame(width: 48, height: 48)
                    }
                    .accessibilityLabel(String(localized: "home.type"))
                }
                button(String(localized: "stage.done"), primary: true) { model.finishListening() }
            }
        case .thinking:
            button(String(localized: "stage.close"), primary: false) { model.send(.cancel) }
        case .unclear(_, _, let choices):
            VStack(spacing: 8) {
                ForEach(choices, id: \.self) { c in
                    button(c, primary: true) { model.send(.answer(c)) }
                }
                HStack(spacing: 12) {
                    button(String(localized: "stage.close"), primary: false) { model.send(.dismiss) }
                    button(String(localized: "stage.again"), primary: true) { model.resend(draft) }
                }
            }
        case .notPlaced:
            HStack(spacing: 12) {
                button(String(localized: "stage.close"), primary: false) { model.send(.dismiss) }
                button(String(localized: "stage.again"), primary: true) { model.resend(draft) }
            }
        case .held:
            button(String(localized: "stage.close"), primary: true) { model.send(.dismiss) }
        case .dateQuestion(_, let ask):
            // The candidates as choices; or he says or types the answer, read by the same date resolver.
            VStack(spacing: 8) {
                ForEach(ask.candidates, id: \.self) { c in
                    button(Words.moment(c, now: model.now), primary: true) { model.send(.pickDate(c)) }
                }
                HStack(spacing: 12) {
                    button(String(localized: "ask.leave"), primary: false) { model.send(.dismiss) }
                    Button { model.beginListening(voice: false) } label: {
                        Image(systemName: "keyboard").font(Theme.lead).foregroundStyle(Theme.fg2).frame(width: 48, height: 48)
                    }
                    .accessibilityLabel(String(localized: "home.type"))
                    Button { model.beginListening(voice: true) } label: {
                        Image(systemName: "mic.fill").font(Theme.lead).foregroundStyle(Theme.fg2).frame(width: 48, height: 48)
                    }
                    .accessibilityLabel(String(localized: "home.speak"))
                }
            }
        case .proposal(let p):
            VStack(spacing: 8) {
                if p.draft != nil {
                    HStack(spacing: 12) {
                        button(String(localized: "proposal.no"), primary: false) { model.send(.decline) }
                        button(String(localized: "proposal.yes"), primary: true) { model.send(.accept) }
                    }
                }
                HStack(spacing: 12) {
                    if p.draft == nil {
                        button(String(localized: "ask.leave"), primary: false) { model.send(.decline) }
                    }
                    talkButtons
                }
            }
        case .assistant(let t):
            VStack(spacing: 8) {
                ForEach(t.answers, id: \.self) { a in
                    button(a, primary: true) { model.send(.answer(a)) }
                }
                HStack(spacing: 12) {
                    button(String(localized: "stage.close"), primary: false) { model.send(.dismiss) }
                    talkButtons
                }
            }
        case .idle, .placing:
            EmptyView()
        }
    }

    /// Say or type something else: the words go to the assistant (the open card keeps the conversation).
    private var talkButtons: some View {
        HStack(spacing: 12) {
            Button { model.beginListening(voice: false) } label: {
                Image(systemName: "keyboard").font(Theme.lead).foregroundStyle(Theme.fg2).frame(width: 48, height: 48)
            }
            .accessibilityLabel(String(localized: "home.type"))
            Button { model.beginListening(voice: true) } label: {
                Image(systemName: "mic.fill").font(Theme.lead).foregroundStyle(Theme.fg2).frame(width: 48, height: 48)
            }
            .accessibilityLabel(String(localized: "home.speak"))
        }
    }

    private func button(_ title: String, primary: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(verbatim: title)
                .font(Theme.strong)
                .foregroundStyle(primary ? Theme.on : Theme.fg2)
                .frame(maxWidth: .infinity, minHeight: 48)
                .background(primary ? Theme.cream : Theme.surface, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
        .buttonStyle(.plain)
    }
}
