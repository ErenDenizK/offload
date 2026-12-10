import Foundation
import UserNotifications
import OffloadCore
import OffloadKit

/// Notifications that ask (decision §91, ios/handoff_asks_app_side.md). Feeling: the shelf notices, once, the one
/// thing that time alone made untrue, and offers the fix in one tap; silence is an answer too. The Session plans,
/// stores and answers; the app tells it the reminder settings, schedules the one ask it names, forwards the buttons
/// and shows one line at the next open.
extension AppModel {
    /// What the Session must know of the reminder page: on only while reminders can arrive (switched on, allowed by
    /// iOS, not a sample day), with the lead chosen.
    var effectiveReminders: ReminderSettings {
        ReminderSettings(enabled: remindersLive && !remindersPausedForAsks, leadMinutes: reminderSettings.leadMinutes)
    }

    private var remindersPausedForAsks: Bool {
        #if DEBUG
        return sampleLoaded
        #else
        return false
        #endif
    }

    /// Sent before every sync of what iOS holds (after every save, on foreground, at day change, when the page or the
    /// permission changes, and after a new Session): the Session re-plans its ask; a changed ask is saved.
    func tellSessionReminders() {
        // At launch iOS's permission is not read yet: a page that is on cannot really be "not asked", so wait for the
        // read instead of withdrawing a planned ask and planning it again a moment later.
        guard !(notifyStatus == .notDetermined && reminderSettings.enabled) else { return }
        handleQuietly(.reminders(effectiveReminders))
    }

    /// The ask to have pending, with its words and its fire instant on the phone's clock (a debug clock shifts it).
    var askToSchedule: Notifier.AskRequest? {
        guard let a = session.ask, !remindersPausedForAsks else { return nil }
        return Notifier.AskRequest(ask: a, body: Words.ask(a.line), fireAt: a.fireDate.addingTimeInterval(-debugClockOffset))
    }

    /// The settings switch "Sana sorabilirim".
    func setAsking(_ on: Bool) { send(.asking(on)) }

    /// A button of an ask, applied in the background: no `.appeared` here (the app did not open).
    func answerAsk(id: String, _ action: AskAction) {
        tellSessionReminders()
        let saved = handleQuietly(.askAnswered(id: id, action), refresh: true)
        #if DEBUG
        DevLog.shared.event("ask-answered", ["saved": saved ? 1 : 0])
        if saved { askSavedCount += 1 }
        #endif
        if saved { rescheduleReminders() }
    }

    /// "Sonra" on a reminder is an answer too: that thing is not asked about this evening.
    func remindedLater(_ things: [ThingID]) {
        let saved = things.map { handleQuietly(.remindedLater($0)) }.contains(true)
        if saved { rescheduleReminders() }
    }

    #if DEBUG
    /// Debug: `-askAnswerTwice <action raw value>`: that button of the pending ask, delivered twice before the open
    /// (as iOS would in the background), for the idempotence test.
    func debugAnswerAskTwice() {
        let a = ProcessInfo.processInfo.arguments
        guard let i = a.firstIndex(of: "-askAnswerTwice"), i + 1 < a.count, let action = AskAction(rawValue: a[i + 1]) else { return }
        guard let id = session.ask?.id else { DevLog.shared.event("ask-answered", ["none": 1]); return }
        for _ in 0..<2 { notificationResponse(id: id, action: action.rawValue, info: [:]) }
    }

    /// Debug: `-asking`: the switch on at launch (the UI tests' way past the settings page).
    func debugAskingOn() {
        guard ProcessInfo.processInfo.arguments.contains("-asking"), !session.asking else { return }
        send(.asking(true))
    }
    #endif
}
