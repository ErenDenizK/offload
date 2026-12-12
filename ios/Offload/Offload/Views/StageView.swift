import SwiftUI
import OffloadKit
import OffloadCore

/// Feeling: being listened to. The stage comes over the blurred home in the prototype's look (StageLook); the words
/// appear as he says them; nothing he said is lost, whatever happens next. This view only maps the Session's phase
/// onto StageModel and the stage's touches onto AppModel.
struct StageView: View {
    @Environment(\.world) private var world
    @Environment(AppModel.self) private var model
    var drawsBot = true
    var onBotCenter: (CGPoint) -> Void = { _ in }
    var onHeardFrame: (CGRect) -> Void = { _ in }
    var onSettings: (() -> Void)? = nil
    /// Opens settings on the key page (a missing, refused or spent key).
    var onKeyPage: () -> Void = {}
    @FocusState private var fieldFocused: Bool
    @State private var draft = ""
    /// The last words heard (the placing phase carries only the caught spans; the transcript is these).
    @State private var lastWords = ""
    /// The height left above the keyboard (the stage itself ignores the keyboard).
    @State private var available: CGFloat = 0

    var body: some View {
        ZStack {
            world.resolve(Tokens.Surfaces.stageVeil.ground!, area: world.palette.fg).color.ignoresSafeArea()
            Color.clear.onGeometryChange(for: CGFloat.self, of: { $0.size.height }) { available = $0 }
            GeometryReader { geo in
                StageLook(model: look, size: geo.size, editor: editable ? AnyView(field) : nil,
                          onKey: key, onTalk: talk, onBot: bot, onSettings: onSettings, drawsBot: drawsBot, onBotCenter: onBotCenter, onHeardFrame: onHeardFrame,
                          keyboard: available > 0 ? max(0, geo.size.height - available) : 0)
            }
            .ignoresSafeArea(.keyboard)
        }
        .onChange(of: model.typing, initial: true) { fieldFocused = model.typing }
        .onChange(of: phaseWords, initial: true) {
            // While he types, the field is the source; the stream only echoes it back.
            if !phaseWords.isEmpty { lastWords = phaseWords }
            if case .listening = model.session.phase, model.typing { return }
            draft = phaseWords
        }
    }

    private var phaseWords: String {
        switch model.session.phase {
        case .listening(let w), .thinking(let w), .notPlaced(let w, _), .held(let w, _): return w
        case .unclear(let w, _, _): return w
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

    /// The Session's phase as the stage shows it.
    private var look: StageModel {
        let w = Lyric(text: phaseWords)
        let line = model.session.line.map(Words.bot)
        func ask(_ items: [(String, () -> Void)]) -> [MenuItem] { items.map { MenuItem(label: $0.0, tap: $0.1) } }
        let close = (String(localized: "stage.close"), { model.send(.dismiss) })
        let again = (String(localized: "stage.again"), { model.resend(draft) })
        let keyPage = (String(localized: "failure.openKey"), { onKeyPage() })
        func keyFirst(_ f: InterpretFailure) -> [(String, () -> Void)] {
            switch f { case .noKey, .keyRejected, .spendLimit: return [keyPage]; default: return [] }
        }
        var m: StageModel
        switch model.session.phase {
        case .listening(let words):
            if model.waiting {
                m = StageModel(phase: .wait, botLine: String(localized: "stage.wait.line"), note: String(localized: "stage.wait.hint"))
            } else if model.typing { m = StageModel(phase: .typing, keyLit: true) }
            else if words.isEmpty { m = StageModel(phase: .listen, talkLit: true) }
            else { m = StageModel(phase: .speak, current: w, talkLit: true) }
        case .thinking:
            m = StageModel(phase: .think, current: w, dim: true)
        case .held(_, let f):
            m = StageModel(phase: .ask, earlier: [w], botLine: line, ask: ask(keyFirst(f) + [close]))
        case .notPlaced(_, let f):
            m = StageModel(phase: .ask, botLine: line, ask: ask(keyFirst(f) + [again, close]))
        case .unclear(_, let question, let choices):
            m = StageModel(phase: .ask, botLine: question ?? line,
                           ask: ask(choices.map { c in (c, { model.send(.answer(c)) }) } + [again, close]))
        case .proposal(let p):
            let rows = (p.draft?.effect.rows ?? []).prefix(5).map(effectRow).joined(separator: "\n")
            let choices: [(String, () -> Void)] = p.draft != nil
                ? [(String(localized: "proposal.yes"), { model.send(.accept) }), (String(localized: "proposal.no"), { model.send(.decline) })]
                : [(String(localized: "ask.leave"), { model.send(.decline) })]
            m = StageModel(phase: .ask, botLine: proposalLine(p) + turnRows(p.source), ask: ask(choices))
            m.reasons = rows.isEmpty ? nil : rows   // §94.6: under the question, smaller and dimmer, after a gap
        case .assistant(let t):
            m = StageModel(phase: .ask, botLine: (t.text ?? String(localized: "assistant.fallback")) + turnRows(nil),
                           ask: ask(t.answers.map { a in (a, { model.send(.answer(a)) }) } + [close]))
        case .placing(let p):
            // What it heard, each with its place, under the bot's line; the outline ring until it lands.
            // Every thing the turn changed (Session.lastChanges), not only the ones its actions named.
            let heard = model.heardRows(p).map { (area: $0.area, title: $0.title, place: $0.place) }
            // The answer is in: the caught spans light in the transcript (ground grows), the rest steps back.
            let said = lastWords.isEmpty ? draft : lastWords
            m = StageModel(phase: .heard, current: Lyric(text: said, caught: Self.ranges(of: p.caught, in: said)), botLine: line, heard: heard)
        case .idle:
            switch model.notifyAsk {
            case .question?:   // §74 point 7: the one question, after the first timed thing is held
                m = StageModel(phase: .ask, botLine: String(localized: "notify.ask"),
                               ask: ask([(String(localized: "notify.yes"), { model.answerNotifyAsk(true) }),
                                         (String(localized: "notify.no"), { model.answerNotifyAsk(false) })]))
            case .refused?:
                m = StageModel(phase: .ask, botLine: String(localized: "notify.refused"),
                               ask: ask([(String(localized: "stage.close"), { model.closeNotifyAsk() })]))
            case nil:
                m = StageModel(phase: .heard)
            }
        }
        // §90: the lines of what the turn kept about him, with the placing, a question or a draft. A turn that only kept
        // or forgot shows them instead of the heard line, so the stage never looks like nothing happened.
        switch model.session.phase {
        case .placing, .proposal, .assistant:
            m.kept = (model.session.lastChanges?.kept ?? []).map { c in
                switch c {
                case .kept(let f): return (String(localized: "stage.kept \(f.text)"), { model.send(.knows(.forget([f.id]))) })
                case .corrected(let f, _): return (String(localized: "stage.corrected \(f.text)"), { model.send(.knows(.forget([f.id]))) })
                case .forgot(let f): return (String(localized: "stage.forgot \(f.text)"), nil)
                }
            }
            if case .placing = model.session.phase, !m.kept.isEmpty, m.heard.isEmpty { m.botLine = nil }
        default: break
        }
        // 5.1: the bot's name says what touching it does (bot()): speaking, it sends ("Tamam"); typing with words,
        // "Gönder"; thinking, nothing (hidden); everywhere else it closes.
        switch m.phase {
        case .speak: m.botLabel = String(localized: "stage.done")
        case .typing: m.botLabel = draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? String(localized: "stage.close") : String(localized: "stage.send")
        case .think: m.botLabel = nil
        default: break
        }
        let onScreen: Bool = { if case .listening = model.session.phase { return false }
                               if case .thinking = model.session.phase { return false }
                               return true }()
        let all = Self.past(model.session.log, meta: model.logMeta, current: false)
        m.past = onScreen && !all.isEmpty ? Array(all.dropLast()) : all
        for (i, d) in StageLook.dayHeads(m.past, now: model.now).enumerated() { m.past[i].day = d }
        if onScreen { m.saidNow = all.last?.said ?? (phaseWords.isEmpty ? nil : phaseWords) }
        if model.interrupted { m.note = String(localized: "speech.interrupted") }
        else if model.speechDownloading { m.note = String(localized: "speech.downloading") }
        else if let p = model.speechProblem {
            m.note = Words.speech(p)
            if p == .microphoneDenied || p == .recognitionDenied { m.noteLink = String(localized: "speech.settingsTarget") }
        }
        return m
    }

    /// The talk's exchanges from the Session's log (his words, then the bot's lines), oldest first. When the newest
    /// exchange is the one on screen (an answer, a question, a placing), it is left out.
    static func past(_ log: [Session.LogLine], meta: [AppModel.LogMeta] = [], current: Bool) -> [PastExchange] {
        var out: [PastExchange] = []
        for (i, l) in log.enumerated() {
            guard let t = l.text, !t.isEmpty else { continue }
            let m = meta.indices.contains(i) ? meta[i] : nil
            if l.fromUser { out.append(PastExchange(said: t, answers: [], at: m?.at, rows: m?.rows ?? [])) }
            else if !out.isEmpty {
                out[out.count - 1].answers.append(t)
                if out[out.count - 1].answerAt == nil { out[out.count - 1].answerAt = m?.at }
            }
        }
        if current, !out.isEmpty { out.removeLast() }
        return out
    }

    /// Each span found in the transcript (case-insensitive, in order, not overlapping); a span not found is skipped.
    static func ranges(of spans: [String], in text: String) -> [Range<String.Index>] {
        var out: [Range<String.Index>] = [], from = text.startIndex
        for span in spans where !span.isEmpty {
            let r = text.range(of: span, options: [.caseInsensitive, .diacriticInsensitive], range: from..<text.endIndex)
                ?? text.range(of: span, options: [.caseInsensitive, .diacriticInsensitive])
            if let r, !out.contains(where: { $0.overlaps(r) }) { out.append(r); if r.upperBound > from { from = r.upperBound } }
        }
        return out
    }

    /// The typed line, in the current line's place and type.
    private var field: some View {
        let L = Tokens.Stage.lyricCurrent
        return TextField(String(localized: "stage.typePrompt"), text: $draft, axis: .vertical)
            .modifier(TextRoleModifier(role: L.role))
            .foregroundStyle(world.repaint(L.color).color)
            .tint(world.palette.accent.color)
            .focused($fieldFocused)
            .submitLabel(.return)   // the system tints .done blue; the keyboard's key takes no app tint
            .onChange(of: draft) {
                // Return sends (a vertical field turns it into a line break).
                if draft.hasSuffix("\n") { draft.removeLast(); finishTyped(); return }
                if case .listening = model.session.phase { model.type(draft) }
            }
    }

    private func finishTyped() {
        switch model.session.phase {
        case .listening: model.finishListening()
        case .notPlaced, .unclear: model.resend(draft)
        default: break
        }
    }

    // MARK: Touches (the prototype's onBot / ctl-key / ctl-talk)

    private func key() {
        if case .listening = model.session.phase, !model.typing { model.switchToTyping() }
        else if case .listening = model.session.phase { fieldFocused = true }
        else { model.beginListening(voice: false) }
    }

    private func talk() {
        if model.waiting { model.resumeListening() }
        else if case .listening(let w) = model.session.phase, !model.typing {
            // Nothing heard: stop and stay (the wait phase); words heard: send them, as before.
            if w.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { model.stopListeningAndStay() } else { model.finishListening() }
        }
        else { model.beginListening(voice: true) }
    }

    private func bot() {
        switch model.session.phase {
        case .listening(let words):
            if model.typing { draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? model.cancelListening() : finishTyped() }
            else if words.isEmpty { model.cancelListening() } else { model.finishListening() }
        case .thinking: break
        case .idle where model.notifyAsk != nil: model.closeNotifyAsk()
        default: model.send(.dismiss)
        }
    }

    private func proposalLine(_ p: Session.Proposal) -> String {
        switch p.source {
        case .assistant(let line): return line ?? String(localized: "proposal.template")
        case .offer(.dayDoesNotFit(let title)): return String(localized: "offer.dayDoesNotFit \(title)")
        case .offer(.deadlineDoesNotFit(let title)): return String(localized: "offer.deadline \(title)")
        case .offer(.passedWhileAway(let title)): return String(localized: "offer.passed \(title)")
        }
    }

    /// A turn that changed things and then asked or proposed: what it already changed, under its words (the
    /// agent's question or card stands; there is no placing tour). Offers carry no turn.
    private func turnRows(_ source: Session.Proposal.Source?) -> String {
        if case .offer? = source { return "" }
        guard let c = model.session.lastChanges, !c.rows.isEmpty, c.utterance.hasPrefix("held-") else { return "" }
        return "\n" + c.rows.prefix(5).map(effectRow).joined(separator: "\n")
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

}
