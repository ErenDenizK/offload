import Foundation
import UIKit
import UserNotifications
import OffloadCore
import OffloadKit

/// Reminders, the app side (decision §74, ios/handoff_reminders_app_side.md): what is pending follows the plan after
/// every save, on foreground, at day change and on a time-zone change; the two actions; the tap; the one question.
extension AppModel {
    static let reminderSettingsKey = "reminders.settings"
    /// He was asked once (or answered the system dialog some other way): never asked again.
    static let notifyAskedKey = "reminders.asked"

    /// The page's switch and lead; off until he allows it (the kit's default `true` is only the kit's).
    static func loadReminderSettings() -> ReminderSettings {
        guard let d = UserDefaults.standard.data(forKey: reminderSettingsKey),
              let s = try? JSONDecoder().decode(ReminderSettings.self, from: d) else { return ReminderSettings(enabled: false, leadMinutes: 30) }
        return s
    }

    func setReminders(_ s: ReminderSettings) {
        reminderSettings = s
        if let d = try? JSONEncoder().encode(s) { UserDefaults.standard.set(d, forKey: Self.reminderSettingsKey) }
        rescheduleReminders()
    }

    /// The title iOS shows: the bot's name if he gave one, otherwise none (iOS shows the app's name).
    private var reminderTitle: String {
        (UserDefaults.standard.string(forKey: SettingsKey.botName) ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var openThings: Set<ThingID> { Set(session.state.things.filter { $0.state == .open }.map(\.id)) }

    private var remindersPaused: Bool {
        #if DEBUG
        return sampleLoaded   // a sample day runs on its own clock: nothing of it reaches the phone's notifications
        #else
        return false
        #endif
    }

    func plan(enabled: Bool? = nil) -> [PlannedReminder] {
        var s = reminderSettings
        if let enabled { s.enabled = enabled }
        return ReminderPlan.plan(session.state, now: now, settings: s, calendar: calendar)
    }

    /// The plan becomes what iOS holds.
    func rescheduleReminders() {
        tellSessionReminders()   // §91: the Session re-plans its one ask first
        let plan = remindersPaused ? [] : plan()
        let title = reminderTitle, open = openThings, calendar = calendar, ask = askToSchedule
        reminderSync?.cancel()
        reminderSync = Task { @MainActor in
            await Notifier.shared.sync(plan, ask: ask, title: title, openThings: open, calendar: calendar)
            #if DEBUG
            await self.refreshPendingProbe()
            #endif
        }
    }

    /// On every open: the plan again, ended taps cleared, and the permission's state read for the page.
    func remindersOnForeground() {
        rescheduleReminders()
        let open = openThings, now = now
        Task { @MainActor in
            await Notifier.shared.clearEnded(openThings: open, now: now)
            await Notifier.shared.clearAsks()   // §91: after `.appeared`, every delivered ask goes
            let was = notifyStatus
            notifyStatus = await Notifier.shared.status()
            if was != notifyStatus { rescheduleReminders() }   // the Session hears whether reminders can arrive
            #if DEBUG
            await refreshPendingProbe()
            #endif
            // Turned off in the phone's settings since: the switch shows off; turned back on there: on again if it was.
            if notifyStatus == .denied, reminderSettings.enabled { setReminders(ReminderSettings(enabled: false, leadMinutes: reminderSettings.leadMinutes)) }
        }
    }

    /// After a turn that placed something: the first time the plan (as if on) is not empty, the one question (point 7).
    func considerAskingToNotify() {
        guard !UserDefaults.standard.bool(forKey: Self.notifyAskedKey), !reminderSettings.enabled, !remindersPaused,
              !plan(enabled: true).isEmpty else { return }
        Task { @MainActor in
            switch await Notifier.shared.status() {
            case .notDetermined: notifyAskPending = true
            case .authorized, .provisional, .ephemeral:   // allowed before (a reinstall): on, without asking
                UserDefaults.standard.set(true, forKey: Self.notifyAskedKey)
                setReminders(ReminderSettings(enabled: true, leadMinutes: reminderSettings.leadMinutes))
            default:
                UserDefaults.standard.set(true, forKey: Self.notifyAskedKey)
            }
        }
    }

    /// The home has settled (no talk, no tour): the question comes up on the stage.
    func showNotifyAskIfPending() {
        guard notifyAskPending, case .idle = session.phase else { return }
        notifyAskPending = false
        notifyAsk = .question
    }

    /// "Ver": the system dialog; "Verme" or a refusal there: off, and the bot says so once.
    func answerNotifyAsk(_ yes: Bool) {
        UserDefaults.standard.set(true, forKey: Self.notifyAskedKey)
        guard yes else { notifyAsk = .refused; return }
        Task { @MainActor in
            let allowed = await Notifier.shared.requestPermission()
            notifyStatus = await Notifier.shared.status()
            if allowed {
                setReminders(ReminderSettings(enabled: true, leadMinutes: reminderSettings.leadMinutes))
                notifyAsk = nil
            } else {
                notifyAsk = .refused
            }
        }
    }

    func closeNotifyAsk() {
        if notifyAsk == .question { UserDefaults.standard.set(true, forKey: Self.notifyAskedKey) }
        notifyAsk = nil
    }

    /// The page's switch turned on: asks iOS when it was never asked; when iOS says no, the page shows the way there.
    func turnRemindersOn(_ on: Bool) {
        guard on else { setReminders(ReminderSettings(enabled: false, leadMinutes: reminderSettings.leadMinutes)); return }
        Task { @MainActor in
            var status = await Notifier.shared.status()
            if status == .notDetermined {
                UserDefaults.standard.set(true, forKey: Self.notifyAskedKey)
                _ = await Notifier.shared.requestPermission()
                status = await Notifier.shared.status()
            }
            notifyStatus = status
            if status == .authorized || status == .provisional || status == .ephemeral {
                setReminders(ReminderSettings(enabled: true, leadMinutes: reminderSettings.leadMinutes))
            }
        }
    }

    // MARK: Responses

    /// "Kapat" closes the thing once, as a tap on the home does; "Sonra" sends one repeat an hour later; a tap opens the
    /// thing's day with the thing shown (product logic 59).
    func notificationResponse(id: String, action: String, info: [AnyHashable: Any]) {
        reloadIfWaiting()
        if let ask = AskAction(rawValue: action) { answerAsk(id: id, ask); return }
        let things = Notifier.things(info)
        switch action {
        case Notifier.ActionID.close:
            closeFromReminder(things.first)
        case Notifier.ActionID.later:
            let title = reminderTitle
            remindedLater(things)   // §91: "Sonra" answers; that thing is not asked about this evening
            Task { @MainActor in await Notifier.shared.scheduleAgain(after: id, info: info, title: title) }
        case UNNotificationDefaultActionIdentifier:
            if let first = things.first(where: { id in session.state.things.contains { $0.id == id } }) {
                openFromReminder = first; openFromReminderTick += 1
            }
        default: break
        }
    }

    /// Idempotent: a thing already closed (the same action delivered twice, or closed on the home meanwhile) is not
    /// open, so the reducer refuses the second close and nothing changes.
    func closeFromReminder(_ id: ThingID?) {
        guard let id, session.state.things.contains(where: { $0.id == id && $0.state == .open }) else { return }
        send(.choose(id, .close(id)))
    }

    #if DEBUG
    /// Debug: the pending requests as "HH:mm|body" lines, for the UI tests (they cannot read iOS's list).
    func refreshPendingProbe() async {
        let pending = await Notifier.shared.center.pendingNotificationRequests()
        let f = DateFormatter(); f.dateFormat = "HH:mm"
        pendingProbe = pending.compactMap { r -> (Date, String)? in
            if r.identifier.hasPrefix(Notifier.askPrefix) {   // an ask: its planned slot on the app's (debug) clock
                let d = (r.trigger as? UNCalendarNotificationTrigger)?.nextTriggerDate() ?? .distantFuture
                return (d, "ask " + ((r.content.userInfo["time"] as? String) ?? "?") + "|" + r.content.body + "|" + r.content.categoryIdentifier)
            }
            guard let d = (r.trigger as? UNCalendarNotificationTrigger)?.nextTriggerDate()
                    ?? (r.trigger as? UNTimeIntervalNotificationTrigger)?.nextTriggerDate() else { return nil }
            return (d, f.string(from: d) + "|" + r.content.body)
        }.sorted { $0.0 < $1.0 }.map(\.1).joined(separator: "\n")
        let today = now.day
        let placed = session.state.things.filter { $0.state == .open }.map { t -> String in
            let off = (t.when.day ?? t.pickedFor).flatMap { d in (-30...60).first { today.adding(days: $0) == d } }
            return "thing|\(t.title)|" + (off.map { $0 >= 0 ? "+\($0)" : "\($0)" } ?? "-")
        }.sorted().joined(separator: "\n")
        pendingProbe = "askSaved:\(askSavedCount)\n" + placed + "\n" + pendingProbe
        pendingProbe = "done:\(session.state.things.filter { $0.state == .done }.count)\nstatus:\(notifyStatus.rawValue) asked:\(UserDefaults.standard.bool(forKey: Self.notifyAskedKey) ? 1 : 0) on:\(reminderSettings.enabled ? 1 : 0) plan:\(plan(enabled: true).count) paused:\(remindersPaused ? 1 : 0) things:\(session.state.things.count)\nflag:\(remindersLive ? 1 : 0)\(session.promptVersion == PromptVersions.agent(reminders: true, memory: memoryOn, relations: relationsOn) ? 1 : 0)\n" + pendingProbe
    }

    /// Debug: `-reminderCloseTwice <title>`: "Kapat" on that thing's reminder, delivered twice (the app's idempotence).
    func debugCloseTwice() {
        let a = ProcessInfo.processInfo.arguments
        guard let i = a.firstIndex(of: "-reminderCloseTwice"), i + 1 < a.count else { return }
        Task { @MainActor in
            try? await Task.sleep(for: .seconds(3))
            guard let thing = session.state.things.first(where: { $0.title == a[i + 1] }) else { return }
            for _ in 0..<2 { notificationResponse(id: "debug", action: Notifier.ActionID.close, info: ["things": [thing.id.rawValue]]) }
        }
    }
    #endif
}

/// The one question on the stage (point 7).
enum NotifyAsk: Equatable {
    case question
    /// "Tamam, haber vermem; hepsi burada duruyor.", once.
    case refused
}
