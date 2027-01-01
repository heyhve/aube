import XCTest
@testable import AubeCore

final class AgendaTimingTests: XCTestCase {
    private func date(_ iso: String) -> Date { ISO8601DateFormatter().date(from: iso)! }

    func testEventBoundsAreHalfOpen() {
        let start = date("2027-01-01T00:00:00Z")
        let end = date("2027-01-02T00:00:00Z")
        let day = DateInterval(start: start, end: end)
        XCTAssertTrue(AgendaTiming.overlaps(start: start, end: end, interval: day))
        XCTAssertFalse(AgendaTiming.overlaps(start: end, end: end.addingTimeInterval(3600), interval: day))
        XCTAssertFalse(AgendaTiming.overlaps(start: start.addingTimeInterval(-3600), end: start, interval: day))
        XCTAssertTrue(AgendaTiming.overlaps(start: start, end: start, interval: day))
        XCTAssertFalse(AgendaTiming.overlaps(start: end, end: end, interval: day))
        XCTAssertTrue(AgendaTiming.overlaps(start: start.addingTimeInterval(-3600), end: end.addingTimeInterval(3600), interval: day))
    }

    func testContinuationAndAllDayLabels() {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(secondsFromGMT: 0)!
        c.locale = Locale(identifier: "en_US_POSIX")
        let day = date("2027-01-01T12:00:00Z")
        let start = date("2026-12-31T23:00:00Z")
        let end = date("2027-01-02T01:00:00Z")
        XCTAssertEqual(AgendaTiming.label(start: start, end: end, allDay: false, on: day, calendar: c), "←–→")
        XCTAssertEqual(AgendaTiming.label(start: start, end: end, allDay: true, on: day, calendar: c), "All day")
    }

    func testDayBoundariesFollowDST() {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "America/Toronto")!
        let spring = c.dateInterval(of: .day, for: date("2027-03-14T12:00:00Z"))!
        let fall = c.dateInterval(of: .day, for: date("2027-11-07T12:00:00Z"))!
        XCTAssertEqual(spring.duration, 23 * 3600)
        XCTAssertEqual(fall.duration, 25 * 3600)
        XCTAssertTrue(AgendaTiming.overlaps(start: spring.end.addingTimeInterval(-60), end: spring.end, interval: spring))
        XCTAssertFalse(AgendaTiming.overlaps(start: fall.end, end: fall.end.addingTimeInterval(60), interval: fall))
    }
}

final class LoginRegistrationTests: XCTestCase {
    private enum Status: Equatable { case disabled, enabled, awaitingApproval }
    private enum Failure: Error { case rejected }
    private final class FakeService {
        var status = Status.disabled
        var next = Status.enabled
        var fail = false
        var noChange = false
        var registerCalls = 0
        var unregisterCalls = 0

        func apply(_ enabled: Bool) throws -> Status {
            try LoginRegistration.apply(enabled: enabled, status: { self.status },
                isRegistered: { $0 == .enabled || $0 == .awaitingApproval },
                register: {
                    self.registerCalls += 1
                    if self.fail { throw Failure.rejected }
                    if !self.noChange { self.status = self.next }
                },
                unregister: {
                    self.unregisterCalls += 1
                    if self.fail { throw Failure.rejected }
                    if !self.noChange { self.status = .disabled }
                })
        }
    }

    func testRegistrationAndRemovalAreIdempotent() throws {
        let service = FakeService()
        XCTAssertEqual(try service.apply(false), .disabled)
        XCTAssertEqual(service.unregisterCalls, 0)
        XCTAssertEqual(try service.apply(true), .enabled)
        XCTAssertEqual(try service.apply(true), .enabled)
        XCTAssertEqual(service.registerCalls, 1)
        XCTAssertEqual(try service.apply(false), .disabled)
        XCTAssertEqual(service.unregisterCalls, 1)
    }

    func testApprovalRequiredIsNotFalseSuccessOrRepeatedRegistration() throws {
        let service = FakeService()
        service.next = .awaitingApproval
        XCTAssertEqual(try service.apply(true), .awaitingApproval)
        XCTAssertEqual(try service.apply(true), .awaitingApproval)
        XCTAssertEqual(service.registerCalls, 1)
        XCTAssertEqual(try service.apply(false), .disabled)
    }

    func testServiceErrorsAndUnconfirmedStatusAreReported() {
        let service = FakeService()
        service.fail = true
        XCTAssertThrowsError(try service.apply(true))
        XCTAssertEqual(service.status, .disabled)
        service.fail = false
        service.noChange = true
        XCTAssertThrowsError(try service.apply(true))
        XCTAssertEqual(service.status, .disabled)
    }
}
