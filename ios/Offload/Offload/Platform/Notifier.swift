import Foundation
import UserNotifications
import OffloadCore
import OffloadKit

/// Feeling: he put it down and walked away; the shelf taps his shoulder once, at the right moment, and never again
/// (decision §74, ios/handoff_reminders_app_side.md). The kit decides what is pending (`ReminderPlan`); this only
/// makes iOS hold exactly that: local requests, no server, no time-sensitive level.
@MainActor
final class Notifier: NSObject, UNUserNotificationCenterDelegate {
    static let shared = Notifier()
    let center = UNUserNotificationCenter.current()
    /// Set by AppModel at launch (before the app finishes launching, so an action that launched it is delivered).
    weak var model: AppModel?
    /// A response that arrived before the model was there.
    private var early: [(id: String, action: String, info: [AnyHashable: Any])] = []

    enum Category {
        /// One plain thing at its hour: "Kapat" and "Sonra".
        static let closable = "offload.closable"
        /// The one "Sonra" repeat: "Kapat" only.
        static let again = "offload.again"
    }
    enum ActionID {
        static let close = "offload.close"
        static let later = "offload.later"
    }
    /// The "Sonra" repeat comes this long after the tap.
    static let againAfter: TimeInterval = 3600
    static let againSuffix = "-again"
    /// Every ask's request identifier starts with this (`PlannedAsk.id`).
    static let askPrefix = "a-"

    /// The one ask to have pending (§91): its words and its fire instant on the phone's clock.
    struct AskRequest {
        var ask: PlannedAsk
        var body: String
        var fireAt: Date
    }

    func start() {
        center.delegate = self
        let close = UNNotificationAction(identifier: ActionID.close, title: String(localized: "reminder.close"), options: [.authenticationRequired])
        let later = UNNotificationAction(identifier: ActionID.later, title: String(localized: "reminder.later"), options: [.authenticationRequired])
        // §91: the two kinds of ask; applied in the background (no `.foreground`), after the phone is unlocked (§69).
        let askCategories = PlannedAsk.Kind.allCases.map { kind in
            UNNotificationCategory(identifier: kind.category, actions: kind.actions.map {
                UNNotificationAction(identifier: $0.rawValue, title: Words.askAction($0), options: [.authenticationRequired])
            }, intentIdentifiers: [])
        }
        center.setNotificationCategories(Set([
            UNNotificationCategory(identifier: Category.closable, actions: [close, later], intentIdentifiers: []),
            UNNotificationCategory(identifier: Category.again, actions: [close], intentIdentifiers: []),
        ] + askCategories))
    }

    // MARK: Permission

    func status() async -> UNAuthorizationStatus { await center.notificationSettings().authorizationStatus }

    /// The system dialog; true when he allowed it.
    func requestPermission() async -> Bool {
        (try? await center.requestAuthorization(options: [.alert, .sound])) ?? false
    }

    // MARK: Scheduling

    /// Makes the pending requests exactly `plan` (plus a live "Sonra" repeat whose thing is still open): removes what is
    /// not planned, adds what is not pending. A changed line has a new id, so nothing is edited in place.
    func sync(_ plan: [PlannedReminder], ask: AskRequest? = nil, title: String, openThings: Set<ThingID>, calendar: Calendar) async {
        let pending = await center.pendingNotificationRequests()
        let planned = Set(plan.map(\.id))
        let stale = pending.filter { r in
            if r.identifier.hasPrefix(Self.askPrefix) { return r.identifier != ask?.ask.id }   // at most one ask pending
            if r.identifier.hasSuffix(Self.againSuffix) { return !Self.things(r.content.userInfo).allSatisfy(openThings.contains) }
            return !planned.contains(r.identifier)
        }.map(\.identifier)
        if !stale.isEmpty { center.removePendingNotificationRequests(withIdentifiers: stale) }
        let have = Set(pending.map(\.identifier))
        for p in plan where !have.contains(p.id) {
            try? await center.add(request(p, title: title, calendar: calendar))
        }
        // One that fired already waits for his answer: never scheduled again.
        if let ask, !have.contains(ask.ask.id), ask.fireAt > Date() {
            try? await center.add(request(ask, title: title, calendar: calendar))
        }
    }

    private func request(_ r: AskRequest, title: String, calendar: Calendar) -> UNNotificationRequest {
        let c = UNMutableNotificationContent()
        c.title = title
        c.body = r.body
        c.interruptionLevel = .passive   // silent, no sound
        c.categoryIdentifier = r.ask.kind.category
        c.userInfo = ["thing": r.ask.thing.rawValue, "kind": r.ask.kind.rawValue, "day": r.ask.day.iso, "time": r.ask.time.hhmm]
        let parts = calendar.dateComponents([.year, .month, .day, .hour, .minute], from: r.fireAt)
        return UNNotificationRequest(identifier: r.ask.id, content: c, trigger: UNCalendarNotificationTrigger(dateMatching: parts, repeats: false))
    }

    /// At an open (after `.appeared`): delivered asks go, answered or not.
    func clearAsks() async {
        let ids = await center.deliveredNotifications().map(\.request.identifier).filter { $0.hasPrefix(Self.askPrefix) }
        if !ids.isEmpty { center.removeDeliveredNotifications(withIdentifiers: ids) }
    }

    private func request(_ p: PlannedReminder, title: String, calendar: Calendar) -> UNNotificationRequest {
        let c = UNMutableNotificationContent()
        c.title = title
        c.body = Words.reminder(p.line)
        if p.passive { c.interruptionLevel = .passive } else { c.interruptionLevel = .active; c.sound = .default }
        if p.closable { c.categoryIdentifier = Category.closable }
        c.userInfo = ["things": p.things.map(\.rawValue), "kind": p.kind.rawValue, "day": p.day.iso, "time": p.time.hhmm,
                      "title": Self.title(p.line) ?? ""]
        let parts = calendar.dateComponents([.year, .month, .day, .hour, .minute], from: p.fireDate)
        return UNNotificationRequest(identifier: p.id, content: c, trigger: UNCalendarNotificationTrigger(dateMatching: parts, repeats: false))
    }

    /// The thing's own title, for the "Sonra" repeat's line.
    private static func title(_ line: ReminderLine) -> String? {
        switch line {
        case .now(let t), .again(let t): return t
        case .before(_, let t, _): return t
        default: return nil
        }
    }

    static func things(_ info: [AnyHashable: Any]) -> [ThingID] {
        (info["things"] as? [String] ?? []).map(ThingID.init(rawValue:))
    }

    /// "Sonra": one repeat an hour later, the thing unchanged, with "Kapat" only.
    func scheduleAgain(after id: String, info: [AnyHashable: Any], title: String) async {
        guard !id.hasSuffix(Self.againSuffix), let thing = info["title"] as? String, !thing.isEmpty else { return }
        let c = UNMutableNotificationContent()
        c.title = title
        c.body = Words.reminder(.again(title: thing))
        c.sound = .default
        c.interruptionLevel = .active
        c.categoryIdentifier = Category.again
        var i = info; i["kind"] = "again"
        c.userInfo = i
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: Self.againAfter, repeats: false)
        try? await center.add(UNNotificationRequest(identifier: id + Self.againSuffix, content: c, trigger: trigger))
    }

    /// Point 5: nothing more is sent, and no pile of old taps: delivered reminders whose time ended go (fired on an
    /// earlier day, or today with every thing closed or dropped, or a line whose time is before now).
    func clearEnded(openThings: Set<ThingID>, now: Now) async {
        let delivered = await center.deliveredNotifications()
        let ended = delivered.filter { n in
            let info = n.request.content.userInfo
            guard let iso = info["day"] as? String, let hhmm = info["time"] as? String else { return false }
            let fired = Day(iso: iso)
            if let fired, fired < now.day { return true }
            if !Self.things(info).contains(where: openThings.contains) { return true }
            if info["kind"] as? String == "morning" { return false }
            return (ClockTime(hhmm: hhmm).map { $0 < now.time } ?? false) && fired == now.day
        }.map(\.request.identifier)
        if !ended.isEmpty { center.removeDeliveredNotifications(withIdentifiers: ended) }
    }

    /// Everything goes ("Bütün verileri sil").
    func removeAll() {
        center.removeAllPendingNotificationRequests()
        center.removeAllDeliveredNotifications()
    }

    // MARK: Delegate

    nonisolated func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent notification: UNNotification) async
        -> UNNotificationPresentationOptions {
        [.banner, .list, .sound]
    }

    nonisolated func userNotificationCenter(_ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse) async {
        let id = response.notification.request.identifier, action = response.actionIdentifier
        let info = response.notification.request.content.userInfo
        let things = (info["things"] as? [String]) ?? [], kind = info["kind"] as? String ?? "", title = info["title"] as? String ?? ""
        let day = info["day"] as? String ?? "", time = info["time"] as? String ?? ""
        let plain: [AnyHashable: Any] = ["things": things, "kind": kind, "title": title, "day": day, "time": time]
        await MainActor.run {
            nonisolated(unsafe) let i = plain
            self.receive(id: id, action: action, info: i)
        }
    }

    private func receive(id: String, action: String, info: [AnyHashable: Any]) {
        guard let model else { early.append((id, action, info)); return }
        model.notificationResponse(id: id, action: action, info: info)
    }

    /// Delivers a response that came before the model.
    func flush() {
        guard let model else { return }
        let waiting = early; early = []
        for r in waiting { model.notificationResponse(id: r.id, action: r.action, info: r.info) }
    }
}
