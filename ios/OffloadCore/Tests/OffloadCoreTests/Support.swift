import Foundation
@testable import OffloadCore

func day(_ s: String) -> Day { Day(iso: s)! }
func time(_ s: String) -> ClockTime { ClockTime(hhmm: s)! }
func now(_ d: String, _ t: String) -> Now { Now(day: day(d), time: time(t)) }

/// Default "now" of the capture test: Cumartesi 28 Kasım 2026, 12:40.
let saturday = now("2026-11-28", "12:40")

func json(_ s: String) -> JSONValue { JSONValue.parse(Data(s.utf8))! }
func op(_ s: String) throws -> Op { try Op(json: json(s)) }

/// Repo root, found from this file (ios/OffloadCore/Tests/OffloadCoreTests/Support.swift).
let repoRoot = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
    .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
