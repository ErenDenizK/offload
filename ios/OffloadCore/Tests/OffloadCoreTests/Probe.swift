import Testing
import Foundation
@testable import OffloadCore
@Test func probe() { #expect(Probe.x == 1); #expect(TimeZone(identifier: "Europe/Istanbul") != nil) }
