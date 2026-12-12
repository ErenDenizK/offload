import AVFoundation
import Foundation
import Observation
import UIKit
import UserNotifications
import OffloadCore
import OffloadKit

/// Which engine fills the stage.
enum EngineChoice: String, CaseIterable, Identifiable {
    case appleSpeech
    case appleDictation
    case typed
    var id: String { rawValue }
}

/// The one object the views read. It feeds events to the pure `Session` and runs the effects it
/// returns: speech, the Claude call, saving, timers. All decisions live in OffloadKit.
@MainActor @Observable
final class AppModel {
    private(set) var session: Session { didSet { applyRemindersFlag() } }   // a new session keeps the reminders prompt
    /// A problem starting speech; the stage offers typing instead.
    private(set) var speechProblem: SpeechFailure?
    private(set) var keyCheck: KeyCheck?
    private(set) var isChecking = false
    private(set) var hasKey: Bool
    /// True while the stage takes typed words.
    private(set) var typing = false
    /// Batch 3.2: a call, Siri or an alarm cut in while the voice listened; the words wait in the field, unsent.
    private(set) var interrupted = false
    #if DEBUG
    /// W3: the name of the file an unreadable snapshot was kept aside as (the UI test reads it).
    var debugKeptAside = ""
    /// Batch 4.6: the last placing's contact (the UI test reads it).
    var lastContact = ""
    /// Batch 3.3: how many times the app was told it appeared (the UI test of the day change reads it).
    private(set) var appearedCount = 0
    /// §91 tests: how many ask answers changed his things (a second delivery must not).
    var askSavedCount = 0
    #endif
    /// The stage's wait phase (prototype core.js `waiting()`, prototype_v13.html:3449; NEXT.md D70 #3): nothing was said
    /// for `waitAfter` after the mic opened, so the mic is off, the stage stays with the talk so far and the bot last;
    /// the mic listens again, the keyboard types, the bot closes. The Session stays in listening with no words.
    private(set) var waiting = false
    /// Prototype listen(): stTimer(waiting, 2000).
    static let waitAfter: Double = 2.0
    /// The listen sound's length (Tokens.Sound.voices["listen"]): the microphone opens after it.
    static let listenLeadTime: Double = Tokens.Sound.voices["listen"]?.length ?? 0.26
    private var listenLead: Task<Void, Never>?
    private var waitTask: Task<Void, Never>?
    /// True while the on-device Turkish model downloads.
    private(set) var speechDownloading = false

    var engine: EngineChoice {
        didSet { UserDefaults.standard.set(engine.rawValue, forKey: Self.engineKey) }
    }

    /// The current world: which one and how full (docs/handoff/WORLDS.md §4.1). Kept next to the engine choice.
    /// Stone at 0 (today's app) until the slider and the picker exist (§5 steps 2 and 5).
    var worldID: WorldID = .stone {
        didSet {
            if !Self.worldFromArgs { UserDefaults.standard.set(worldID.rawValue, forKey: Self.worldKey) }
            if oldValue != worldID, !adopting { changeWorld(from: fade.map { World.mix($0.from, $0.to, $0.t) } ?? Tones.world(oldValue, fullness: fullness)) }
        }
    }
    var fullness: Double = 0 {
        didSet { if !Self.worldFromArgs { UserDefaults.standard.set(fullness, forKey: Self.fullnessKey) } }
    }
    /// Every colour and light value the views read, through the environment (`\.world`).
    var world: World { fade.map { World.mix($0.from, $0.to, $0.t) } ?? Tones.world(worldID, fullness: fullness) }
    /// A change of world in progress (Worlds step 5): the colours mix, the light cross-fades two pictures.
    private(set) var fade: WorldFade?
    private var fadeTask: Task<Void, Never>?
    /// The sketch's change of world: one critically damped spring of stiffness 90 (WORLDS.md §4.5), interruptible:
    /// a new world mid-way starts from what is on screen.
    static let worldSpring = 90.0
    /// Debug: a world given at launch (-world, -worldFullness, -worldFlip) is never stored, so a check run cannot
    /// leave the simulator in another world for the next one.
    static let worldFromArgs: Bool = {
        #if DEBUG
        let a = ProcessInfo.processInfo.arguments
        return a.contains("-world") || a.contains("-worldFullness") || a.contains("-worldFlip")
        #else
        return false
        #endif
    }()

    /// The world picker is open (§65): the home itself is the editor (a sideways swipe changes the world).
    var picking = false
    /// Bumped whenever the whole data set is replaced (a sample loaded or removed, everything erased): the home is
    /// rebuilt from scratch then (T91 #1: it kept showing the old things until the app was relaunched).
    private(set) var dataGeneration = 0

    /// Where the first run is (docs/handoff/first_run_native.md §4); `done` on a phone that ran the app before.
    private(set) var firstRun: FirstRunStep = .done
    static let firstRunKey = "firstRun.step"
    /// A line by the resting bot that is not the Session's: step 7's question (sticky: no line clock) or "Sonra"'s
    /// promise (once, on the normal clock). A new turn's line replaces it.
    var botLineOverride: (text: String, sticky: Bool)?

    func advanceFirstRun(to step: FirstRunStep) {
        guard firstRun != step else { return }
        #if DEBUG
        DevLog.shared.event("first-run-step", ["to": Double(FirstRunStep.allCases.firstIndex(of: step) ?? -1)])
        #endif
        firstRun = step
        UserDefaults.standard.set(step.rawValue, forKey: Self.firstRunKey)
        switch step {
        case .firstThing: botLineOverride = (String(localized: "firstRun.first.ask"), true)
        case .done, .key: if botLineOverride?.sticky == true { botLineOverride = nil }
        default: break
        }
    }

    /// The stored step, or (absent, once) `done` when this phone has his file already and `intro` when not.
    private static func loadFirstRun(hasFile: Bool) -> FirstRunStep {
        #if DEBUG
        if let i = ProcessInfo.processInfo.arguments.firstIndex(of: "-firstRun"), i + 1 < ProcessInfo.processInfo.arguments.count,
           let s = FirstRunStep(rawValue: ProcessInfo.processInfo.arguments[i + 1]) {
            UserDefaults.standard.set(s.rawValue, forKey: firstRunKey)
            return s
        }
        if Gallery.requested != nil { return .done }
        #endif
        if let s = UserDefaults.standard.string(forKey: firstRunKey).flatMap(FirstRunStep.init(rawValue:)) { return s }
        let s: FirstRunStep = hasFile ? .done : .intro
        UserDefaults.standard.set(s.rawValue, forKey: firstRunKey)
        return s
    }

    /// §7.10: a new install speaks the phone's display language (English display: en-US, anything else Turkish).
    private static func defaultSpeechLanguage() {
        guard UserDefaults.standard.string(forKey: SettingsKey.speechLanguage) == nil else { return }
        let english = Bundle.main.preferredLocalizations.first?.hasPrefix("en") == true
        UserDefaults.standard.set(english ? SettingsKey.english : SettingsKey.turkish, forKey: SettingsKey.speechLanguage)
    }

    // Reminders (AppModel+Reminders.swift).
    var reminderSettings = AppModel.loadReminderSettings() { didSet { applyRemindersFlag() } }
    /// iOS's answer, read on every open (the Bildirimler page shows the way to the phone's settings when it is no).
    var notifyStatus: UNAuthorizationStatus = .notDetermined { didSet { applyRemindersFlag() } }

    /// Reminders can really arrive: his switch is on and iOS allows it. Only then does the agent hear about reminders
    /// (tools and prompt), so the bot never says the app will tell him when it cannot (lead, 2026-12-10).
    var remindersLive: Bool {
        reminderSettings.enabled && [.authorized, .provisional, .ephemeral].contains(notifyStatus)
    }

    func applyRemindersFlag() {
        let on = remindersLive
        let version = PromptVersions.agent(reminders: on, memory: agent.config.memory, relations: agent.config.relations)
        guard agent.config.reminders != on || session.promptVersion != version else { return }
        agent.config.reminders = on
        session.promptVersion = version
    }

    /// §90: the bot's memory about him (Bildiklerim). The build's flag, not his switch (that is session.knows.on): on by
    /// default in debug builds (lead, 2026-12-10), off with the developer switch (Geliştirici) or `-noMemory`; never on
    /// in a release build until he has used it.
    static let memoryKey = "debug.memory"
    /// How long the stage stays after a turn that kept, corrected or forgot something about him (a capture: 2.6 s).
    static let keptLineSeconds: TimeInterval = 6
    static var memoryFlag: Bool {
        #if DEBUG
        let a = ProcessInfo.processInfo.arguments
        if a.contains("-noMemory") { return false }
        return a.contains("-memory") || (UserDefaults.standard.object(forKey: memoryKey) as? Bool ?? true)
        #else
        false
        #endif
    }
    var memoryOn: Bool { agent.config.memory }
    #if DEBUG
    func setMemoryFlag(_ on: Bool) {
        UserDefaults.standard.set(on, forKey: Self.memoryKey)
        agent.config.memory = on
        session.promptVersion = PromptVersions.agent(reminders: agent.config.reminders, memory: on, relations: agent.config.relations)
    }
    #endif

    /// §93: things said in order ("relations"). The build's flag: off by default in every build, debug included,
    /// until the lead has read screenshots; on with the developer switch (Geliştirici) or `-relations` (UI tests);
    /// always off in release. It governs the bot (prompt section, the `after` field) and the joined rows.
    static let relationsKey = "debug.relations"
    static var relationsFlag: Bool {
        #if DEBUG
        ProcessInfo.processInfo.arguments.contains("-relations") || UserDefaults.standard.bool(forKey: relationsKey)
        #else
        false
        #endif
    }
    var relationsOn: Bool { agent.config.relations }
    #if DEBUG
    func setRelationsFlag(_ on: Bool) {
        UserDefaults.standard.set(on, forKey: Self.relationsKey)
        agent.config.relations = on
        session.promptVersion = PromptVersions.agent(reminders: agent.config.reminders, memory: agent.config.memory, relations: on)
    }
    #endif
    /// The one question waits for the home to settle; then it is on the stage.
    var notifyAskPending = false
    var notifyAsk: NotifyAsk?
    /// A reminder was tapped: the home shows this thing (bumped per tap).
    var openFromReminder: ThingID?
    var openFromReminderTick = 0
    @ObservationIgnored var reminderSync: Task<Void, Never>?
    @ObservationIgnored private var clockObservers: [NSObjectProtocol] = []
    #if DEBUG
    var pendingProbe = ""
    var sampleLoaded: Bool { sample != nil }
    #endif

    /// While the picker shows still copies, the views' world stays this one (the copies' first); only the light
    /// follows `world` live (HomeView's LiveLight). Nil: everything follows `world`.
    var heldWorld: World?
    /// What the views read through the environment.
    var shownWorld: World { heldWorld ?? world }
    var shownFade: WorldFade? { heldWorld == nil ? fade : nil }

    @ObservationIgnored private var adopting = false
    /// The picker's swipe arrived on `id`: it is already shown, so it becomes the world at once (stored, no fade).
    func adoptWorld(_ id: WorldID) {
        fadeTask?.cancel()
        adopting = true; worldID = id; adopting = false
        fade = nil
    }

    /// The picker's finger: the world mixes toward `id` by `t` (0 drops the preview), the light cross-fades with it.
    func previewWorld(_ id: WorldID, t: Double) {
        fadeTask?.cancel()
        fade = t <= 0 ? nil : WorldFade(from: Tones.world(worldID, fullness: fullness), to: Tones.world(id, fullness: fullness), t: min(1, t))
    }

    private func changeWorld(from: World) {
        fadeTask?.cancel()
        fade = WorldFade(from: from, to: Tones.world(worldID, fullness: fullness), t: 0)
        // Reduce Motion: nothing moves in a change of world, but a spring is still a motion curve; the colours and the
        // two lights dissolve on the theme's reduced-motion fade instead (eased, no overshoot either way).
        let reduced = UIAccessibility.isReduceMotionEnabled, start = Date().timeIntervalSinceReferenceDate
        fadeTask = Task { @MainActor [weak self] in
            let k = Self.worldSpring, c = 2 * k.squareRoot()
            var x = 0.0, v = 0.0, last = start
            while !Task.isCancelled {
                try? await Task.sleep(for: .milliseconds(16))
                guard let self, var f = self.fade else { return }
                let now = Date().timeIntervalSinceReferenceDate, dt = min(0.05, now - last); last = now
                if reduced {
                    let q = min(1, (now - start) / Tokens.Motion.reducedMotionFade); x = q * q * (3 - 2 * q)
                    if q >= 1 { self.fade = nil; return }
                } else {
                    v += (-k * (x - 1) - c * v) * dt; x += v * dt
                    if abs(1 - x) < 0.002, abs(v) < 0.02 { self.fade = nil; return }
                }
                f.to = Tones.world(self.worldID, fullness: self.fullness)   // the slider may move meanwhile
                f.t = min(1, max(0, x)); self.fade = f
            }
        }
    }

    private let store: SnapshotStore?
    /// His file exists but could not be read yet (protected data unavailable): no empty session is saved over it.
    @ObservationIgnored private var waitingForData = false
    @ObservationIgnored private var protectedObserver: NSObjectProtocol?
    /// The agent turn in flight and the one automatic retry of held words, cancelled by "Bütün verileri sil".
    @ObservationIgnored private var agentTask: Task<Void, Never>?
    @ObservationIgnored private var retryTask: Task<Void, Never>?
    #if DEBUG
    /// A sample day from design/fixtures, kept in its own file (never mixed with his data) with its own clock.
    private(set) var sample: SampleDay?
    private var sampleStore: SnapshotStore?
    /// Sample clock − real clock while a sample is loaded: the fixture's "now", moving on in real time.
    private var clockOffset: TimeInterval = 0
    #endif
    /// The one agent: every utterance is a Messages API tool loop whose tools act on a working copy of his things.
    private var agent: Agent
    private let keychain = Keychain()
    #if DEBUG
    /// A stand-in key while `-cannedAI` answers (never sent anywhere: the canned transport has no network).
    private var cannedKey: String?
    #endif
    private let typedEngine = TypedEngine()
    private var activeEngine: (any SpeechEngine)?
    private var listenTask: Task<Void, Never>?
    private var watcher: NetworkWatcher?
    private static let engineKey = "speechEngine"
    private static let worldKey = "world"
    private static let fullnessKey = "worldFullness"

    init() {
        let store = try? SnapshotStore.appDefault()
        self.store = store
        // An unreadable file is moved aside by the store (never overwritten); the app starts empty. A file that is
        // there but not readable yet (the phone locked, protected data unavailable, e.g. a prewarmed launch) is not
        // an empty start: nothing is saved until it loads (`reloadIfWaiting`).
        var snapshot = Snapshot()
        #if DEBUG
        // W3: `-corruptSnapshot` writes junk over his snapshot before it is read (the unreadable-file path).
        if ProcessInfo.processInfo.arguments.contains("-corruptSnapshot"), let url = store?.url {
            try? FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
            try? Data("{ not a snapshot".utf8).write(to: url)
        }
        #endif
        let loaded = store?.load()
        #if DEBUG
        if case .unreadable(let keptAt)? = loaded { debugKeptAside = keptAt.lastPathComponent }
        #endif
        switch loaded {
        case .loaded(let s)?: snapshot = s
        case .notYetReadable?: waitingForData = true
        default: break
        }
        // The meter (usage, trace) lives in its own file, not in whichever snapshot is active.
        let meter = Meter.load() ?? {
            var found = [snapshot]
            #if DEBUG
            Self.migrateSampleFile()
            if let d = try? Data(contentsOf: Self.sampleURL), let s = try? Meter.decoder.decode(Snapshot.self, from: d) { found.append(s) }
            #endif
            let m = Meter.migrate(from: found)
            Meter.save(usage: m.usage, trace: m.trace ?? TraceLog())
            return m
        }()
        session = Session(snapshot, usage: meter.usage, trace: meter.trace)
        let hasFile: Bool = { switch loaded { case .loaded?, .notYetReadable?: true; default: false } }()
        var step = Self.loadFirstRun(hasFile: hasFile)
        if step == .key, snapshot.queue.isEmpty {   // 3.8: step 8 only while his words wait; else step 7
            step = .firstThing; UserDefaults.standard.set(step.rawValue, forKey: Self.firstRunKey)
        }
        firstRun = step
        if step == .intro { Self.defaultSpeechLanguage() }
        if step == .firstThing { botLineOverride = (String(localized: "firstRun.first.ask"), true) }
        let launchResult: Double = { switch loaded { case .loaded?: 1; case .empty?: 0; case .unreadable?: 2; case .notYetReadable?: 3; case nil: -1 } }()
        Task { @MainActor in   // after launch, when UIApplication exists: does a locked launch ever happen on his phone
            DevLog.shared.event("launch-load", ["result": launchResult, "protectedData": UIApplication.shared.isProtectedDataAvailable ? 1 : 0])
        }
        let language = AppLanguage(code: Bundle.main.preferredLocalizations.first)
        var config = AgentConfig(language: language)   // reminders off until they can arrive (applyRemindersFlag)
        config.memory = Self.memoryFlag
        config.relations = Self.relationsFlag
        #if DEBUG
        let canned = CannedTransport.fromArguments
        cannedKey = canned == nil || ProcessInfo.processInfo.arguments.contains("-cannedNoKey") ? nil : "canned"   // -cannedNoKey: the first run's key step
        var agent = Agent(transport: RecordingTransport(base: canned.map { $0 as any Transport } ?? URLSessionTransport()), config: config)
        #else
        var agent = Agent(transport: RecordingTransport(base: URLSessionTransport()), config: config)
        #endif
        // The developer log (Settings → Tanılama "Geliştirici kaydı"): bodies only, never headers.
        let devlog = DevLog.shared
        agent.developerLog = { devlog.request($0) }
        agent.turnLog = { devlog.turn($0) }
        agent.firstToolSeen = { seen in Task { @MainActor in ThinkingWait.firstTool(seen.name) } }   // round 6: magnifier or laptop
        self.agent = agent
        engine = UserDefaults.standard.string(forKey: Self.engineKey).flatMap(EngineChoice.init(rawValue:)) ?? .appleSpeech
        worldID = UserDefaults.standard.string(forKey: Self.worldKey).flatMap(WorldID.init(rawValue:)) ?? .stone
        fullness = UserDefaults.standard.double(forKey: Self.fullnessKey)   // 0 when unset; parses a -worldFullness launch argument too
        hasKey = Keychain().read() != nil
        #if DEBUG
        if cannedKey != nil { hasKey = true }
        #endif
        watcher = NetworkWatcher { [weak self] in
            Task { @MainActor in self?.send(.retryHeld) }
        }
        protectedObserver = NotificationCenter.default.addObserver(forName: UIApplication.protectedDataDidBecomeAvailableNotification, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.reloadIfWaiting() }
        }
        session.pricing = config.models.agent.pricing
        session.promptVersion = PromptVersions.agent(reminders: false, memory: config.memory, relations: config.relations)
        Notifier.shared.model = self
        Notifier.shared.start()
        Notifier.shared.flush()
        // Day change and a time-zone change re-plan (the plan's days and instants move).
        for name in [Notification.Name.NSCalendarDayChanged, .NSSystemTimeZoneDidChange] {
            clockObservers.append(NotificationCenter.default.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in
                MainActor.assumeIsolated { self?.rescheduleReminders() }
            })
        }
        // Batch 3.3: open across midnight (or a clock change), the day turns over as a return to the front does.
        clockObservers.append(NotificationCenter.default.addObserver(forName: UIApplication.significantTimeChangeNotification, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated {
                DevLog.shared.event("day-changed", [:])
                self?.send(.appeared)
            }
        })
        // Batch 3.2: an interruption (a call, Siri, an alarm) while the voice listens keeps the words, unsent.
        clockObservers.append(NotificationCenter.default.addObserver(forName: AVAudioSession.interruptionNotification, object: nil, queue: .main) { [weak self] n in
            let began = (n.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt).flatMap(AVAudioSession.InterruptionType.init) == .began
            MainActor.assumeIsolated { if began { self?.audioInterrupted() } }
        })
        #if DEBUG
        // `-postDayChangeAfter <s>`: the day-change notice, s seconds after launch.
        if let s = Self.debugSeconds("-postDayChangeAfter") {
            Task { @MainActor in
                try? await Task.sleep(for: .seconds(s))
                NotificationCenter.default.post(name: UIApplication.significantTimeChangeNotification, object: nil)
            }
        }
        #endif
        // Feedback (the haptic engine and five audio players) costs ~235 ms on the main thread to create (simulator,
        // 2026-12-01). Created lazily it landed on his first touch and stalled that gesture; it is made here, after the
        // first frame, where nothing is being touched yet.
        Task { @MainActor in try? await Task.sleep(for: .milliseconds(400)); _ = Feedback.shared }
        #if DEBUG
        restoreSample()
        if ProcessInfo.processInfo.arguments.contains("-worldFlip") {   // a change of world on the home (step 5 checks)
            Task { @MainActor [weak self] in
                try? await Task.sleep(for: .seconds(8))
                guard let self else { return }
                self.worldID = self.worldID == .stone ? .water : .stone
            }
        }
        if ProcessInfo.processInfo.arguments.contains("-idleMeter") {   // the home at rest, 5 s, metered (T97 #1)
            Task { @MainActor in
                try? await Task.sleep(for: .seconds(4))
                let m = FrameMeter(); m.start(); try? await Task.sleep(for: .seconds(5)); m.finish("idleHome")
            }
        }
        if ProcessInfo.processInfo.arguments.contains("-eraseAfter") {   // erase 3 s after launch (data path checks)
            Task { @MainActor [weak self] in try? await Task.sleep(for: .seconds(3)); self?.eraseAll() }
        }
        if ProcessInfo.processInfo.arguments.contains("-lightEnvelope") {   // a phrase-like level at the tap's rate (~93 ms), logged
            Task { @MainActor in
                try? await Task.sleep(for: .seconds(3))
                // "yarın annemi ara, cuma burs formu": syllables, a short pause, more syllables, then silence.
                let phrase: [Double] = [0.75, 0.82, 0.6, 0.78, 0.7, 0.35, 0.8, 0.72, 0.15, 0.05, 0.05, 0.7, 0.85, 0.66, 0.74, 0.5,
                                        0.8, 0.62, 0.2] + Array(repeating: 0.04, count: 14)
                LightRenderer.envelope = []
                for v in phrase { LightInputs.shared.fake(level: v); try? await Task.sleep(for: .milliseconds(93)) }
                let rows = LightRenderer.envelope ?? []; LightRenderer.envelope = nil
                let url = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent("light_envelope.json")
                try? JSONSerialization.data(withJSONObject: rows).write(to: url)
            }
        }
        if UserDefaults.standard.object(forKey: "lightListen") != nil {   // -lightListen <0…1>: listening at that level
            let v = UserDefaults.standard.double(forKey: "lightListen")
            Task { @MainActor in for _ in 0..<300 { LightInputs.shared.fake(level: v); try? await Task.sleep(for: .milliseconds(100)) } }
        }
        if ProcessInfo.processInfo.arguments.contains("-stageFlip") {   // perf: the stage opens and closes 5 times
            Task { @MainActor [weak self] in
                try? await Task.sleep(for: .seconds(3))
                let meter = FrameMeter(); meter.start()
                for _ in 0..<5 {
                    self?.send(.startListening(voice: false)); try? await Task.sleep(for: .seconds(1.2))
                    self?.send(.cancel); try? await Task.sleep(for: .seconds(1.2))
                }
                meter.finish("stage")
            }
        }
        if ProcessInfo.processInfo.arguments.contains("-waitPhase") {   // the wait phase without a microphone
            Task { @MainActor [weak self] in
                // After an -autoSay turn has placed and toured, so the past has an exchange to show.
                try? await Task.sleep(for: .seconds(CannedTransport.autoSay == nil ? 2 : 25))
                guard let self else { return }
                self.beginListening(voice: false)
                try? await Task.sleep(for: .seconds(0.3))
                self.stopEngine(); self.typing = false; self.waiting = true
            }
        }
        if let i = ProcessInfo.processInfo.arguments.firstIndex(of: "-speechProblem"), i + 1 < ProcessInfo.processInfo.arguments.count {
            // The cold walk: the stage opens with one speech state, as if the engine had failed or were downloading.
            let p = ProcessInfo.processInfo.arguments[i + 1]
            Task { @MainActor [weak self] in
                try? await Task.sleep(for: .seconds(2))
                guard let self else { return }
                self.beginListening(voice: false)
                switch p {
                case "micDenied": self.speechProblem = .microphoneDenied
                case "recognitionDenied": self.speechProblem = .recognitionDenied
                case "turkishUnsupported": self.speechProblem = .turkishUnsupported
                case "downloading": self.speechDownloading = true
                default: self.speechProblem = .unavailable("walk")
                }
            }
        }
        debugCloseTwice()
        // Notifications that ask (§91): `-clockAt HH:mm` puts today's clock there (the asks' tests need an evening).
        let args = ProcessInfo.processInfo.arguments
        let day = args.firstIndex(of: "-clockDay").flatMap { $0 + 1 < args.count ? Int(args[$0 + 1]) : nil } ?? 0
        if let i = args.firstIndex(of: "-clockAt"), i + 1 < args.count, let t = ClockTime(hhmm: args[i + 1]),
           let base = Calendar.current.date(byAdding: .day, value: day, to: Date()),
           let at = Calendar.current.date(bySettingHour: t.hour, minute: t.minute, second: 0, of: base) {
            clockOffset = at.timeIntervalSinceNow
        }
        tellSessionReminders()
        debugAskingOn()
        debugAnswerAskTwice()
        // §95: `-waitDemo <seconds>` plays the developer page's canned wait after launch (the strips, the tests).
        if let i = ProcessInfo.processInfo.arguments.firstIndex(of: "-waitDemo"), i + 1 < ProcessInfo.processInfo.arguments.count,
           let secs = Double(ProcessInfo.processInfo.arguments[i + 1]) {
            Task { @MainActor [weak self] in try? await Task.sleep(for: .seconds(1.4)); self?.playWaitDemo(seconds: secs) }
        }
        if let words = CannedTransport.autoSay {
            Task { @MainActor [weak self] in
                try? await Task.sleep(for: .seconds(2))
                self?.beginListening(voice: false)
                try? await Task.sleep(for: .seconds(0.3))   // the typed engine starts asynchronously
                self?.type(words)
                try? await Task.sleep(for: .seconds(0.8))
                self?.finishListening()
            }
        }
        #endif
    }

    /// The clock every event and view reads (the sample's while one is loaded).
    var date: Date {
        #if DEBUG
        return Date().addingTimeInterval(clockOffset)
        #else
        return Date()
        #endif
    }

    /// The device's time zone decides what "now" is (decision §78); weeks start on Monday as before.
    var calendar: Calendar { .offload(in: .current) }

    var now: Now { Now(date, calendar: calendar) }

    /// A session for another snapshot (a sample loaded, reset or removed) keeps the running meter.
    private func carryingMeter(_ snapshot: Snapshot) -> Session {
        Meter.save(usage: session.usage, trace: session.trace)
        var next = Session(snapshot, usage: session.usage, trace: session.trace)
        next.pricing = session.pricing
        return next
    }

    /// Everything a placing shows and the tour visits: the new things, then every other thing the step changed
    /// (`Session.lastChanges`: also things its actions did not name, such as a work re-planned around a move).
    func placed(_ p: Session.Placing) -> (added: [ThingID], changed: [ThingID], all: [ThingID]) {
        var changed: [ThingID] = []
        let rows = session.lastChanges?.rows.map(\.id) ?? []
        for id in p.changed + rows where !p.added.contains(id) && !changed.contains(id) { changed.append(id) }
        return (p.added, changed, p.added + changed)
    }

    /// Where this session's snapshot is saved: the sample's file while a sample is loaded.
    private var activeStore: SnapshotStore? {
        #if DEBUG
        if sample != nil { return sampleStore }
        #endif
        return store
    }

    // MARK: Events

    func send(_ event: Session.Event) {
        let wasHeld: Bool = { if case .held = session.phase { return true } else { return false } }()
        defer {
            // A placing held (offline, or the agent unreachable): the "held" sound (Feedback turns it into a tick late
            // at night), once as the phase begins.
            if case .held = session.phase, !wasHeld, firstRun != .key { Feedback.shared.play(.held) }
        }
        if !logPrimed { logMeta = session.log.map { _ in LogMeta(at: nil) }; logPrimed = true }   // lines from before
        #if DEBUG
        turnTiming(event)
        #endif
        session.calendar = calendar
        let wasThinking: Bool = { if case .thinking = session.phase { return true } else { return false } }()
        #if DEBUG
        let t0 = CACurrentMediaTime()
        #endif
        let effects = session.handle(event, at: date)
        #if DEBUG
        let t1 = CACurrentMediaTime()
        defer {
            // The jobs' timings (lead, 12 Dec): a choice (Bugüne al and the rest) from the event to its saved state.
            if case .choose = event {
                DevLog.shared.event("time-choose", ["handleMs": (t1 - t0) * 1000, "allMs": (CACurrentMediaTime() - t0) * 1000])
            }
        }
        #endif
        // Speed rung (a), stage 0: the moment his words are whole, before any request, the bot nods: it heard and
        // holds them (docs/research/key_cost_speed_2026-12-09.md §3, row 0). Same call as the phase change.
        if !wasThinking, case .thinking = session.phase {
            BotCue.play(.nod)
            #if DEBUG
            DevLog.shared.event("heard-nod", ["sinceLastWordMs": turnLastWordAt.map { (Date().timeIntervalSince($0) * 1000).rounded() } ?? -1])
            #endif
        }
        for effect in effects { run(effect) }
        syncLog()
        firstRunFollows()
        if case .assisted = event, session.line != nil, botLineOverride?.sticky != true { botLineOverride = nil }
        switch event {
        case .appeared:
            remindersOnForeground()
            if saveFailing, !waitingForData { saveNow() }
            #if DEBUG
            appearedCount += 1
            #endif
        case .assisted: considerAskingToNotify()
        case .startListening: notifyAsk = nil
        default: break
        }
    }

    #if DEBUG
    /// T101: the parts of a turn the request records cannot show, as two devlog events (timestamps only, no words):
    /// `speech-end` when the utterance finishes (sinceLastWordMs: the silence wait and the transcript finalising), and
    /// `turn-shown` when the agent's result reaches the screen (since the last word, the speech end and the request).
    @ObservationIgnored private var turnLastWordAt: Date?
    @ObservationIgnored private var turnSpeechEndAt: Date?
    @ObservationIgnored private var turnSentAt: Date?

    private func turnTiming(_ event: Session.Event) {
        func ms(_ d: Date?) -> Double { d.map { (Date().timeIntervalSince($0) * 1000).rounded() } ?? -1 }
        switch event {
        case .words:
            turnLastWordAt = Date()
        case .finish:
            DevLog.shared.event("speech-end", ["sinceLastWordMs": ms(turnLastWordAt), "typed": typing ? 1 : 0])
            turnSpeechEndAt = Date(); turnSentAt = nil
        case .assisted:
            lastFinishToPlacedMs = ms(turnSpeechEndAt)
            DevLog.shared.event("turn-shown", ["sinceLastWordMs": ms(turnLastWordAt), "sinceSpeechEndMs": ms(turnSpeechEndAt),
                                               "sinceSentMs": ms(turnSentAt)])
        default: break
        }
    }
    #endif

    /// What the app keeps beside each line of the Session's log (the core's log has no clock): when it came, and for
    /// his words, the things that turn placed (the stage's past shows the time, the day and the rows: prototype
    /// exchangesHTML). Lines restored from a snapshot have no time.
    struct LogMeta { var at: Now?; var rows: [HeardRow] = [] }
    private(set) var logMeta: [LogMeta] = []
    private var logPrimed = false

    private func syncLog() {
        let n = session.log.count
        if logMeta.count > n { logMeta = Array(logMeta.prefix(n)) }
        while logMeta.count < n { logMeta.append(LogMeta(at: now)) }
        if case .placing(let p) = session.phase, let i = session.log.lastIndex(where: { $0.fromUser }), logMeta[i].rows.isEmpty {
            logMeta[i].rows = heardRows(p)
        }
    }

    /// What a placing heard, each with its place (the stage's heard rows and the past's rows).
    func heardRows(_ p: Session.Placing) -> [HeardRow] {
        let now = self.now, things = session.state.things
        return placed(p).all.compactMap { id in things.first { $0.id == id } }.map { t in
            HeardRow(area: Tokens.AreaKey(t.area), title: t.title, place: Words.detail(Home.detail(t, now: now), now: now))
        }
    }

    /// The mic or keyboard button on home.
    func beginListening(voice: Bool) {
        waiting = false
        interrupted = false
        speechProblem = nil
        let useVoice = voice && engine != .typed
        typing = !useVoice
        send(.startListening(voice: useVoice))
        if !useVoice { startEngine(typedEngine) }
    }

    /// "Tamam" on the stage: the engine stops and its final text finishes the utterance.
    func finishListening() {
        guard let engine = activeEngine else {
            if case .listening(let w) = session.phase { send(.finish(w)) }
            return
        }
        Task { await engine.stop() }
    }

    /// Typing on the stage.
    func type(_ text: String) {
        interrupted = false
        if typing {
            let engine = typedEngine
            Task { await engine.type(text) }
        } else {
            send(.words(text))
        }
    }

    /// Switch the open stage to the keyboard, keeping the words heard so far.
    func switchToTyping() {
        waiting = false
        let words: String = { if case .listening(let w) = session.phase { return w } else { return "" } }()
        stopEngine()
        typing = true
        startEngine(typedEngine, initial: words)
    }

    /// The app leaves the screen while the stage listens: stop the engine; its final text finishes the utterance.
    /// Typing is not finished (batch 3.1): the draft stays on the stage and nothing is sent.
    func finishIfListening() {
        guard !typing else { return }
        if case .listening = session.phase { finishListening() }
    }

    /// Batch 3.2: the mic stops, the words heard so far go into the field, unsent, with a calm note.
    func audioInterrupted() {
        guard !typing, activeEngine != nil, case .listening = session.phase else { return }
        interrupted = true
        switchToTyping()
    }

    func cancelListening() {
        waiting = false
        stopEngine()
        send(.cancel)
    }

    /// The mic again from the wait phase: the same utterance (still empty) listens on.
    func resumeListening() {
        waiting = false
        interrupted = false
        speechProblem = nil
        run(.startSpeech)
    }

    /// Arms the wait phase when a voice engine starts: if he has said nothing by `waitAfter`, the mic goes off.
    private func armWait() {
        waitTask?.cancel()
        waitTask = Task { [weak self] in
            try? await Task.sleep(for: .seconds(Self.waitAfter))
            guard !Task.isCancelled, let self, !self.typing, case .listening(let w) = self.session.phase,
                  w.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return }
            self.stopEngine()
            self.waiting = true
        }
    }

    /// The mic tapped while nothing was heard yet (T86 #15, lead 2026-12-01): listening stops and the stage stays, in
    /// the wait phase (the past visible, mic and keyboard to go on); leaving is the bot's.
    func stopListeningAndStay() {
        waitTask?.cancel()
        stopEngine()
        waiting = true
    }

    /// Resend words kept on the stage (after "Tam anlayamadım"), possibly edited.
    func resend(_ text: String) { send(.finish(text)) }

    // MARK: Effects

    private func run(_ effect: Session.Effect) {
        switch effect {
        case .startSpeech:
            switch engine {
            case .appleSpeech, .appleDictation:
                // "kulak": the listen sound plays first and the microphone opens after it (prototype listen(): the
                // sound before the mic, never into it; Tokens.Sound listen is 0.26 s long).
                Feedback.shared.play(.listen)
                let model: AppleSpeechEngine.Model = engine == .appleSpeech ? .speech : .dictation
                listenLead?.cancel()
                listenLead = Task { [weak self] in
                    try? await Task.sleep(for: .seconds(Self.listenLeadTime))
                    guard !Task.isCancelled, let self, case .listening = self.session.phase, !self.typing, self.activeEngine == nil else { return }
                    #if DEBUG
                    if let words = FakeVoiceEngine.words {
                        self.startEngine(FakeVoiceEngine(words: words))
                        // `-interruptAfter <s>`: a synthetic interruption s seconds after the voice starts listening.
                        if let s = Self.debugSeconds("-interruptAfter") {
                            Task { @MainActor in
                                try? await Task.sleep(for: .seconds(s))
                                NotificationCenter.default.post(name: AVAudioSession.interruptionNotification, object: nil,
                                                                userInfo: [AVAudioSessionInterruptionTypeKey: AVAudioSession.InterruptionType.began.rawValue])
                            }
                        }
                        return
                    }
                    #endif
                    self.startEngine(AppleSpeechEngine(model: model, onDownload: self.downloadFlag))
                    Feedback.shared.micListening = true
                    self.armWait()
                }
            case .typed: startEngine(typedEngine)
            }
        case .stopSpeech:
            stopEngine()
        case .assist(let call):
            var key = keychain.read()
            #if DEBUG
            if let k = cannedKey { key = k }
            #endif
            agent.config.botName = Self.storedBotName   // §86: the name he gave it, read at each turn (Settings may change it)
            agent.config.saysLess = Self.storedSaysLess
            #if DEBUG
            var agent = agent
            if let demo = waitDemo { agent = demo; waitDemo = nil; key = "canned" }   // §95: the developer page's wait
            #else
            let agent = agent
            #endif
            #if DEBUG
            turnSentAt = Date()
            #endif
            let earlyTask = takeEarly(for: call)
            agentTask = Task {
                var reused: AssistResult?
                if let earlyTask {
                    let r = await earlyTask.value
                    if case .success = r.outcome { reused = r }   // a failed early result is not reused
                }
                let result: AssistResult
                if let reused {
                    result = reused
                    #if DEBUG
                    self.earlyCounts.used += 1
                    DevLog.shared.event("early-used", [:])
                    #endif
                } else {
                    result = await agent.turn(call, key: key)   // no early one, or it failed: the call as before
                }
                guard !Task.isCancelled else { return }
                self.send(.assisted(token: call.token, result))
            }
        case .retryHeld(let after):
            retryTask?.cancel()
            retryTask = Task {
                try? await Task.sleep(for: .seconds(after))
                guard !Task.isCancelled else { return }
                self.send(.retryHeld)
            }
        case .persist:
            if waitingForData {
                DevLog.shared.event("save-skipped", ["notYetReadable": 1])
            } else {
                #if DEBUG
                let t = CACurrentMediaTime()
                saveNow()
                DevLog.shared.event("time-save", ["ms": (CACurrentMediaTime() - t) * 1000])
                #else
                saveNow()
                #endif
            }
            Meter.save(usage: session.usage, trace: session.trace)
            Evidence.write(session.trace)
            rescheduleReminders()
        case .settle(let token, let seconds):
            // §90: a kept line carries "Unut"; it stays long enough to read two lines and reach the button.
            let hold = session.lastChanges?.kept.isEmpty == false ? max(seconds, Self.keptLineSeconds) : seconds
            Task {
                try? await Task.sleep(for: .seconds(hold))
                self.send(.settled(token: token))
            }
        case .erase:
            // "Bütün verileri sil", and nothing else, removes all of it: his things, the developer log, evidence,
            // request facts and the usage meter (and the key, and a sample day). The app starts clean.
            // A turn still in flight is cancelled first, so its request and turn never reach the developer log after
            // the erase; the export file in tmp goes too.
            stopEngine()
            agentTask?.cancel(); agentTask = nil
            retryTask?.cancel(); retryTask = nil
            waitingForData = false
            Self.removeExports()
            let pricing = session.pricing
            #if DEBUG
            if sample != nil { removeSample() }
            try? SnapshotStore(url: Self.sampleURL).erase()   // a sample day saved but not loaded goes too
            UserDefaults.standard.removeObject(forKey: Self.sampleKey)
            #endif
            try? store?.erase()
            Meter.erase()
            Evidence.erase()
            RecordingTransport.erase()
            DevLog.shared.erase()
            keychain.delete()
            hasKey = false
            keyCheck = nil
            // The app's settings go too (bot name, speech language, sounds, haptics, world, developer switches): the
            // app opens as on the first day (§69, §73, §75).
            if let domain = Bundle.main.bundleIdentifier { UserDefaults.standard.removePersistentDomain(forName: domain) }
            adoptWorld(.stone)
            fullness = 0
            Notifier.shared.removeAll()
            reminderSettings = Self.loadReminderSettings()
            notifyAsk = nil; notifyAskPending = false
            // The app opens as on the first day: the first run plays again (brief 3.11).
            botLineOverride = nil
            firstRun = .intro
            UserDefaults.standard.set(FirstRunStep.intro.rawValue, forKey: Self.firstRunKey)
            Self.defaultSpeechLanguage()
            session = Session()
            session.pricing = pricing
            dataGeneration += 1
        }
    }

    private var downloadFlag: @Sendable (Bool) -> Void {
        { [weak self] on in Task { @MainActor in self?.speechDownloading = on } }
    }

    private func startEngine(_ engine: any SpeechEngine, initial: String = "") {
        stopEngine()
        activeEngine = engine
        typing = engine is TypedEngine
        listenTask = Task {
            do throws(SpeechFailure) {
                let stream = try await engine.start()
                if !initial.isEmpty, let typed = engine as? TypedEngine { await typed.type(initial) }
                for await update in stream {
                    switch update {
                    case .partial(let w):
                        self.send(.words(w))
                        if !(engine is TypedEngine) { self.armSilence(w) }
                    case .final(let w): self.silenceTask?.cancel(); self.activeEngine = nil; self.send(.finish(w))
                    }
                }
            } catch {
                // `error` is a SpeechFailure (typed throws). The stage stays open for typing.
                self.speechProblem = error
                self.activeEngine = nil
                self.switchToTyping()
            }
        }
    }

    /// D51 #3, native choice (the prototype has no mic): the utterance ends by itself after a silence, once at least one word
    /// was heard; the talk control still ends it at once. Adaptive (lead 2026-11-30, after "Attığın zaman" was cut
    /// mid-thought): `silenceEnd` after words that look finished (at least `finishedMinWords` words and the
    /// recogniser's own final result, nothing volatile pending), else `silenceEndUnfinished`.
    static let silenceEnd: Double = 1.8
    static let silenceEndUnfinished: Double = 3.0
    static let finishedMinWords = 4
    private var silenceTask: Task<Void, Never>?

    // MARK: Rung d: sending early (ios/handoff_streaming_app_side.md "Rung d", decision log 83)

    /// Debug `-noEarly`: the turn leaves at `.finish` as before (the comparison for rung d's timing).
    static let noEarly: Bool = {
        #if DEBUG
        ProcessInfo.processInfo.arguments.contains("-noEarly")
        #else
        false
        #endif
    }()
    /// §86: the bot's name as stored (Settings › Bot, the first run's step 4); empty is none.
    static var storedBotName: String? {
        let n = UserDefaults.standard.string(forKey: SettingsKey.botName)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return n.isEmpty ? nil : n
    }

    /// §86 addendum: "Ne kadar konuşsun" set to Az (settings.botTalk 0; absent is Olağan).
    static var storedSaysLess: Bool {
        UserDefaults.standard.object(forKey: SettingsKey.botTalk) != nil && UserDefaults.standard.integer(forKey: SettingsKey.botTalk) == 0
    }

    /// How old his last partial is when the turn leaves early (s). The windows above do not change.
    static let earlyAfter: Double = 0.7
    /// The early turn: the call `.finish` would start, and its request in flight.
    private var early: (call: Session.AssistCall, words: String, task: Task<AssistResult, Never>)?
    #if DEBUG
    /// Rung d: the time from `.finish` to the turn shown (ms), for the probe.
    private(set) var lastFinishToPlacedMs: Double = -1
    /// Devlog counts and the UI tests' probe: early-sent, early-used, early-dropped.
    private(set) var earlyCounts = (sent: 0, used: 0, dropped: 0)
    #endif

    #if DEBUG
    /// §95: the developer page's "8 sn bekleme göster": the next turn goes to a canned agent that answers after
    /// `seconds` with one line (no request leaves, nothing is placed); the words are typed for him.
    @ObservationIgnored private var waitDemo: Agent?
    func playWaitDemo(seconds: Double = 8) {
        let script = #"[[{"type":"tool_use","name":"say","input":{"text":"Sekiz saniye bekledim; bu bir denemeydi."}}]]"#
        waitDemo = Agent(transport: CannedTransport(script: Data(script.utf8), delay: seconds), config: agent.config)
        Task { @MainActor [weak self] in
            try? await Task.sleep(for: .seconds(0.6))   // settings closes first
            self?.beginListening(voice: false)
            try? await Task.sleep(for: .seconds(0.3))
            self?.type("bekleme denemesi")
            try? await Task.sleep(for: .seconds(0.8))
            self?.finishListening()
        }
    }
    #endif

    private func sendEarly(_ words: String) {
        guard let call = session.preview(words, at: date) else { return }
        var key = keychain.read()
        #if DEBUG
        if let k = cannedKey { key = k }
        #endif
        agent.config.botName = Self.storedBotName
        agent.config.saysLess = Self.storedSaysLess
        let agent = agent
        early = (call, words, Task { await agent.turn(call, key: key) })
        #if DEBUG
        earlyCounts.sent += 1
        DevLog.shared.event("early-sent", ["words": Double(words.split(whereSeparator: \.isWhitespace).count)])
        #endif
    }

    /// Rung d steps 2 and 4: he went on, left, typed, was interrupted or erased: the early request is thrown away
    /// (it was paid for; nothing of it reaches the session).
    private func dropEarly() {
        guard let e = early else { return }
        e.task.cancel(); early = nil
        #if DEBUG
        earlyCounts.dropped += 1
        DevLog.shared.event("early-dropped", [:])
        #endif
    }

    /// Rung d step 3: the early result when the real call asks exactly what it asked (and it did not fail).
    private func takeEarly(for call: Session.AssistCall) -> Task<AssistResult, Never>? {
        guard let e = early else { return nil }
        early = nil
        guard call.isAnswered(by: e.call) else {
            e.task.cancel()
            #if DEBUG
            earlyCounts.dropped += 1
            DevLog.shared.event("early-dropped", ["mismatch": 1])
            #endif
            return nil
        }
        return e.task
    }

    private func armSilence(_ words: String) {
        silenceTask?.cancel()
        if words != early?.words { dropEarly() }   // rung d step 2: he went on; the same words again keep it
        guard !words.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return }
        let count = words.split(whereSeparator: \.isWhitespace).count
        silenceTask = Task { [weak self] in
            // Rung d step 1: his last partial 700 ms old, settled, four or more words: the turn leaves now; the
            // silence window below still decides when he has finished.
            try? await Task.sleep(for: .seconds(Self.earlyAfter))
            guard !Task.isCancelled, let self, case .listening = self.session.phase, !self.typing else { return }
            if self.early == nil, count >= Self.finishedMinWords, !Self.noEarly, await (self.activeEngine as? AppleSpeechEngine)?.settled ?? true,
               !Task.isCancelled { self.sendEarly(words) }
            try? await Task.sleep(for: .seconds(Self.silenceEnd - Self.earlyAfter))
            guard !Task.isCancelled, case .listening = self.session.phase, !self.typing else { return }
            let settled = await (self.activeEngine as? AppleSpeechEngine)?.settled ?? true
            if count < Self.finishedMinWords || !settled {
                try? await Task.sleep(for: .seconds(Self.silenceEndUnfinished - Self.silenceEnd))
                guard !Task.isCancelled, case .listening = self.session.phase, !self.typing else { return }
            }
            self.finishListening()
        }
    }

    /// Queue 13: a save that fails (a full disk) tells him, calmly, after each change that was not saved; the file on disk stays the last good one (the
    /// store writes atomically), and the next change or the next foreground tries again.
    @ObservationIgnored private var saveFailing = false

    /// An event whose only effect is a save (§91: the reminder settings told, an ask answered in the background, a
    /// "Sonra"), handled outside `send` so nothing else runs; true when it saved.
    @discardableResult
    func handleQuietly(_ event: Session.Event, refresh: Bool = false) -> Bool {
        session.calendar = calendar
        let saved = session.handle(event, at: date).contains { if case .persist = $0 { return true } else { return false } }
        if saved { persistQuietly(); if refresh { dataGeneration += 1 } }
        return saved
    }

    /// A save outside `send` (the Session told the reminder settings, an ask answered in the background).
    func persistQuietly() {
        guard !waitingForData else { return }
        saveNow()
        Meter.save(usage: session.usage, trace: session.trace)
    }

    /// The debug clock's shift from the phone's (0 in a release build): what iOS is asked to fire is on the phone's clock.
    var debugClockOffset: TimeInterval {
        #if DEBUG
        return clockOffset
        #else
        return 0
        #endif
    }

    private func saveNow() {
        do {
            #if DEBUG
            if ProcessInfo.processInfo.arguments.contains("-failSave") {
                throw CocoaError(.fileWriteOutOfSpace)
            }
            #endif
            try activeStore?.save(session.snapshot)
            saveFailing = false
            WidgetFeed.update(session.state, now: now, world: Tones.world(worldID, fullness: fullness), clockOffset: clockOffset)   // a no-op without the widget
        } catch {
            // ExistingFileNotReadable: the store refuses to write over a file it cannot read; logged only (W3).
            let notReadable = error is SnapshotStore.ExistingFileNotReadable
            DevLog.shared.event("save-failed", ["notReadable": notReadable ? 1 : 0])
            // After the event that saved (a turn's own line would replace it): not being saved matters more.
            // Every change that is not saved says so (a turn's own line would replace it, so it comes after the event).
            if !notReadable { Task { @MainActor in self.botLineOverride = (String(localized: "failure.save"), false) } }
            saveFailing = !notReadable
        }
    }

    private func stopEngine() {
        // Rung d step 4: leaving, typing, an interruption, erase. Not at `.finish` (the phase is thinking by then and
        // the early turn is about to be taken).
        if !{ if case .thinking = session.phase { return true } else { return false } }() { dropEarly() }
        listenLead?.cancel(); listenLead = nil
        Feedback.shared.micListening = false
        waitTask?.cancel(); waitTask = nil
        silenceTask?.cancel(); silenceTask = nil
        listenTask?.cancel()
        listenTask = nil
        if let engine = activeEngine {
            activeEngine = nil
            Task { await engine.stop() }
        }
    }

    // MARK: Settings

    /// The first sentence decides steps 8 and 9 (brief §2, 3.4): held for want of a key opens the key step; held for any
    /// other reason, or placed, ends the first run.
    private func firstRunFollows() {
        guard firstRun == .firstThing || firstRun == .key else { return }
        switch session.phase {
        case .held(_, .noKey) where NativeChoices.FirstRun.asksForKey: advanceFirstRun(to: .key)
        case .held: advanceFirstRun(to: .done)
        case .placing: advanceFirstRun(to: .done)
        default: break
        }
    }

    /// Step 8: the key is stored and checked first; only a valid key places the held words.
    func saveKeyForFirstRun(_ key: String) {
        let trimmed = key.filter { !$0.isWhitespace && !$0.isNewline }
        guard !trimmed.isEmpty else { return }
        hasKey = keychain.save(trimmed)
        keyCheck = nil
        if hasKey { checkKey() }
    }

    func saveKey(_ key: String) {
        // Pasted keys may carry spaces or line breaks anywhere: a key never contains whitespace, so all of it goes.
        let trimmed = key.filter { !$0.isWhitespace && !$0.isNewline }
        guard !trimmed.isEmpty else { return }
        hasKey = keychain.save(trimmed)
        keyCheck = nil
        if hasKey { send(.retryHeld) }
    }

    /// The stored key's shape for Tanılama (never its value).
    var keyShape: String { RecordingTransport.keyShape(keychain.read()) }

    func removeKey() {
        keychain.delete()
        hasKey = false
        keyCheck = nil
    }

    /// "Sına": one free call with the stored key.
    func checkKey() {
        guard !isChecking else { return }
        guard let key = keychain.read() else { keyCheck = .failed(.noKey); return }
        isChecking = true
        let agent = agent
        Task {
            let result = await agent.check(key: key)
            self.keyCheck = result
            self.isChecking = false
        }
    }

    func eraseAll() { send(.eraseAll) }

    /// The export copy, named with the day it was made (ISO, not localized): written only when he shares it.
    private static func exportURL(on date: Date) -> URL {
        let f = DateFormatter(); f.locale = Locale(identifier: "en_US_POSIX"); f.dateFormat = "yyyy-MM-dd"
        return FileManager.default.temporaryDirectory.appendingPathComponent("Offload-\(f.string(from: date)).json")
    }

    /// Export copies left in tmp (any day's).
    static var exportCopies: [URL] {
        let tmp = FileManager.default.temporaryDirectory
        return ((try? FileManager.default.contentsOfDirectory(at: tmp, includingPropertiesForKeys: nil)) ?? [])
            .filter { $0.lastPathComponent.hasPrefix("Offload") && $0.pathExtension == "json" }
    }

    static func removeExports() { for u in exportCopies { try? FileManager.default.removeItem(at: u) } }

    /// His file was not readable at launch (protected data unavailable): load it now that it may be. Called when
    /// protected data becomes available and on every return to the front. Still not readable: keep waiting.
    func reloadIfWaiting() {
        guard waitingForData, let store else { return }
        switch store.load() {
        case .notYetReadable: return
        case .loaded(let s):
            waitingForData = false
            #if DEBUG
            if sample != nil { return }   // a sample day is on screen; his file is read again when it is removed
            #endif
            session = carryingMeter(s)
            dataGeneration += 1
        case .empty, .unreadable:
            waitingForData = false
        }
        DevLog.shared.event("reload-load", ["protectedData": UIApplication.shared.isProtectedDataAvailable ? 1 : 0])
    }

    /// Settings › Verin › Dışa aktar: his things and his words still waiting, as one JSON file for the share sheet
    /// (the snapshot's shape, so it reads back). Nothing else (queue 13): no cost log, no turn trace, no bot line; the
    /// key lives in the Keychain and never in the snapshot.
    /// Writes the export copy now (the share sheet asks for it when he taps "Dışa aktar").
    func writeExport() throws -> URL {
        let url = Self.exportURL(on: date)
        #if DEBUG
        let t = CACurrentMediaTime()
        defer { DevLog.shared.event("time-export", ["ms": (CACurrentMediaTime() - t) * 1000]) }
        #endif
        try Self.exportData(session.snapshot).write(to: url, options: .atomic)
        return url
    }

    /// The kit's export (§90): state and queue, and what the bot keeps about him when there is any.
    static func exportData(_ s: Snapshot) throws -> Data { try s.exportData() }

    #if DEBUG
    /// The export test's probe (`-exportProbe`): the export's top-level keys, whether it holds anything shaped like a
    /// key or the stored key itself, and whether a given title is in it.
    func exportProbe(title: String) -> String {
        guard let d = try? Self.exportData(session.snapshot), let text = String(data: d, encoding: .utf8),
              let obj = try? JSONSerialization.jsonObject(with: d) as? [String: Any] else { return "error" }
        let key = keychain.read() ?? ""
        let leaks = text.contains("sk-ant") || (!key.isEmpty && text.contains(key))
        return "keys=\(obj.keys.sorted().joined(separator: ",")) key=\(leaks ? 1 : 0) title=\(text.contains(title) ? 1 : 0)"
    }
    #endif
}

#if DEBUG
/// The prototype's three fake days (design/fixtures), for trying the app on the phone without a key.
enum SampleDay: String, CaseIterable, Identifiable {
    /// `stack9`: the light day with its "Ev" stack grown to nine things (D81 B: squares in an open stack).
    /// `blank` ("Boş gün", §66): nothing held at all (the clock page).
    case light, full, empty, stack9, blank
    var id: String { rawValue }
    var fixture: String { self == .stack9 ? "day_light" : self == .blank ? "day_empty" : "day_" + rawValue }

    /// The fixture's JSON for this day: stack9 adds seven fake "Ev" things to the light day's two (short names that
    /// fit a square, and two that do not, so both forms show).
    func data() -> Data? {
        guard let d = Fixtures.data(fixture) else { return nil }
        if self == .blank, var j = (try? JSONSerialization.jsonObject(with: d)) as? [String: Any] {
            j["things"] = [[String: Any]](); j["nextNumber"] = 1
            return try? JSONSerialization.data(withJSONObject: j)
        }
        guard self == .stack9, var j = (try? JSONSerialization.jsonObject(with: d)) as? [String: Any],
              var things = j["things"] as? [[String: Any]],
              let ev = things.first(where: { $0["group"] as? String == "Ev" }) else { return d }
        let titles = ["Çöp", "Bulaşık", "Toz al", "Ütü", "Çiçek", "Perdeleri yıkamaya ver", "Mutfak dolabını düzenle"]
        for (i, t) in titles.enumerated() {
            var x = ev
            x["id"] = "ev\(i + 1)"; x["title"] = t; x["note"] = ""
            things.append(x)
        }
        j["things"] = things
        return try? JSONSerialization.data(withJSONObject: j)
    }
}

extension AppModel {
    private static let sampleKey = "debugSample"
    /// The sample's own folder, so SnapshotStore.erase() (which removes the store's whole folder) can only ever
    /// remove the sample. It used to sit in Application Support itself, where erase() took his snapshot, the meter,
    /// evidence and requests with it.
    fileprivate static let sampleURL = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        .appendingPathComponent("Offload", isDirectory: true).appendingPathComponent("sample", isDirectory: true)
        .appendingPathComponent("sample_snapshot.json")
    private static let oldSampleURL = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        .appendingPathComponent("sample_snapshot.json")

    /// Once: a sample file at the old place moves into the sample folder.
    fileprivate static func migrateSampleFile() {
        let fm = FileManager.default
        guard fm.fileExists(atPath: oldSampleURL.path), !fm.fileExists(atPath: sampleURL.path) else { return }
        try? fm.createDirectory(at: sampleURL.deletingLastPathComponent(), withIntermediateDirectories: true)
        try? fm.moveItem(at: oldSampleURL, to: sampleURL)
    }

    /// Loads a fresh sample day: its state from the fixture, "now" from clock.json. His own snapshot is not touched.
    func loadSample(_ day: SampleDay) {
        guard let d = day.data(), let state = try? JSONDecoder().decode(OffloadState.self, from: d) else { return }
        stopEngine()
        let store = SnapshotStore(url: Self.sampleURL)
        try? store.erase()   // the sample folder only
        sampleStore = store
        sample = day
        clockOffset = Self.sampleOffset()
        UserDefaults.standard.set(day.rawValue, forKey: Self.sampleKey)
        session = carryingMeter(Snapshot(state: state))
        try? store.save(session.snapshot)
        dataGeneration += 1
    }

    /// Back to his own data, exactly as it was saved.
    func removeSample() {
        stopEngine()
        try? sampleStore?.erase()   // the sample folder only
        sampleStore = nil
        sample = nil
        clockOffset = 0
        UserDefaults.standard.removeObject(forKey: Self.sampleKey)
        var snapshot = Snapshot()
        switch store?.load() {
        case .loaded(let s)?: snapshot = s
        case .notYetReadable?: waitingForData = true
        default: break
        }
        session = carryingMeter(snapshot)
        dataGeneration += 1
    }

    /// A sample still loaded at the last launch comes back where it was (its clock restarts at the fixture's now).
    fileprivate func restoreSample() {
        Self.migrateSampleFile()
        // `-resetSample [light|full|empty]` (UI tests): the sample day loads fresh at launch, whatever the last run
        // left behind (a moved thing once left a pending question that broke the tests). Default: light.
        let args = ProcessInfo.processInfo.arguments
        if args.contains("-removeExports") { Self.removeExports() }   // the export test starts with no copy in tmp
        if args.contains("-eraseAll") { eraseAll(); return }   // meter_check: the same erase as Settings, at launch
        if args.contains("-removeSample") { removeSample(); return }   // checks: back to his own data at launch
        if let i = args.firstIndex(of: "-resetSample") {
            let named = args.indices.contains(i + 1) ? SampleDay(rawValue: args[i + 1]) : nil
            loadSample(named ?? .light)
            return
        }
        guard let raw = UserDefaults.standard.string(forKey: Self.sampleKey), let day = SampleDay(rawValue: raw) else { return }
        let store = SnapshotStore(url: Self.sampleURL)
        let result = store.load()
        if case .notYetReadable = result { return }   // not readable yet: the sample comes back at the next launch
        guard case .loaded(let s) = result else { loadSample(day); return }
        sampleStore = store
        sample = day
        clockOffset = Self.sampleOffset()
        session = carryingMeter(s)
    }

    private static func sampleOffset() -> TimeInterval {
        let n = Fixtures.now
        var c = DateComponents()
        c.year = n.day.year; c.month = n.day.month; c.day = n.day.day; c.hour = n.time.hour; c.minute = n.time.minute
        guard let d = Calendar.offload.date(from: c) else { return 0 }
        // `-sampleShiftDays N`: the sample's clock N days on (times that passed on an earlier day; RolledRowUITests).
        let a = ProcessInfo.processInfo.arguments
        let shift = a.firstIndex(of: "-sampleShiftDays").flatMap { a.indices.contains($0 + 1) ? Double(a[$0 + 1]) : nil } ?? 0
        return d.timeIntervalSinceNow + shift * 86_400
    }
}
#endif

#if DEBUG
extension AppModel {
    static func debugSeconds(_ flag: String) -> Double? {
        let a = ProcessInfo.processInfo.arguments
        guard let i = a.firstIndex(of: flag), i + 1 < a.count else { return nil }
        return Double(a[i + 1])
    }
}

/// UI tests (batch 3.2): `-fakeVoice '<words>'`: a voice engine that "hears" the words at once and holds them until it
/// is stopped (no microphone on the simulator). It is not a TypedEngine, so the stage is in the voice mode.
actor FakeVoiceEngine: SpeechEngine {
    static var words: String? {
        let a = ProcessInfo.processInfo.arguments
        guard let i = a.firstIndex(of: "-fakeVoice"), i + 1 < a.count else { return nil }
        return a[i + 1]
    }
    /// Rung d tests: `-fakeVoiceMore '<words>'` comes `-fakeVoiceGap s` (default 1) after the first words, as a
    /// pause mid-sentence and then more of it.
    static var more: (words: String, gap: Double)? {
        let a = ProcessInfo.processInfo.arguments
        guard let i = a.firstIndex(of: "-fakeVoiceMore"), i + 1 < a.count else { return nil }
        let g = a.firstIndex(of: "-fakeVoiceGap").flatMap { $0 + 1 < a.count ? Double(a[$0 + 1]) : nil } ?? 1
        return (a[i + 1], g)
    }
    private(set) var words: String
    private var continuation: AsyncStream<SpeechUpdate>.Continuation?
    init(words: String) { self.words = words }
    func start() async throws(SpeechFailure) -> AsyncStream<SpeechUpdate> {
        let (stream, c) = AsyncStream.makeStream(of: SpeechUpdate.self)
        continuation = c
        c.yield(.partial(words))
        if let more = Self.more {
            Task { try? await Task.sleep(for: .seconds(more.gap)); await self.goOn(more.words) }
        }
        return stream
    }
    private func goOn(_ more: String) {
        guard let c = continuation else { return }
        words += " " + more
        c.yield(.partial(words))
    }
    func stop() async {
        continuation?.yield(.final(words)); continuation?.finish(); continuation = nil
    }
}
#endif
