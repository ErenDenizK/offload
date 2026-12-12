import SwiftUI
import OffloadCore
import OffloadKit

/// Feeling: "everything is held". The date, one sentence about the day, the day's things, the bot's
/// one line, and two ways to put something down (speak, type).
struct HomeView: View {
    @Environment(\.accessibilityReduceTransparency) private var systemReduceTransparency
    private var reduceTransparency: Bool { systemReduceTransparency || A11y.forceReduceTransparency }
    @Environment(AppModel.self) private var model
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase
    @State private var showSettings = false
    @State private var settingsStart: SetPage?
    /// The one bot flies between its rest and the stage on `travel` (recorded stage.open / stage.close).
    @State private var travelling = false
    @State private var atStage = false
    @State private var stageBot: CGPoint?
    /// Low Power Mode holds the light still (as Reduce Motion does); the adaptive quality steps are not ported yet.
    @State private var lowPower = ProcessInfo.processInfo.isLowPowerModeEnabled

    /// While placing, the stage shows what it heard (ring rows) for `heardHold`, then closes so the things land home.
    @State private var showingHeard = false
    /// The stage's first heard row, in global space (carry one: the one new thing is lifted from there).
    @State private var heardFrame: CGRect?
    /// D64 #15: while the talk goes on (the stage is open), the home stays as it was when the stage opened; what the
    /// turns changed shows only when the talk ends, through the tour (also after a turn that ended in a question or
    /// a proposal, answered or dismissed). `frozenAt` is the last change set already shown then.
    @State private var frozen: OffloadState?
    @State private var frozenAt: String?
    /// Every change the turns of this talk made (in order, by thing), so a tour at its end visits the earlier
    /// turns' changes too, not only the last turn's (an ask answered by a turn that places).
    @State private var talkRows: [(id: String, added: Bool)] = []
    /// The tour after placing (Home/Tour.swift) and the pop controller whose source frames it reads.
    @State private var tour = TourState()
    @State private var pop = PopController()
    /// The world picker (§65): the home itself is the editor while it is open.
    @State private var picker = WorldPickerState()
    #if DEBUG
    /// -tourProbe (TourVisitUITests): the last tour's visits with a frame and how many arrived in the sweep.
    @State private var tourProbe = ""
    #endif
    @State private var homeSize: CGSize = .zero
    @State private var stageBow: CGSize = .zero
    @State private var lineOn = true
    @State private var lineAt = Date()
    /// A finger on the line (its "Geri al" or the line itself): the line's own clock waits (D51 #11, D53 #7).
    @State private var lineHeld = false
    @State private var homeOrigin: CGPoint = .zero
    /// The nod fires with the outcome (the prototype has no delay); the pop bot is still, so the resting one nods
    /// as the pop leaves.
    static let nodDelay: Double = 0
    /// §94.1, §96: the line and the card hold 2.0 s + 0.4 s per changed thing, at most 4 s, before the stage closes; a tap
    /// on the stage ends the hold at once. Local until the lead moves them into the tokens (they replace Tokens.Stage.Hold).
    static let holdBase: Double = 2.0, holdPerThing: Double = 0.4, holdMax: Double = 4.0
    static func heardHold(rows: Int) -> Double { min(holdMax, holdBase + holdPerThing * Double(rows)) }
    /// Bumped by a tap on the stage while it holds what it placed (§94.1).
    @State private var holdTap = 0

    /// 3.8: relaunched at step 8, the phase is idle and his words wait in the queue: the key step shows them again.
    private var resumedKeyWords: String? {
        guard model.firstRun == .key, case .idle = model.session.phase else { return nil }
        return model.session.queue.first?.text
    }

    private var stageOpen: Bool {
        switch model.session.phase {
        case .idle: return model.notifyAsk != nil || resumedKeyWords != nil
        case .placing: return showingHeard
        default: return true
        }
    }

    var body: some View {
        // Re-read the clock each minute: the day turns over while the app stays open (midnight rollover).
        TimelineView(.everyMinute) { _ in
            content
            #if DEBUG
                .onAppear { DevLog.shared.event("home-content", ["on": 1]) }   // picker-open diagnosis: identity changes
                .onDisappear { DevLog.shared.event("home-content", ["on": 0]) }
            #endif
        }
            .modifier(FirstRunLayer(model: model, picker: picker, openPicker: openPicker))
    }

    @ViewBuilder private var content: some View {
        let now = model.now
        let state = frozen ?? model.session.state
        ZStack {
            LiveLight(still: reduceMotion || lowPower || Self.stillLight).ignoresSafeArea()
                .accessibilityHidden(true)   // access A5: the light is not an element
                .onAppear { QualityGovernor.shared.start() }
                .onReceive(NotificationCenter.default.publisher(for: .NSProcessInfoPowerStateDidChange)) { _ in
                    lowPower = ProcessInfo.processInfo.isLowPowerModeEnabled
                }

            // The ported home (Home/HomeScreen): fills the device; header at 35 % of the usable height.
            GeometryReader { geo in
                // Outcomes go through the kit's Session (the core applies them; Geri al undoes). No dock on the home
                // (the goldens): the bot at rest is the way in; the stage carries the keyboard and mic controls.
                // HomeView's body runs ~7 times per stage open or close (phase, travel, bow); the home is rebuilt only
                // when what it shows changes (2026-12-01: 14 HomeScreen bodies a transition before, 2 now).
                let restingBot = !stageOpen && !travelling && tour.bot == nil
                // §84.3: while the bot's line shows at the bottom, the past line under the list gives way.
                let lineShown = (lineOn || model.botLineOverride?.sticky == true) && restingBot && !pop.isOpen
                StableHome(key: [state, now, geo.size.height, restingBot, reduceMotion, model.picking, lineShown, model.relationsOn], pastHidden: lineShown) { HomeWithPop(data: HomeData(state, now: now, relations: model.relationsOn), state: state, height: geo.size.height,
                            choose: { id, action in
                                // A move: the thing waits unseen in its new place, the pop closes into its old place,
                                // and the bot carries it over (runTour `carry`).
                                let moves = Self.moves(action) && !reduceMotion, src = pop.from, srcScroll = pop.fromScroll
                                // The carried thing looks as it did where it was touched (its row before the change).
                                let before = HomeData(model.session.state, now: model.now, relations: model.relationsOn)
                                let shown = (before.today + before.picks + (before.pinned.map { [$0.share] } ?? [])).first { $0.id == pop.sourceKey }
                                if moves { pop.keepSource = true; tour.pending.insert(id.rawValue) }
                                #if DEBUG
                                MotionProbe.appRun()   // `-probeRun motion.<id>`: probes the outcome in the app itself
                                #endif
                                // The outcome re-lays the list (rows move, appear, leave). A thing that leaves for
                                // another day re-lays it on `stack`, as the prototype's render FLIP moves every element
                                // (core.js:2093–2101): the rows below and the scroll clamp of the shorter column
                                // (HomeScreen ColumnFloor) then run on one spring, so nothing on screen jumps. A form
                                // change in place (done, dropped) stays on `settle`.
                                withAnimation(Anim.spring(Self.moves(action) ? Tokens.Motion.stack : Tokens.Motion.settle)) { model.send(.choose(id, action)) }
                                // Prototype botFeel: a closed thing, share or work → the settled breath; a dropped one → a nod.
                                if let g = Self.gesture(action) {
                                    BotCue.play(g, after: Self.nodDelay)
                                    // The light gathers where it settled (done, dropped, a share or a work closed).
                                    let at = pop.at
                                    if at != .zero { LightInputs.shared.settle(at: CGPoint(x: at.midX, y: at.midY), in: Self.screenSize, now: CACurrentMediaTime()) }
                                }
                                // Moved to another day: the bot takes it there (the tour, one stop), once the pop is gone.
                                if Self.moves(action) {
                                    Task {
                                        let thing = model.session.state.things.first { $0.id == id }
                                        let carry = moves && src != .zero ? thing.map { Carried(id: id.rawValue, row: shown ?? HomeData.row($0, now: model.now), from: src, scroll: srcScroll) } : nil
                                        if let carry {
                                            // The thing stays where the pop set it down (it is there when the plate lands).
                                            await Self.until { pop.p.target == 0 && pop.p.value < Self.landedAt }
                                            tour.carried = carry; tour.held = 0
                                        }
                                        // The pop's bot is home when the pop has left (the travel spring settles).
                                        await Self.until { !pop.isOpen }
                                        await waitForTourSlot()
                                        if let carry { tour.carried = carry }   // a cut tour's end cleared it
                                        tour.active = true
                                        await runTour(added: [], changed: [id.rawValue], fromStage: false, carry: carry)
                                    }
                                }
                            },
                            controller: pop,
                            // Step 7 after "Atla" (no microphone): the stage opens on the keyboard.
                            onBot: { model.beginListening(voice: model.firstRun != .firstThing || Permissions.mic == .granted) },
                            onBotLong: { showSettings = true },
                            restingBot: restingBot, picker: picker) }.equatable()
                    .id(model.dataGeneration)   // a new data set: a new home, built from scratch
                    .environment(\.tour, tour)
                    .environment(\.picking, model.picking)
                    .environment(\.waitingWords, waitingWords)
                    .modifier(PickerSwipe(picker: picker, on: model.picking))
                    // Any touch during the tour finishes it at once (prototype: tap or scroll ends the tour).
                    .simultaneousGesture(DragGesture(minimumDistance: 0).onChanged { _ in if tour.active { tour.cut += 1 } }, including: tour.active ? .all : .subviews)
                    // A touch or scroll on the home hushes the bot's line (prototype pointerdown / scroll → hushFloat).
                    .simultaneousGesture(DragGesture(minimumDistance: 0).onChanged { _ in
                        IdleProps.shared.poke()   // §97: any touch puts the resting bot's prop away at once
                        if lineOn, !tour.active, Date().timeIntervalSince(lineAt) > BotLineView.hushAfter { lineOn = false }
                    })
            }
            .ignoresSafeArea(.keyboard)
            .overlay(alignment: .bottomTrailing) {
                // T76 #4 (Eren): the bot's line opens sideways along the bottom, out of the resting bot toward the
                // left, in the bot's own band (the bottom the fade leaves free): its right end `lineToBot` from the
                // bot, its bottom so that two lines reach the bot's top and never above it. It opens only while the
                // bot rests where he can see it (not travelling, no tour, no pop, no stage).
                let sticky = model.botLineOverride?.sticky == true
                let d = BotView.diameter, shown = (lineOn || sticky) && !stageOpen && !pop.isOpen && !travelling && tour.bot == nil
                BotLineView(on: shown, onHold: { lineHeld = $0 })
                    // D51 #11 / D53 #7: "Geri al" never left; the line leaves by itself after lineLife of being in
                    // view, its clock paused while a finger is on it or a tour runs.
                    .task(id: shown ? lineAt : nil) {
                        guard shown, !sticky else { return }
                        var seen = 0.0
                        while seen < BotLineView.lineLife {
                            try? await Task.sleep(for: .seconds(0.25))
                            if Task.isCancelled { return }
                            if !lineHeld && !tour.active { seen += 0.25 }
                        }
                        lineOn = false
                        if model.botLineOverride != nil { model.botLineOverride = nil }   // "Sonra"'s promise, once
                    }
                    .animation(Anim.spring(Tokens.Motion.quick), value: shown)
                    .padding(.leading, Tokens.Space.gutter)
                    .padding(.trailing, BotView.rightGap + d + BotLineView.lineToBot)
                    .padding(.bottom, BotView.bottomGap + max(0, d - BotLineView.twoLines))
            }
            .blur(radius: stageOpen || showSettings || model.firstRun == .voice ? Tokens.Blur.scrim : 0)
            .overlay { if reduceTransparency && (stageOpen || showSettings || model.firstRun == .voice) { OpaqueVeil() } }   // 5.2
            .allowsHitTesting(!stageOpen)

            if stageOpen, model.firstRun == .key, case .held(let words, _) = model.session.phase {
                FirstRunKey(words: words).transition(.opacity)   // step 8 in place of the stage's held line
            } else if let words = resumedKeyWords {
                FirstRunKey(words: words).transition(.opacity)
            } else if stageOpen {
                StageView(drawsBot: !travelling, onBotCenter: { stageBot = $0 }, onHeardFrame: { heardFrame = $0 }, onSettings: { showSettings = true },
                          onKeyPage: { settingsStart = .key; showSettings = true })
                    .simultaneousGesture(TapGesture().onEnded { if showingHeard { holdTap += 1 } })   // §94.1: a tap ends the hold
                    .transition(.opacity)
            }
            // Above the blur and the stage: the one bot in flight.
            GeometryReader { geo in travellingBot(geo) }.allowsHitTesting(false).ignoresSafeArea(.keyboard)
            #if DEBUG
            if ProcessInfo.processInfo.arguments.contains("-tourProbe") {
                Text(verbatim: tourProbe.isEmpty ? "none" : tourProbe).font(.system(size: 1)).opacity(0.01)
                    .accessibilityIdentifier("tour.probe").allowsHitTesting(false)
            }
            #endif
            if model.picking, !pickerBarDropped {
                WorldPickerBar(picker: picker, onDone: closePicker).transition(.opacity)
                    .environment(\.picking, false)   // the picker's own controls answer while the home does not (batch 2.4)
            }
        }
        .animation(reduceMotion ? .easeInOut(duration: Tokens.Motion.reducedMotionFade) : Anim.spring(Tokens.Motion.scene), value: stageOpen)
        #if DEBUG
        .background { T80Probe(pop: pop, utterance: model.session.lastChanges?.utterance) }   // T80 #1 row moves
        #endif
        .onChange(of: isPlacing) {
            guard isPlacing, case .placing(let p) = model.session.phase else { return }
            showingHeard = true
            // 4.6: the outcome's contact, as the pop plays it: a closed thing or part ticks (a work closes whole),
            // a dropped one drops; anything else lands. One contact per placing.
            let rows = model.session.lastChanges?.rows ?? []
            let contact: Contact = {
                if let c = rows.first(where: { $0.change == .closed }) {
                    return model.session.state.things.first { $0.id == c.id }?.work != nil ? .whole : .tick
                }
                return rows.contains { $0.change == .dropped } ? .drop : .land
            }()
            Feedback.shared.play(contact)
            #if DEBUG
            model.lastContact = "\(contact)"
            #endif
            let placed = model.placed(p)
            var added = placed.added.map(\.rawValue), changed = placed.changed.map(\.rawValue)
            // The earlier turns of this talk: their changes are visited too.
            for row in talkRows where !(added + changed).contains(row.id) { if row.added { added.append(row.id) } else { changed.append(row.id) } }
            talkRows = []
            // The new things wait clear until the bot brings them (they are in the state already).
            let visits = !(added + changed).isEmpty, busy = tour.active
            if !busy { tour.pending = Set(added); tour.glowAt = [:]; tour.active = visits }
            Task {
                // §90: a kept line carries "Unut"; it stays long enough to read and reach (AppModel.keptLineSeconds).
                let kept = model.session.lastChanges?.kept.isEmpty == false
                let hold = max(Self.heardHold(rows: added.count + changed.count), kept ? AppModel.keptLineSeconds : 0)
                let tapAt = holdTap, end = Date().addingTimeInterval(hold)
                while Date() < end, holdTap == tapAt { try? await Task.sleep(for: .seconds(0.05)) }
                if busy && visits {   // another tour still runs: it is cut, this one waits for it to end
                    await waitForTourSlot()
                    tour.pending = Set(added); tour.glowAt = [:]; tour.active = true
                }
                // Carry one (lead, 12 Dec): one new thing is lifted from the stage card's row at the end of the hold and
                // carried down to its place while the home scrolls beneath. Several things stay as before.
                var carry: Carried?
                if visits, tour.active, !reduceMotion, added.count == 1, changed.isEmpty, let f = heardFrame,
                   let t = model.session.state.things.first(where: { $0.id.rawValue == added[0] }) {
                    carry = Carried(id: added[0], row: HomeData.row(t, now: model.now),
                                    from: f.offsetBy(dx: -homeOrigin.x, dy: -homeOrigin.y), fixed: true)
                    tour.carried = carry; tour.held = 0
                }
                heardFrame = nil
                if visits && tour.active { await runTour(added: added, changed: changed, carry: carry) } else { showingHeard = false }
                BotCue.play(.settled, after: Self.nodDelay)   // placing held (prototype endTour → settle "held")
            }
        }
        .onChange(of: stageOpen) { releaseOrFreeze() }
        // §97: the resting bot may take out a prop now and then, only while nothing else is going on.
        .onChange(of: idleReady, initial: true) { IdleProps.shared.setResting(idleReady, reduceMotion: reduceMotion || A11y.forceReduceMotion) }
        // §74 point 7: the one question comes once the home has settled (no talk, no tour, no pop).
        .onChange(of: tour.active) { askToNotifyWhenSettled() }
        .onChange(of: model.notifyAskPending) { askToNotifyWhenSettled() }
        // A reminder tapped: the bot shows that thing on the home (its day, the thing lit), as a tour of one.
        .onChange(of: model.openFromReminderTick, initial: true) {
            guard let id = model.openFromReminder?.rawValue else { return }
            Task {
                try? await Task.sleep(for: .seconds(0.8))   // a cold launch: the home lays out first
                guard model.openFromReminder?.rawValue == id, !stageOpen, !pop.isOpen else { return }
                model.openFromReminder = nil
                await waitForTourSlot()
                tour.pending = []; tour.glowAt = [:]; tour.active = true
                await runTour(added: [], changed: [id], fromStage: false)
            }
        }
        #if DEBUG
        .overlay(alignment: .topLeading) {   // the pending reminders, for the UI tests (they cannot read iOS's list)
            Color.clear.frame(width: 1, height: 1)
                .accessibilityElement().accessibilityIdentifier("debug.pending").accessibilityValue(model.pendingProbe)
        }
        .overlay(alignment: .bottomLeading) {   // batch 3.3: how often the app was told it appeared
            Color.clear.frame(width: 1, height: 1)
                .accessibilityElement().accessibilityIdentifier("debug.appeared").accessibilityValue("\(model.appearedCount)")
        }
        .overlay(alignment: .bottomTrailing) {   // batch 4.6: the last placing's contact
            Color.clear.frame(width: 1, height: 1)
                .accessibilityElement().accessibilityIdentifier("debug.contact").accessibilityValue(model.lastContact)
        }
        .overlay(alignment: .topTrailing) {   // the contrast study: the world's text tones as drawn now (-paletteProbe)
            if ProcessInfo.processInfo.arguments.contains("-paletteProbe") {
                let P = model.world.palette
                let hex = { (c: RGBA) in c.bytes.map { String(format: "%02x", $0) }.joined() }
                Color.clear.frame(width: 1, height: 1)
                    .accessibilityElement().accessibilityIdentifier("debug.palette")
                    .accessibilityValue(Text(verbatim: "fg=\(hex(P.fg)) fg2=\(hex(P.fg2)) fg3=\(hex(P.fg3)) fg4=\(hex(P.fg4)) surface=\(hex(P.surface)) ink=\(hex(P.ink))"))
            }
        }
        .overlay(alignment: .bottomLeading) {   // queue 13: what an export would hold (-exportProbe <title>)
            if let i = ProcessInfo.processInfo.arguments.firstIndex(of: "-exportProbe"), i + 1 < ProcessInfo.processInfo.arguments.count {
                let _ = model.session.state   // re-read on every change
                Color.clear.frame(width: 1, height: 1)
                    .accessibilityElement().accessibilityIdentifier("debug.export")
                    .accessibilityValue(Text(verbatim: model.exportProbe(title: ProcessInfo.processInfo.arguments[i + 1])))
            }
        }
        .overlay(alignment: .topLeading) {   // rung d: early sent, used, dropped; ms from .finish to placed
            Color.clear.frame(width: 1, height: 1)
                .accessibilityElement().accessibilityIdentifier("debug.early")
                .accessibilityValue(Text(verbatim: "\(model.earlyCounts.sent),\(model.earlyCounts.used),\(model.earlyCounts.dropped),\(Int(model.lastFinishToPlacedMs))"))
        }
        .overlay(alignment: .topTrailing) {   // W3: the file an unreadable snapshot was kept aside as
            Color.clear.frame(width: 1, height: 1)
                .accessibilityElement().accessibilityIdentifier("debug.aside").accessibilityValue(model.debugKeptAside)
        }
        #endif
        // The light answers him: it listens while he speaks (his level swells it), calms into one pool while the bot
        // thinks (LightInputs → LightRenderer).
        .onChange(of: lightPhase, initial: true) { LightInputs.shared.set(listening: lightPhase == 1, thinking: lightPhase == 2) }
        // A touch gathers the light softly where it lands (Tokens.Background.Settle), never taking the touch.
        .simultaneousGesture(SpatialTapGesture(coordinateSpace: .global).onEnded { e in
            #if DEBUG
            // T80 #1 diagnosis: where the app saw the tap and the geometry at that moment (the ring is gone, §62).
            DevLog.shared.event("tap", ["x": e.location.x, "y": e.location.y, "topInset": UnderStatusBar.topInset,
                                        "bottomInset": UnderStatusBar.bottomInset, "screenH": Self.screenSize.height,
                                        "homeH": homeSize.height, "homeOriginY": homeOrigin.y, "scroll": pop.scroll,
                                        "stageOpen": stageOpen ? 1 : 0])
            // Which source the tap fell on (pop space: the home's own origin), and every source's frame then.
            logHit(e.location)
            #endif
            guard !reduceMotion, !lowPower else { return }
            LightInputs.shared.touch(at: e.location, in: Self.screenSize, now: CACurrentMediaTime())
        })
        .onChange(of: model.session.lastChanges?.utterance) {
            guard frozen != nil, let ch = model.session.lastChanges, ch.utterance != frozenAt else { return }
            for row in ch.rows where !talkRows.contains(where: { $0.id == row.id.rawValue }) {
                if case .added = row.change { talkRows.append((row.id.rawValue, true)) } else { talkRows.append((row.id.rawValue, false)) }
            }
        }
        .onChange(of: stageOpen) {
            // Leaving for a tour, the bot goes from the stage to the first thing, not home (runTour carries it).
            guard !reduceMotion, !(tour.active && !stageOpen) else { atStage = stageOpen; return }
            travelling = true
            BotCue.play(.antic)
            let a = stageOpen ? restPoint : stagePoint, b = stageOpen ? stagePoint : restPoint, bow = botBow(from: a, to: b)
            withAnimation(Anim.spring(Tokens.Motion.land)) { stageBow = bow }
            Task { try? await Task.sleep(for: .seconds(Self.springSettle(Tokens.Motion.travel) / 1.4 * 0.3))
                withAnimation(Anim.spring(Tokens.Motion.travel)) { stageBow = .zero } }
            withAnimation(Anim.spring(Tokens.Motion.travel), completionCriteria: .logicallyComplete) {
                atStage = stageOpen
            } completion: { travelling = false; BotCue.play(.settle) }   // arrival (prototype botTravel → settle)
        }
        .onChange(of: model.session.line) { lineOn = true; lineAt = Date() }
        // The stage's result comes home as the line (prototype endTour → floatSay), even when its words repeat.
        .onChange(of: stageOpen) { if stageOpen { lineOn = false } else { lineOn = true; lineAt = Date() } }
        .onChange(of: pop.isOpen) { if pop.isOpen { lineOn = false } }
        #if DEBUG
        .onAppear {   // -open settings | picker
            switch UserDefaults.standard.string(forKey: "open") {
            case let o? where o.hasPrefix("settings"): showSettings = true
            case "picker": Task { try? await Task.sleep(for: .seconds(1)); openPicker() }
            default: break
            }
        }
        #endif
        // §60: the stage becomes settings, full height (from its resting bar, or a long press on the bot).
        .overlay {
            if showSettings {
                SettingsView(onClose: { showSettings = false; settingsStart = nil }, onPicker: { showSettings = false; settingsStart = nil; openPicker() },
                             start: settingsStart)
                    .transition(.opacity)
            }
        }
        .animation(reduceMotion ? .easeInOut(duration: Tokens.Motion.reducedMotionFade) : Anim.spring(Tokens.Motion.scene), value: showSettings)
    }

    /// §79: held sentences only. The sentence of the turn in flight sits in the queue too (thinking, placing): it is
    /// not "waiting", or the line would flash on every turn.
    private var waitingWords: Int {
        let n = model.session.queue.waiting.count
        switch model.session.phase {
        case .thinking, .placing: return max(0, n - 1)
        default: return n
        }
    }

    // MARK: The world picker (§65)

    private var pickerBarDropped: Bool {
        #if DEBUG
        return picker.dropBarOnce
        #else
        return false
        #endif
    }

    /// The home becomes the editor: rows and pops rest, the bot goes up to work (think), the bar comes in.
    private func openPicker() {
        guard !model.picking else { return }
        picker.model = model
        picker.size = homeSize.width > 0 ? homeSize : Self.screenSize
        lineOn = false
        pop.locked = true
        tour.mood = .think
        tour.bot = rest
        let up = CGPoint(x: rest.x, y: homeSize.height * NativeChoices.Picker.botTop)
        withAnimation(reduceMotion ? .easeInOut(duration: Tokens.Motion.reducedMotionFade) : Anim.spring(Tokens.Motion.scene)) { model.picking = true }
        withAnimation(reduceMotion ? .easeInOut(duration: Tokens.Motion.reducedMotionFade) : Anim.spring(Tokens.Motion.travel)) { tour.bot = up }
        picker.opened()
        #if DEBUG
        if UserDefaults.standard.bool(forKey: "pickerMeter") { Self.pickerMeter = FrameMeter(); Self.pickerMeter?.start() }   // -pickerMeter YES
        if UserDefaults.standard.bool(forKey: "pickerSweep") {   // -pickerSweep YES: water, fullness 0→1→0 three times, metered
            Task { @MainActor in
                try? await Task.sleep(for: .seconds(2))
                model.worldID = .water
                try? await Task.sleep(for: .seconds(1.5))
                let meter = FrameMeter(); meter.start()
                picker.debugFullness(begin: true)
                for k in 0..<(3 * 120) { picker.debugFullness(0.5 - 0.5 * cos(Double(k) / 120 * 2 * .pi)); try? await Task.sleep(for: .milliseconds(16)) }
                picker.debugFullness(begin: false)
                meter.finish("pickerSweep")
                try? await Task.sleep(for: .seconds(1))
                let swipeMeter = FrameMeter(); swipeMeter.start()
                for d in [-1, 1, -1, 1] { picker.step(d); try? await Task.sleep(for: .seconds(1.6)) }
                swipeMeter.finish("pickerSwipe")
            }
        }
        #endif
    }

    /// Tamam: the bar leaves, the bot comes back to its place (the world is already stored).
    #if DEBUG
    static var pickerMeter: FrameMeter?
    #endif

    private func closePicker() {
        #if DEBUG
        Self.pickerMeter?.finish("picker"); Self.pickerMeter = nil
        #endif
        withAnimation(reduceMotion ? .easeInOut(duration: Tokens.Motion.reducedMotionFade) : Anim.spring(Tokens.Motion.scene)) { model.picking = false }
        pop.locked = false
        withAnimation(reduceMotion ? .easeInOut(duration: Tokens.Motion.reducedMotionFade) : Anim.spring(Tokens.Motion.travel), completionCriteria: .logicallyComplete) {
            tour.bot = rest
        } completion: {
            guard !model.picking else { return }
            tour.bot = nil; tour.mood = nil
            BotCue.play(.settle)
        }
        if model.firstRun == .world {
            picker.requiresSwipeBeforeConfirm = false
            model.advanceFirstRun(to: .voice)
        }
    }

    #if DEBUG
    private func logHit(_ g: CGPoint) {
        let q = CGPoint(x: g.x - homeOrigin.x, y: g.y - homeOrigin.y)
        let hit = pop.sources.first { $0.value.contains(q) }?.key ?? "none"
        var v = Self.frames(pop.sources)
        v["x"] = q.x; v["y"] = q.y; v["scroll"] = pop.scroll
        DevLog.shared.event("tap-hit-" + Self.fileSafe(hit), v)
    }

    static func fileSafe(_ k: String) -> String { k.replacingOccurrences(of: ":", with: "_").replacingOccurrences(of: "/", with: "_") }
    /// Source frames as flat devlog values: `<key>.x/.y/.w/.h`.
    static func frames(_ s: [String: CGRect]) -> [String: Double] {
        var v: [String: Double] = [:]
        for (k, r) in s { v[k + ".x"] = r.minX; v[k + ".y"] = r.minY; v[k + ".w"] = r.width; v[k + ".h"] = r.height }
        return v
    }
    #endif

    /// The bot's gesture for an outcome (prototype botFeel): none for the others (Bugün değil, Geri al).
    static func gesture(_ a: Action) -> BotCue.Gesture? {
        switch a {
        case .close, .closePart, .closeWork: return .settled
        case .drop: return .nod
        default: return nil
        }
    }

    private func askToNotifyWhenSettled() {
        guard model.notifyAskPending else { return }
        Task {
            try? await Task.sleep(for: .seconds(0.8))
            guard !stageOpen, !tour.active, !pop.isOpen else { return }
            model.showNotifyAskIfPending()
        }
    }

    /// Freezes the home as the stage opens; as it closes without a placing (a question or a proposal answered with
    /// no change, or dismissed), shows what the talk changed and tours it. Before the stage→rest flight handler, so
    /// a tour it starts takes the bot.
    private func releaseOrFreeze() {
        if stageOpen {
            if frozen == nil { frozen = model.session.state; frozenAt = model.session.lastChanges?.utterance; talkRows = [] }
            return
        }
        guard frozen != nil, !tour.active else { return }
        frozen = nil
        let rows = talkRows; talkRows = []
        guard !rows.isEmpty, !reduceMotion else { return }
        let added = rows.filter(\.added).map(\.id), changed = rows.filter { !$0.added }.map(\.id)
        tour.pending = Set(added); tour.glowAt = [:]; tour.active = true
        Task { await runTour(added: added, changed: changed) }
    }

    /// The tour (prototype `place`): home order, up to five visits, the rest in one sweep, then the bot goes home.
    private func runTour(added: [String], changed: [String], fromStage: Bool = true, carry: Carried? = nil) async {
        let cutAt = tour.cut
        var alive: Bool { tour.cut == cutAt }
        let d = BotView.diameter
        #if DEBUG
        tourProbe = ""
        DevLog.shared.event("tour-start", ["added": Double(added.count), "changed": Double(changed.count), "fromStage": fromStage ? 1 : 0,
                                           "pending": Double(tour.pending.count)])
        let meter: FrameMeter? = ProcessInfo.processInfo.arguments.contains("-tourMeter") ? FrameMeter() : nil
        meter?.start()
        defer { meter?.finish("tour") }
        #endif
        // Out from the stage: the tour bot starts where the stage's bot is, at the stage's scale (else from its rest).
        tour.bot = fromStage ? stagePoint : rest
        tour.botScale = fromStage ? StageLayout.botScale : 1
        frozen = nil   // the talk is over: the home takes what it changed as the stage leaves (new things wait clear)
        tour.dimmed = []; tour.growFrom = [:]; tour.scroll = nil
        // Carry one: the thing rises from the stage card's row into the stage bot's hold while the stage is still up
        // (the end of the hold), so it is already held when the stage clears and the page starts beneath it.
        if let c = carry, c.fixed, alive, !reduceMotion {
            tour.carried = c
            withAnimation(Anim.spring(Tokens.Motion.carry)) { tour.held = 1 }
            Feedback.shared.play(.selection)
        }
        let order = homeOrder()
        let ids = (added + changed).sorted { (order.firstIndex(of: $0) ?? .max) < (order.firstIndex(of: $1) ?? .max) }
        // §94 second reader (c): the first thing's stack opens under the blur, so the reflow is done before the first
        // landing. (§94.2, the scroll under the blur, is on hold: it did not take on the sim; the home scrolls during
        // the first flight, as before.)
        if showingHeard, let first = ids.first, alive {
            tour.focus = first
            _ = await settledFrame(of: first, alive: { alive })
            try? await Task.sleep(for: .seconds(Self.underBlurSettle))
        }
        showingHeard = false
        if reduceMotion {
            // Access A7 and §94: no flight, no scroll in sight, no growth: each thing appears in its place with its
            // mark, one after another at the tour's pace; the rest together.
            tour.bot = nil
            try? await Task.sleep(for: .seconds(Tokens.Motion.reducedMotionFade))
            for (i, id) in ids.enumerated() where alive && i < Self.visits {
                tour.focus = id
                if let r = await awaitFrame(of: id, alive: { alive }), r.minY < 0.2 * homeSize.height || r.maxY > homeSize.height - 170 {
                    instantScroll(to: id)
                }
                withAnimation(.easeInOut(duration: Tokens.Motion.reducedMotionFade)) {
                    tour.dimmed.formUnion(tour.glowAt.keys)
                    _ = tour.pending.remove(id); tour.glowAt[id] = Date()
                }
                Feedback.shared.play(.land)
                try? await Task.sleep(for: .seconds(Self.reducedPace))
            }
            withAnimation(.easeInOut(duration: Tokens.Motion.reducedMotionFade)) {
                for id in tour.pending { tour.glowAt[id] = Date() }
                tour.pending = []; tour.carried = nil
            }
            tour.focus = nil; tour.bot = nil; tour.active = false
            return
        }
        if let c = carry, c.fixed, alive {
            try? await Task.sleep(for: .seconds(max(0, Self.springSettle(Tokens.Motion.carry) - Self.underBlurSettle)))
        } else if let c = carry, alive {
            // Pick up (D53 #8): the bot goes to the thing where its pop closed, the thing rises into the bot's hold
            // on `carry`, and rides there to its new place (the visit below lands it from the bot).
            tour.carried = c
            let s: CGFloat = 0.62, z = d * s
            let r = c.rect(at: pop.scroll)
            fly(to: CGPoint(x: min(homeSize.width - z / 2 - 4, r.maxX - z * 0.3), y: r.minY + min(r.height / 2, 24)), scale: s)
            try? await Task.sleep(for: .seconds(Self.springSettle(Tokens.Motion.travel) * 0.8))
            if alive {
                withAnimation(Anim.spring(Tokens.Motion.carry)) { tour.held = 1 }
                Feedback.shared.play(.selection)
                try? await Task.sleep(for: .seconds(Self.springSettle(Tokens.Motion.carry)))
            }
        }
        // D59 #21 (lead's rulings): the home and the bot move together, never in turns (the prototype's overlap: the
        // stack opens and the home scrolls during the flight, which re-aims as the thing's place moves); at a closed
        // stack the bot first stops at its title and opens it itself; seeded variation (bow size, beside point, dwell,
        // a glance at the next target), so the tour is not the same route every time but a replay is.
        let T = NativeChoices.Tour.self
        var rng = SeededRandom(ids.joined(separator: ","))
        var lastJitter: CGFloat?
        let data = HomeData(model.session.state, now: model.now, relations: model.relationsOn)
        let stacks = data.groups + (data.waiting.map { [$0] } ?? []) + data.ahead
        let s = Self.tourScale, z = d * s
        // §94.3: the bot never covers what it places: beside the thing on its trailing side, or above its trailing
        // end when there is no room on the side (a row the width of the home). `side(r)` says which.
        // A waiting thing is drawn at 0.35 about its centre (Landing), and its source is measured inside that shrink:
        // undo it, so the bot stands beside the whole plate it is about to place.
        func plate(_ r: CGRect, _ id: String?) -> CGRect {
            guard let id, tour.pending.contains(id), tour.growFrom[id] == nil, tour.from[id] == nil, r.width > 0, r.height > 0 else { return r }
            let k = 1 / Landing.waitingScale
            return CGRect(x: r.midX - r.width * k / 2, y: r.midY - r.height * k / 2, width: r.width * k, height: r.height * k)
        }
        func trailing(_ m: CGRect, _ id: String? = nil) -> Bool { let r = plate(m, id); return r.maxX + Self.besideGap + z <= homeSize.width - 4 }
        func beside(_ m: CGRect, _ dy: CGFloat, _ id: String? = nil) -> CGPoint {
            let r = plate(m, id)
            return trailing(r) ? CGPoint(x: r.maxX + Self.besideGap + z / 2, y: r.midY + dy)
                        : CGPoint(x: min(homeSize.width - z / 2 - 4, r.maxX - z / 2), y: r.minY - Self.besideGap - z / 2 - abs(dy))
        }
        for (i, id) in ids.enumerated() where alive {
            if i == Self.visits { break }
            let last = i == ids.count - 1 || i == Self.visits - 1
            let late = ids.count > T.lateAfter && i >= T.lateAfter
            let vary = !reduceMotion
            var jitter: CGFloat = 0
            if vary {
                let options = T.besideJitter.filter { $0 != lastJitter }
                jitter = options[min(options.count - 1, Int(rng.next() * Double(options.count)))]
                lastJitter = jitter
            }
            let bowK = vary ? rng.in(T.bowFactor) : 1
            // (b) A closed stack: to its title first, the bot opens it, one beat (not under Reduce Motion, not late).
            if let g = stacks.first(where: { $0.items.contains { HomeScreen.thingID($0.id) == id } }),
               !tour.openStacks.contains(g.id), !late, vary, let title = pop.sources["stack:" + g.id] {
                await flight(to: { self.pop.sources["stack:" + g.id].map { beside($0, 0) } ?? beside(title, 0) }, scale: s, bowK: bowK,
                             alive: { alive })
                guard alive else { break }
                tour.focus = id   // the bot opens it (HomeScreen opens the thing's stack on focus)
                BotCue.play(.nod)
                try? await Task.sleep(for: .seconds(T.titleBeat))
            } else {
                tour.focus = id   // opens its stack if closed (Reduce Motion, late stops), during the flight
            }
            #if DEBUG
            DevLog.shared.event("tour-visit-" + Self.fileSafe(id), ["frame": frame(of: id) != nil ? 1 : 0, "alive": alive ? 1 : 0,
                                                                     "pending": tour.pending.contains(id) ? 1 : 0, "i": Double(i)])
            #endif
            // T97 #2: a thing the home has just taken (frozen = nil above, or its stack opening on `focus`) is not laid
            // out yet: wait for its frame, a frame at a time, instead of skipping the visit (it then arrived in the
            // sweep with no bot: a new thing for today never had a visit).
            guard alive, await awaitFrame(of: id, alive: { alive }) != nil else { continue }
            #if DEBUG
            tourProbe += "visit:" + id + " "
            #endif
            // (a) Scroll during the flight when the thing is outside the comfortable band.
            if alive, let r = frame(of: id), r.minY < 0.2 * homeSize.height || r.maxY > homeSize.height - 170 {
                tour.scroll = pop.sources.contains { HomeScreen.thingID($0.key) == id && !$0.key.hasPrefix("dl:") } ? id : "dl:" + id
                tour.scrollTick += 1
            }
            let target = await flight(to: { self.frame(of: id).map { beside($0, jitter, id) } }, scale: s, bowK: bowK, alive: { alive })
            guard alive, let target, let r = frame(of: id) else { break }
            #if DEBUG
            DevLog.shared.event("tour-place-" + Self.fileSafe(id), ["rx": r.minX, "ry": r.minY, "rw": r.width, "rh": r.height,
                                                                    "tx": target.x, "ty": target.y, "w": homeSize.width,
                                                                    "z": z, "trailing": trailing(r) ? 1 : 0, "bx": tour.bot?.x ?? -1, "by": tour.bot?.y ?? -1])
            #endif
            if tour.pending.contains(id), tour.carried?.id == id {
                // Jump (unanimated) to the bot, then land from there on its own transaction.
                tour.from[id] = CGSize(width: target.x - r.midX, height: target.y - r.midY)
                try? await Task.sleep(for: .seconds(1.0 / 60))
                // The carried copy leaves the bot as the thing itself lands (one thing, handed over on `land`).
                withAnimation(Anim.spring(Tokens.Motion.land)) { _ = tour.pending.remove(id); tour.carried = nil }
            } else if tour.pending.contains(id) {
                // §94.3: the thing grows out of the bot's side (0.6 → 1 with a fade) while the bot looks at it.
                tour.growFrom[id] = trailing(r, id) ? .leading : .topTrailing
                try? await Task.sleep(for: .seconds(1.0 / 60))
                let dx = r.midX - target.x, dy = r.midY - target.y, m = max(1, hypot(dx, dy))
                tour.gaze = CGPoint(x: dx / m, y: dy / m)
                withAnimation(.easeOut(duration: Landing.growSeconds)) { _ = tour.pending.remove(id) }
            }
            // The newest mark stands out: the earlier ones of this tour dim to half (the second reader's (d)).
            withAnimation(.easeOut(duration: Landing.growSeconds)) { tour.dimmed.formUnion(tour.glowAt.keys) }
            tour.glowAt[id] = Date()
            Feedback.shared.play(.land)
            BotCue.play(.nod)
            // Rule 2: the dwell, seeded per thing (shorter late in a long tour); a glance toward the next target first.
            let dwell = late ? T.dwellLate : vary ? rng.in(T.dwell) + (last ? T.dwellLastExtra : 0) : T.dwell.lowerBound
            if vary, !last, i + 1 < ids.count, let n = frame(of: ids[i + 1]) {
                let dx = n.midX - target.x, dy = n.midY - target.y, m = max(1, hypot(dx, dy))
                tour.gaze = CGPoint(x: dx / m, y: dy / m)
                try? await Task.sleep(for: .seconds(T.glance))
                tour.gaze = nil
                try? await Task.sleep(for: .seconds(max(0, dwell - T.glance)))
            } else {
                try? await Task.sleep(for: .seconds(dwell))
            }
        }
        tour.gaze = nil
        // T80 #1 (b) with §94: the first scroll now starts as the stage closes, so a touch can cut the tour while the
        // page is still travelling; it lands at once, and nothing moves after the cut.
        if !alive, tour.scroll != nil {
            tour.scrollInstant = true; tour.scrollTick += 1
            try? await Task.sleep(for: .seconds(2.0 / 60)); tour.scrollInstant = false
        }
        // The rest (and everything left on a touch) arrive together.
        #if DEBUG
        if !alive { DevLog.shared.event("tour-cut", ["swept": Double(tour.pending.count)]) }
        DevLog.shared.event("tour-end", ["swept": Double(tour.pending.count), "ids": Double(ids.count)])
        tourProbe += "swept:\(tour.pending.count)"
        #endif
        withAnimation(Anim.spring(Tokens.Motion.land)) {
            for id in tour.pending { tour.glowAt[id] = Date() }
            tour.pending = []
            tour.carried = nil
        }
        tour.focus = nil
        // Home: the bot travels back to its rest, then the resting bot takes over.
        let home = rest
        fly(to: nil, scale: 1, from: tour.bot ?? home, toPoint: home)
        withAnimation(Anim.spring(Tokens.Motion.travel), completionCriteria: .logicallyComplete) {
            tour.bot = home; tour.botScale = 1
        } completion: {
            tour.bot = nil; tour.active = false
        }
    }

    /// A thing's frame as soon as the home reports it (bounded by NativeChoices.Tour.frameWait), nil if it never comes.
    /// §94.2: the thing's frame once it has held still for a few frames (its stack opened, the home's reflow done).
    private func settledFrame(of id: String, alive: () -> Bool) async -> CGRect? {
        guard var last = await awaitFrame(of: id, alive: alive) else { return nil }
        var still = 0
        let end = Date().addingTimeInterval(NativeChoices.Tour.frameWait)
        while alive(), still < 4, Date() < end {
            try? await Task.sleep(for: .seconds(1.0 / 60))
            guard let r = frame(of: id) else { continue }
            still = abs(r.minY - last.minY) < 0.5 && abs(r.height - last.height) < 0.5 ? still + 1 : 0
            last = r
        }
        return last
    }

    private func awaitFrame(of id: String, alive: () -> Bool) async -> CGRect? {
        let end = Date().addingTimeInterval(NativeChoices.Tour.frameWait)
        while alive(), Date() < end {
            if let r = frame(of: id) { return r }
            try? await Task.sleep(for: .seconds(1.0 / 60))
        }
        return frame(of: id)
    }

    /// One bot flight (prototype botTo → motion.travel): the crouch as it pushes off, the move on `travel`, the path
    /// bowed out on `land` and straightened on `travel` from about 40 % of the way. With `to` nil only the bow and the
    /// crouch are started (the caller moves the bot).
    private func fly(to target: CGPoint?, scale: CGFloat, from: CGPoint? = nil, toPoint: CGPoint? = nil, bowK: Double = 1) {
        guard !reduceMotion else { if let target { tour.bot = target; tour.botScale = scale }; return }
        let a = from ?? tour.bot ?? rest, b = target ?? toPoint ?? rest
        BotCue.play(.antic)
        let raw = botBow(from: a, to: b), bow = CGSize(width: raw.width * bowK, height: raw.height * bowK)
        if bow != .zero {
            withAnimation(Anim.spring(Tokens.Motion.land)) { tour.bow = bow }
            Task { try? await Task.sleep(for: .seconds(Self.springSettle(Tokens.Motion.travel) / 1.4 * 0.3))
                withAnimation(Anim.spring(Tokens.Motion.travel)) { tour.bow = .zero } }
        }
        if let target { withAnimation(Anim.spring(Tokens.Motion.travel)) { tour.bot = target; tour.botScale = scale } }
    }

    /// One tour flight that keeps aiming at a place that may still be moving (a stack opening, the home scrolling):
    /// it starts at once, re-aims every `reaim` s while the place moves (the spring keeps its velocity), and is done
    /// when the travel time has passed and the place has stopped. Returns where it ended.
    @discardableResult
    private func flight(to place: @escaping () -> CGPoint?, scale: CGFloat, bowK: Double, alive: () -> Bool) async -> CGPoint? {
        guard var aim = place() else { return nil }
        fly(to: aim, scale: scale, bowK: bowK)
        let t0 = Date(), travel = Self.springSettle(Tokens.Motion.travel) * 0.8
        while alive() {
            try? await Task.sleep(for: .seconds(NativeChoices.Tour.reaim))
            let now = place() ?? aim, moved = hypot(now.x - aim.x, now.y - aim.y) > 1.5
            if moved { aim = now; if reduceMotion { tour.bot = aim } else { withAnimation(Anim.spring(Tokens.Motion.travel)) { tour.bot = aim } } }
            let t = Date().timeIntervalSince(t0)
            if (t >= travel && !moved) || t > 3 * travel { break }
        }
        return aim
    }

    /// Outcomes that send a thing elsewhere: the bot takes it there.
    static func moves(_ a: Action) -> Bool {
        switch a { case .move, .notToday, .edit: return true; default: return false }
    }

    /// Visits before the sweep (prototype visitN).
    static let visits = 5
    /// §94: the tour bot's scale (no smaller than about 60 % of its rest size), its gap to the thing it stands beside,
    /// the settle under the blur before it lifts, and the Reduce Motion pace (the tour's 1.1 s per row). Local until
    /// the lead moves them into the tokens.
    static let tourScale: CGFloat = 0.66
    static let besideGap: CGFloat = 6
    static let underBlurSettle: Double = 0.35
    static let reducedPace: Double = 1.1

    /// §94.2: the home set at once so the thing sits in the comfortable band (its stack opened first, on `focus`).
    private func instantScroll(to id: String) {
        tour.scroll = pop.sources.contains { HomeScreen.thingID($0.key) == id && !$0.key.hasPrefix("dl:") } ? id : "dl:" + id
        tour.scrollInstant = true
        tour.scrollTick += 1
        Task { @MainActor in try? await Task.sleep(for: .seconds(2.0 / 60)); tour.scrollInstant = false }
    }
    /// About when a spring has come to rest (its response × 1.4).
    static func springSettle(_ s: Spring) -> Double { 2 * .pi / sqrt(s.stiffness) * 1.4 }

    /// Thing ids in the order the home draws them (prototype place → walk).
    private func homeOrder() -> [String] {
        let data = HomeData(model.session.state, now: model.now, relations: model.relationsOn)
        return (data.today.map(\.id) + data.groups.flatMap { $0.items.map(\.id) } + data.picks.map(\.id)
                + (data.waiting?.items.map(\.id) ?? []) + data.ahead.flatMap { $0.items.map(\.id) }).map(HomeScreen.thingID)
    }

    /// A thing's frame in home coordinates, from the pop's source frames (rows and pieces report theirs).
    /// A thing with no row or piece (a deadline in the strip) is found by its strip card.
    private func frame(of id: String) -> CGRect? {
        pop.sources.first { HomeScreen.thingID($0.key) == id && !$0.key.hasPrefix("dl:") }?.value
            ?? pop.sources["dl:" + id]
    }

    private var restPoint: CGPoint { rest }
    private var stagePoint: CGPoint {
        stageBot.map { CGPoint(x: $0.x - homeOrigin.x, y: $0.y - homeOrigin.y) }
            ?? CGPoint(x: Tokens.Space.gutter + BotView.diameter * StageLayout.botScale / 2, y: homeSize.height * StageLayout.lyricTop + StageLayout.lineMid)
    }

    private var rest: CGPoint {
        BotView.rest(in: homeSize)
    }

    /// The pop's progress below which its plate reads as landed (the carried copy takes its place).
    static let landedAt = 0.02

    /// Waits a display frame at a time until `done` holds (at most 3 s).
    /// One tour at a time (batch 3.4): a new tour cuts the running one and waits for its fly-home to end, so the
    /// first's completion never clears the second's bot mid-flight.
    private func waitForTourSlot() async {
        guard tour.active else { return }
        tour.cut += 1
        await Self.until { !tour.active }
    }

    static func until(_ done: @MainActor () -> Bool) async {
        for _ in 0..<180 where !done() { try? await Task.sleep(for: .seconds(1.0 / 60)) }
    }

    /// TEMP: the carried thing's size in the bot's hold: the prototype's landing start, `land` from scale .35 (core.js:762).
    static let heldScale: CGFloat = 0.35

    /// The carried thing: at its old place at full size (held 0), under the bot at `heldScale` (held 1). Held, it
    /// rides with the bot on the bot's own spring. Native choice: the prototype's `carry` is a follower spring
    /// (SYSTEMS.md: .20 s, targeting the bot); here the rise into the hold is on `carry` and the ride is rigid.
    private func carried(_ c: Carried, bot p: CGPoint) -> some View {
        // In scroll-content coordinates: where it was set down moves with the home's scroll (the clamp of a column
        // coming down, a tour scroll) until it rises into the hold.
        let h = tour.held, z = BotView.diameter * tour.botScale, r = c.rect(at: pop.scroll)
        // Held, it stays whole on the screen (the stage's bot stands at the left edge: carry one lifts it there).
        let half = r.width * Self.heldScale / 2 + 4
        let hold = CGPoint(x: min(max(p.x + tour.bow.width, half), max(half, homeSize.width - half)),
                           y: p.y + tour.bow.height + z / 2 + r.height * Self.heldScale / 2)
        let at = CGPoint(x: r.midX + (hold.x - r.midX) * h, y: r.midY + (hold.y - r.midY) * h)
        let _ = MotionProbe.shared.log(".o-carried", CGRect(x: at.x - r.width / 2, y: at.y - r.height / 2, width: r.width, height: r.height), opacity: 1)
        return RowView(row: c.row)
            .frame(width: r.width, height: r.height)
            .scaleEffect(1 + (Self.heldScale - 1) * h)
            .position(at)
            .allowsHitTesting(false)
            .transition(.opacity)
    }

    /// Debug `-stillLight`: the light holds still (UI tests that sample pixels).
    static let stillLight: Bool = {
        #if DEBUG
        return ProcessInfo.processInfo.arguments.contains("-stillLight")
        #else
        return false
        #endif
    }()

    /// 0 at rest, 1 listening (not typing), 2 thinking.
    private var lightPhase: Int {
        switch model.session.phase {
        case .listening: return model.typing ? 0 : 1
        case .thinking: return 2
        default: return 0
        }
    }

    /// The window's size in points (the light spans the whole screen).
    static var screenSize: CGSize {
        UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.flatMap(\.windows).first { $0.isKeyWindow }?.bounds.size ?? .zero
    }

    /// §97: at rest on the home: no turn, stage, tour, flight, pop, picker, settings or first run, the app in front.
    private var idleReady: Bool {
        guard case .idle = model.session.phase else { return false }
        return !stageOpen && !travelling && tour.bot == nil && !tour.active && !pop.isOpen && !model.picking && !showSettings
            && model.firstRun == .done && scenePhase == .active
    }

    private var isPlacing: Bool { if case .placing = model.session.phase { return true } else { return false } }

    /// The bot in flight: from its rest (HomeScreen's place) to the stage's bot (StageLook reports it) and back.
    @ViewBuilder private func travellingBot(_ geo: GeometryProxy) -> some View {
        Color.clear
            .onAppear { homeSize = geo.size; homeOrigin = geo.frame(in: .global).origin }
            .onChange(of: geo.size) { homeSize = geo.size; homeOrigin = geo.frame(in: .global).origin }
        // Under the bot: the carried thing, from the moment its pop has closed into its old place.
        if let c = tour.carried { carried(c, bot: tour.bot ?? rest) }
        if let p = tour.bot {
            BotView(mood: tour.mood ?? tour.gaze.map { BotMood(gx: $0.x, gy: $0.y, drift: 0) } ?? .idle)
                .modifier(LiveWorld())   // the bot's colours follow the picker's finger with the light (T91 #4)
                .scaleEffect(tour.botScale).position(p).offset(tour.bow).allowsHitTesting(false)
        } else if travelling {
            let d = BotView.diameter, rest = BotView.rest(in: geo.size)
            let g = geo.frame(in: .global)
            let stage = stageBot.map { CGPoint(x: $0.x - g.minX, y: $0.y - g.minY) }
                ?? CGPoint(x: Tokens.Space.gutter + d * StageLayout.botScale / 2, y: geo.size.height * StageLayout.lyricTop + StageLayout.lineMid)
            BotView()
                .scaleEffect(atStage ? StageLayout.botScale : 1)
                .position(atStage ? stage : rest)
                .offset(stageBow)
                .allowsHitTesting(false)
        }
    }
}

/// The bot's one line in its bubble (Surfaces.botSay), with "Geri al" while the last placing can be undone.
/// T76 #4 (Eren): it opens sideways out of the resting bot toward the left, in the bot's band at the bottom; "Geri al"
/// sits at its far end (the left); a long line wraps to two lines, upward; it leaves by drawing back into the bot. It
/// comes with each new line and leaves on the next touch or scroll of the home (after `hushAfter`), when a pop or the
/// stage opens (the prototype's floatSay / hushFloat).
struct BotLineView: View {
    @Environment(\.world) private var world
    @Environment(AppModel.self) private var model
    @State private var undoGone = false
    var on = true
    /// A finger came down on the line (true) or left it (false).
    var onHold: (Bool) -> Void = { _ in }

    var body: some View {
        if let text = model.botLineOverride?.text ?? model.session.line.map(Words.bot), on, model.session.askNotice == nil {   // §91: the ask's line stands alone
            let override = model.botLineOverride != nil
            let s = Tokens.Surfaces.botSay
            HStack(alignment: .lastTextBaseline, spacing: s.padding[1]) {
                if model.session.canUndo && !model.session.canUndoAsk && !undoGone && !override {   // §91: the ask's undo sits on its own line
                    Text(String(localized: "bot.undo"))
                        .modifier(TextRoleModifier(role: Tokens.Text.sayFloat))
                        .foregroundStyle(world.palette.accent.color)
                        .fixedSize()
                        .contentShape(Rectangle())
                        .pressTap { withAnimation(Anim.spring(Tokens.Motion.settle)) { model.send(.undo) } }   // the common press (4.1)
                        .accessibilityIdentifier("bot.undo")
                }
                Text(text)
                    .modifier(TextRoleModifier(role: Tokens.Text.sayFloat))
                    .foregroundStyle(world.resolve(s.text!, area: world.palette.fg).color)
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(EdgeInsets(top: s.padding[0], leading: s.padding[3], bottom: s.padding[2], trailing: s.padding[1]))
            .simultaneousGesture(DragGesture(minimumDistance: 0).onChanged { _ in onHold(true) }.onEnded { _ in onHold(false) })
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier("bot.line")   // UI tests: the bot's line on the home
            #if DEBUG
            // Developer "bu yanlıştı" (POOL): a long press on the bot's line flags the last turn in the developer log;
            // the bot nods and the phone gives a warning tap. Debug builds only; nothing in the app changes.
            .onLongPressGesture(minimumDuration: Self.markHold) {
                if DevLog.shared.markLastWrong() != nil { Feedback.shared.play(.selection); BotCue.play(.nod) }
            }
            #endif
            // The plate itself comes with the transition: at rest its identity, FromBot(p: 1), draws it.
            .transition(.modifier(active: FromBot(p: 0), identity: FromBot(p: 1)))
            // "Geri al" leaves when its window ends (Session.undoExpiresAt), not only at the next event.
            .task(id: model.session.undoExpiresAt) {
                undoGone = false
                guard let until = model.session.undoExpiresAt else { return }
                let wait = until.timeIntervalSince(model.date)
                if wait > 0 { try? await Task.sleep(for: .seconds(wait)) }
                if !Task.isCancelled { withAnimation(Anim.spring(Tokens.Motion.settle)) { undoGone = true } }
            }
        }
    }

    static let lineToBot = NativeChoices.lineToBot
    static let lineLife = NativeChoices.lineLife
    /// Two lines of sayFloat in the bubble: the line's bottom sits this far under the bot's top, so its second line
    /// reaches the bot's top and no higher (the band the end room keeps clear of the last row).
    static var twoLines: CGFloat {
        let s = Tokens.Surfaces.botSay, r = Tokens.Text.sayFloat
        return 2 * (r.lineHeight ?? r.size) + s.padding[0] + s.padding[2]
    }
    /// Prototype pointerdown rule: a touch hushes the line once it has shown this long (s).
    static let hushAfter: Double = 0.4
    /// Debug: how long the line is held to flag the last turn as wrong.
    static let markHold: Double = 0.6
}

/// The line drawn out of the bot: its plate (Surfaces.botSay) widens from its right end (the bot's side) to the left
/// with `p`, never narrower than it is tall (a round end travels, no straight cut), and the words show only inside
/// it; it fades in over the first half. Reversed, the plate draws back into the bot. At p = 1 it is the plain plate.
struct FromBot: ViewModifier {
    let p: CGFloat
    func body(content: Content) -> some View {
        let s = Tokens.Surfaces.botSay, shape = (s.corners ?? .square).shape
        content
            .mask(alignment: .trailing) {
                GeometryReader { g in
                    shape.frame(width: Self.width(g.size, p), height: g.size.height).frame(maxWidth: .infinity, alignment: .trailing)
                }
            }
            .background(alignment: .trailing) {
                GeometryReader { g in
                    Plate(surface: s).frame(width: Self.width(g.size, p), height: g.size.height).frame(maxWidth: .infinity, alignment: .trailing)
                }
            }
            .opacity(Double(min(1, p * 2)))
    }
    static func width(_ size: CGSize, _ p: CGFloat) -> CGFloat { max(min(size.height, size.width), size.width * p) }
}


/// The home under HomeView, rebuilt only when its key changes: HomeView's body runs on every phase and travel step,
/// and each run handed the home new closures, so SwiftUI rebuilt and laid out both its copies. The closures read live
/// state through references (model, pop, tour), so skipping them while the key holds changes nothing they do.
struct StableHome<Content: View>: View, Equatable {
    let key: [AnyHashable]
    var pastHidden = false
    @ViewBuilder let content: () -> Content
    nonisolated static func == (a: Self, b: Self) -> Bool { a.key == b.key }
    var body: some View { content().environment(\.pastLineHidden, pastHidden) }
}

#if DEBUG
/// T80 #1 (Debug): for 40 s after a turn, every source whose frame moves, as devlog `move-<key>` events (a row
/// sliding under a finger after an add).
private struct T80Probe: View {
    let pop: PopController
    let utterance: String?
    @State private var turnAt = Date.distantPast
    var body: some View {
        Color.clear
            .onChange(of: utterance) { turnAt = Date(); logged = 0 }
            .onChange(of: pop.sources) { old, new in log(old, new) }
    }

    @State private var lastScroll: CGFloat = 0
    /// Move events since the last turn: the tour after a turn moved rows hundreds of times and the ring (300 files)
    /// lost every turn bundle, so T101 had nothing to read. The first `maxPerTurn` are enough to see a slide.
    @State private var logged = 0
    private static let maxPerTurn = 20
    private func log(_ old: [String: CGRect], _ new: [String: CGRect]) {
        let since = Date().timeIntervalSince(turnAt)
        // A scroll moves every source alike: not a row sliding, and it flooded the log (300 files in a second).
        defer { lastScroll = pop.scroll }
        guard since < 40, abs(pop.scroll - lastScroll) < 0.5 else { return }
        for (k, b) in new where logged < Self.maxPerTurn {
            guard let a = old[k], abs(a.minY - b.minY) > 1 || abs(a.height - b.height) > 1 else { continue }
            logged += 1
            let v: [String: Double] = ["y0": a.minY, "y1": b.minY, "h0": a.height, "h1": b.height, "scroll": pop.scroll, "since": since]
            DevLog.shared.event("move-" + HomeView.fileSafe(k), v)
        }
    }
}
#endif

/// The home's light, reading the world live from the model (the views may hold a still world while the picker's
/// gesture runs, §66): only this view updates per step.
private struct LiveLight: View {
    let still: Bool
    @Environment(AppModel.self) private var model
    var body: some View {
        LightView(still: still, quality: QualityGovernor.shared.level)
            .environment(\.world, model.world)
            .environment(\.worldFade, model.fade)
    }
}

/// The live world (the model's, not the views' held one while the picker's gesture runs): for the few small things
/// that must follow the finger on every step (the bot).
struct LiveWorld: ViewModifier {
    @Environment(AppModel.self) private var model
    func body(content: Content) -> some View { content.environment(\.world, model.world) }
}

/// The first run's layers over the home (docs/handoff/first_run_native.md): the void for steps 1 to 4, the veil for
/// step 6 (what is under them is out of VoiceOver's reach), and step 5's picker. A modifier of its own: it reads only
/// the run's step, so the home's own state does not pass through it.
private struct FirstRunLayer: ViewModifier {
    let model: AppModel
    let picker: WorldPickerState
    let openPicker: () -> Void
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        // Hidden only while covered: an `.accessibilityHidden(false)` here un-hid the blurred copies of the home
        // below it, and the UI tests' first match became a copy that takes no tap.
        // No branch on the step here: an `if` around `content` gave the whole home a new identity at every step change,
        // and for the step's ~0.9 s transition two homes lived at once; the world step's picker opened into both and
        // lost its bar with the old one (the picker-open fault, 2026-12-10). The covering layers are modal instead, so
        // VoiceOver and the UI tests read only them while they cover the home.
        content
            .overlay {
                switch model.firstRun {
                case .intro, .name: FirstRunVoid().accessibilityAddTraits(.isModal).transition(.opacity)
                case .voice: FirstRunVoice().accessibilityAddTraits(.isModal).transition(.opacity)
                default: EmptyView()
                }
            }
            .animation(reduceMotion ? .easeInOut(duration: Tokens.Motion.reducedMotionFade) : Anim.spring(Tokens.Motion.scene), value: model.firstRun)
            .task(id: model.firstRun) {
                // Step 5: as the void leaves, the home lays out; the picker opens ("Tamam" only after one swipe, not
                // under VoiceOver), and opens again if anything closed it before "Tamam" moved the run on.
                guard model.firstRun == .world else { return }
                while true {   // for as long as the step lasts: it must always have a way forward
                    try? await Task.sleep(for: .seconds(0.5))
                    guard model.firstRun == .world, !Task.isCancelled else { return }
                    // The guard (lead 2026-12-10): picking but no bar after a second is a dead end (no Tamam); close it
                    // quietly (the step stays) and open it again on this loop.
                    if model.picking, !picker.barShown, Date().timeIntervalSince(picker.openedAt) > 1 {
                        DevLog.shared.event("picker-reopen", [:])
                        #if DEBUG
                        picker.dropBarOnce = false
                        #endif
                        model.picking = false
                        continue
                    }
                    if !model.picking {
                        picker.requiresSwipeBeforeConfirm = !UIAccessibility.isVoiceOverRunning && WorldID.allCases.count > 1
                        openPicker()
                    }
                }
            }
            #if DEBUG
            .overlay(alignment: .topTrailing) {   // the first run's step, for the UI tests
                Color.clear.frame(width: 1, height: 1)
                    .accessibilityElement().accessibilityIdentifier("firstRun.probe").accessibilityValue(model.firstRun.rawValue)
                Color.clear.frame(width: 1, height: 1)   // the picker-open diagnosis: is it picking, and is the bar there
                    .accessibilityElement().accessibilityIdentifier("debug.picking")
                    .accessibilityValue(Text(verbatim: "\(model.picking ? 1 : 0)"))
            }
            #endif
    }
}
