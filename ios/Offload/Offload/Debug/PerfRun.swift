#if DEBUG
import SwiftUI
import QuartzCore

/// Step 9 measurements (debug only): `-gallery perf.<scenario>` runs a scripted scenario for a few seconds with a
/// display-link frame meter, then writes Documents/perf_<scenario>.json (frame intervals p50 / p95 / max, frames over
/// 16.7 ms and over 33 ms, resident memory). Scenarios: pop (open/close the Burs pop 5 times, blur on), strip (slide
/// 0 → 2 → 0), idle (the light live at rest), home2 (the home drawn twice, as the pop's blur copy does, no pop),
/// light (the governed light, 12 s), scroll (the home column moved up and down for 10 s by offset, not by a finger, over
/// the live light). Every run also reports the light's GPU ms per frame (light pass + composite, GPUClock).
/// The light's world comes from -world / -worldFullness (Gallery.world).

/// GPU milliseconds of each light command buffer (debug only; written from Metal's completion thread).
final class GPUClock: @unchecked Sendable {
    static let shared = GPUClock()
    private let lock = NSLock()
    private var ms: [Double] = []
    func add(_ v: Double) { lock.lock(); if v > 0, ms.count < 20_000 { ms.append(v) }; lock.unlock() }
    func reset() { lock.lock(); ms = []; lock.unlock() }
    func summary() -> [String: Any] {
        lock.lock(); let d = ms.sorted(); lock.unlock()
        func pct(_ p: Double) -> Double { d.isEmpty ? 0 : d[min(d.count - 1, Int(Double(d.count) * p))] }
        return ["gpuFrames": d.count, "gpuP50ms": pct(0.5), "gpuP95ms": pct(0.95), "gpuMaxms": d.last ?? 0,
                "gpuOver2ms": d.filter { $0 > 2 }.count]
    }
}

@MainActor
final class FrameMeter {
    private var link: CADisplayLink?
    private var stamps: [CFTimeInterval] = []
    private var posesAt = (0, 0.0)
    private final class Proxy: NSObject { var tick: (CADisplayLink) -> Void = { _ in }; @objc func t(_ l: CADisplayLink) { tick(l) } }
    private let proxy = Proxy()

    /// Main-thread busy stretches over 8 ms (seconds since start, ms): tells a slow frame's main-thread work (SwiftUI
    /// building and laying out) from render-server or GPU work (ROUTE 1.3b).
    private var busy: [[Double]] = []
    private var woke: CFTimeInterval = 0
    private var observer: CFRunLoopObserver?

    func start() {
        stamps = []
        busy = []
        let t0 = CACurrentMediaTime()
        let o = CFRunLoopObserverCreateWithHandler(nil, CFRunLoopActivity.afterWaiting.rawValue | CFRunLoopActivity.beforeWaiting.rawValue, true, 0) { [weak self] _, act in
            let now = CACurrentMediaTime()
            MainActor.assumeIsolated {
                guard let self else { return }
                if act == .afterWaiting { self.woke = now }
                else if self.woke > 0, (now - self.woke) * 1000 > 8 {
                    self.busy.append([((self.woke - t0) * 1000).rounded() / 1000, ((now - self.woke) * 10000).rounded() / 10])
                }
            }
        }
        CFRunLoopAddObserver(CFRunLoopGetMain(), o, .commonModes); observer = o
        GPUClock.shared.reset()
        posesAt = (BotRig.poses, CACurrentMediaTime())
        proxy.tick = { [weak self] l in MainActor.assumeIsolated { self?.stamps.append(l.timestamp) } }
        let l = CADisplayLink(target: proxy, selector: #selector(Proxy.t(_:)))
        l.preferredFrameRateRange = CAFrameRateRange(minimum: 60, maximum: 120, preferred: 120)
        l.add(to: .main, forMode: .common); link = l
    }

    func finish(_ id: String, extra: [String: Any] = [:]) {
        link?.invalidate(); link = nil
        if let o = observer { CFRunLoopRemoveObserver(CFRunLoopGetMain(), o, .commonModes); observer = nil }
        let gaps = zip(stamps.dropFirst(), stamps).map { (at: $1 - (stamps.first ?? 0), ms: ($0 - $1) * 1000) }
        let d = gaps.map(\.ms).sorted()
        // Where the slow frames fall (seconds since the meter started, ms): ROUTE 1.3 places them against the pop's opens.
        let slow = gaps.filter { $0.ms > 16.7 }.map { [($0.at * 1000).rounded() / 1000, ($0.ms * 10).rounded() / 10] }
        func pct(_ p: Double) -> Double { d.isEmpty ? 0 : d[min(d.count - 1, Int(Double(d.count) * p))] }
        var info = task_vm_info_data_t(); var count = mach_msg_type_number_t(MemoryLayout<task_vm_info_data_t>.size / MemoryLayout<natural_t>.size)
        let kr = withUnsafeMutablePointer(to: &info) { $0.withMemoryRebound(to: integer_t.self, capacity: Int(count)) { task_info(mach_task_self_, task_flavor_t(TASK_VM_INFO), $0, &count) } }
        let mb = kr == KERN_SUCCESS ? Double(info.phys_footprint) / 1_048_576 : -1
        let out: [String: Any] = ["id": id, "frames": d.count, "p50ms": pct(0.5), "p95ms": pct(0.95), "maxms": d.last ?? 0,
                                  "over16_7": d.filter { $0 > 16.7 }.count, "over33": d.filter { $0 > 33.4 }.count, "footprintMB": mb]
            .merging(["slow": slow, "busy": busy, "popSkip": UserDefaults.standard.string(forKey: "popSkip") ?? ""]) { a, _ in a }
            .merging(extra) { a, _ in a }.merging(GPUClock.shared.summary()) { a, _ in a }
            .merging(["botPosesPerSec": Double(BotRig.poses - posesAt.0) / max(0.001, CACurrentMediaTime() - posesAt.1)]) { a, _ in a }
        let url = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent("perf_\(id).json")
        if let data = try? JSONSerialization.data(withJSONObject: out) { try? data.write(to: url) }
    }
}

struct PerfRun: View {
    let scenario: String
    @State private var pop = PopController()
    @State private var stripPos: Double = 0
    @State private var scrollY: CGFloat = 0
    @State private var meter = FrameMeter()

    var body: some View {
        GeometryReader { geo in
            ZStack {
                // "light": the governed light at rest (the app's QualityGovernor picks the level), steps reported.
                LightView(state: LightState(time: 0), still: false,
                          quality: scenario == "light" ? QualityGovernor.shared.level : Tokens.Background.QualityRules.start).ignoresSafeArea()
                if let f = Fixtures.state("row.open") {
                    let data = HomeData(f.state, now: Fixtures.now, display: Fixtures.display("row.open"))
                    if scenario == "home2" {
                        ZStack {
                            HomeScreen(data: data, height: geo.size.height)
                            HomeScreen(data: data, height: geo.size.height).blur(radius: Tokens.Blur.scrim).opacity(0.5)
                        }
                    } else if scenario == "scroll" {
                        HomeScreen(data: data, height: geo.size.height, fixedScroll: scrollY)
                    } else if scenario == "strip" || scenario == "idle" {
                        HomeScreen(data: data, height: geo.size.height, stripPosition: stripPos, fixedScroll: 0)
                    } else {
                        HomeWithPop(data: data, state: f.state, height: geo.size.height, fixedScroll: CGFloat(f.view.scroll ?? 0), controller: pop)
                    }
                }
            }
        }
        .statusBarHidden(true)
        .task {
            try? await Task.sleep(for: .seconds(1.5))
            meter.start()
            if scenario == "light" { QualityGovernor.shared.start() }
            switch scenario {
            case "pop":
                for _ in 0..<5 {
                    pop.open(source: "burs", thing: "burs"); try? await Task.sleep(for: .seconds(0.7))
                    pop.close(); try? await Task.sleep(for: .seconds(0.7))
                }
            case "strip":
                for target in [2.0, 0, 2, 0] { stripPos = target; try? await Task.sleep(for: .seconds(0.9)) }
            case "light":
                try? await Task.sleep(for: .seconds(12))
            case "scroll":
                // 10 s: five sweeps down and up, each half on the scroll spring's feel (ease in-out, 1 s).
                for i in 0..<10 {
                    withAnimation(.easeInOut(duration: 1)) { scrollY = i % 2 == 0 ? 500 : 0 }
                    try? await Task.sleep(for: .seconds(1))
                }
            default:
                try? await Task.sleep(for: .seconds(5))
            }
            let g = QualityGovernor.shared
            // A pop run writes perf_pop-<copy>.json (flat, blur, plain, none).
            let skip = UserDefaults.standard.string(forKey: "popSkip").map { "-" + $0.replacingOccurrences(of: ",", with: "+") } ?? ""
            let id = scenario == "pop" ? "pop-" + HomeWithPop.copy + skip : scenario
            meter.finish(id, extra: scenario == "light"
                ? ["level": g.level, "steps": g.steps.map { ["t": $0.t, "level": $0.level, "meanMs": $0.meanMs] }] : ["popCopy": HomeWithPop.copy])
        }
    }
}
#endif
