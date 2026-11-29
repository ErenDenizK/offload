import Foundation
import OffloadCore

extension Calendar {
    /// The instant of a local day and time, for Foundation's formatters (the UI never hand-formats dates).
    public func date(_ day: Day, _ time: ClockTime = ClockTime(hour: 12, minute: 0)!) -> Date? {
        var c = DateComponents()
        c.year = day.year
        c.month = day.month
        c.day = day.day
        c.hour = time.hour
        c.minute = time.minute
        return date(from: c)
    }
}
