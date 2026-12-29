import CloudKit
import SwiftData
import XCTest
@testable import ParentStrength

@MainActor
private final class MockFamilyStore: FamilyStore {
    var owner = "A"
    var rows = FamilyCache()
    var writes = [Publication]()
    var offline = false
    var onWrite: (() throws -> Void)?
    var records = [UUID: SessionSummary]()
    func account() async throws -> String { owner }
    var beforeSnapshot: (() throws -> Void)?
    func snapshot() async throws -> FamilyCache {
        try beforeSnapshot?()
        return rows
    }
    func write(_ publication: Publication) async throws {
        writes.append(publication)
        try onWrite?()
        if offline { throw URLError(.notConnectedToInternet) }
        records[publication.sessionID] = publication.summary
    }
}

final class FamilyTests: XCTestCase {
    private let recipient = Recipient(owner: "A", viewer: "B", grant: UUID())
    private let url = URL.temporaryDirectory.appending(path: UUID().uuidString)
    override func tearDownWithError() throws {
        if FileManager.default.fileExists(atPath: url.path) {
            try FileManager.default.removeItem(at: url)
        }
    }

    @MainActor
    func testProjectionAndConsent() throws {
        let person = Person()
        let session = WorkoutSession(person: person)
        XCTAssertNil(SessionSummary(session))
        session.endedAt = .now
        session.activeSeconds = 320
        session.endReason = .left
        XCTAssertNil(SessionSummary(session))
        session.endReason = .stopped
        session.skippedCount = 3
        session.checkIn = CheckIn(difficulty: .easy, discomfort: .knee, completion: .partial)
        let row = try XCTUnwrap(SessionSummary(session))
        XCTAssertEqual(row.status, .partial)
        XCTAssertEqual(row.durationSeconds, 320)
        person.addressForm = "Alex"
        person.characterID = "oak"
        session.checkIn?.difficulty = .tooHard
        session.checkIn?.discomforts = [.dizziness]
        session.endReason = .discomfort
        XCTAssertEqual(row, SessionSummary(session))
        let json = try JSONSerialization.jsonObject(with: JSONEncoder().encode(row)) as? [String: Any]
        XCTAssertEqual(Set(try XCTUnwrap(json).keys),
                       ["version", "id", "profileID", "date", "status", "durationSeconds"])
        XCTAssertEqual(row.version, 2)
        session.endReason = .completed
        XCTAssertEqual(SessionSummary(session)?.status, .partial)
        session.checkIn?.completion = .full
        XCTAssertEqual(SessionSummary(session)?.status, .completed)
        session.activeSeconds = nil
        XCTAssertNil(SessionSummary(session))
    }

    @MainActor
    func testStartDaySurvivesMidnightAndZoneChange() throws {
        let start = try XCTUnwrap(ISO8601DateFormatter().date(from: "2026-12-29T15:59:00Z"))
        let person = Person()
        let session = WorkoutSession(person: person, startedAt: start)
        session.startTimeZoneID = "Asia/Shanghai"
        session.endedAt = start.addingTimeInterval(600)
        session.activeSeconds = 600
        session.endReason = .completed
        let row = try XCTUnwrap(SessionSummary(session))
        XCTAssertEqual(row.date, "2026-12-29")
        var viewer = Calendar(identifier: .gregorian)
        viewer.timeZone = try XCTUnwrap(TimeZone(identifier: "America/New_York"))
        XCTAssertEqual(viewer.component(.day, from: try XCTUnwrap(row.day(in: viewer))), 29)
        session.startTimeZoneID = nil
        XCTAssertNil(SessionSummary(session))
    }

    @MainActor
    func testLegacyQueueBecomesWithdrawal() async throws {
        let mock = MockFamilyStore()
        let change = Publication(profileID: UUID(), sessionID: UUID(), summary: nil)
        try Outbox(url: url).enqueue(change, account: "A")
        var json = try XCTUnwrap(JSONSerialization.jsonObject(with: Data(contentsOf: url)) as? [[String: Any]])
        var entry = try XCTUnwrap(json[0]["change"] as? [String: Any])
        entry["summary"] = ["difficulty": "easy", "discomforts": ["knee"]] as [String: Any]
        json[0]["change"] = entry
        try JSONSerialization.data(withJSONObject: json).write(to: url)
        let reopened = try Outbox(url: url)
        XCTAssertFalse(try String(contentsOf: url, encoding: .utf8).contains("knee"))
        try await reopened.flush(to: mock, account: "A")
        XCTAssertEqual(mock.writes, [change])
    }

    @MainActor
    func testBackfillAndIdempotentEditAndWithdrawal() async throws {
        let container = try ModelContainer(for: DeviceIdentity.self, Person.self, WorkoutSession.self, CheckIn.self,
                                           configurations: ModelConfiguration(isStoredInMemoryOnly: true, cloudKitDatabase: .none))
        let person = Person()
        let session = WorkoutSession(person: person)
        container.mainContext.insert(session)
        person.profileID = nil
        session.sessionID = nil
        session.endedAt = .now
        session.activeSeconds = 320
        session.endReason = .completed
        let mock = MockFamilyStore()
        let service = FamilySharing(store: mock, queue: try Outbox(url: url))
        try await service.approve(session, for: recipient)
        let id = try XCTUnwrap(session.sessionID)
        let profile = try XCTUnwrap(person.profileID)
        session.activeSeconds = 400
        try await service.approve(session, for: recipient)
        XCTAssertEqual(mock.records.count, 1)
        XCTAssertEqual(mock.records[id]?.durationSeconds, 400)
        XCTAssertEqual(mock.writes.map(\.sessionID), [id, id])
        try await service.withdraw(profileID: profile, sessionID: id, for: recipient)
        XCTAssertTrue(mock.records.isEmpty)
    }

    @MainActor
    func testRetrySurvivesRelaunchAndChecksAccount() async throws {
        let mock = MockFamilyStore()
        let box = try Outbox(url: url)
        let change = Publication(profileID: UUID(), sessionID: UUID(), summary: nil)
        try box.enqueue(change, account: "A")
        try box.enqueue(change, account: "A")
        XCTAssertEqual(box.count, 1)
        let now = Date()
        mock.offline = true
        do {
            try await box.flush(to: mock, account: "A", now: now)
            XCTFail("Expected offline failure")
        } catch let error as URLError {
            XCTAssertEqual(error.code, .notConnectedToInternet)
        }
        let reopened = try Outbox(url: url)
        mock.offline = false
        try await reopened.flush(to: mock, account: "A", now: now.addingTimeInterval(4))
        mock.owner = "B"
        try await reopened.flush(to: mock, account: "B", now: now.addingTimeInterval(6))
        try await reopened.flush(to: mock, account: "A", now: now.addingTimeInterval(6))
        XCTAssertEqual(mock.writes.count, 1)
        mock.owner = "A"
        try await reopened.flush(to: mock, account: "A", now: now.addingTimeInterval(6))
        XCTAssertEqual(mock.writes, [change, change])
        XCTAssertEqual(try Outbox(url: url).count, 0)
    }

    @MainActor
    func testWithdrawalDuringUploadSurvivesAcknowledgement() async throws {
        let mock = MockFamilyStore()
        let box = try Outbox(url: url)
        let person = Person()
        let session = WorkoutSession(person: person)
        session.endedAt = .now
        session.activeSeconds = 320
        session.endReason = .completed
        let row = try XCTUnwrap(SessionSummary(session))
        try box.enqueue(Publication(profileID: row.profileID, sessionID: row.id, summary: row, recipient: recipient), account: "A")
        mock.onWrite = {
            try box.enqueue(Publication(profileID: row.profileID, sessionID: row.id, summary: nil, recipient: self.recipient), account: "A")
        }
        try await box.flush(to: mock, account: "A")
        XCTAssertEqual(box.count, 1)
        mock.onWrite = nil
        try await box.flush(to: mock, account: "A")
        XCTAssertTrue(mock.records.isEmpty)
        XCTAssertEqual(box.count, 0)
    }

    @MainActor
    func testRevocationAndAccountReset() async throws {
        let mock = MockFamilyStore()
        let service = FamilySharing(store: mock, queue: try Outbox(url: url))
        let key = FamilyProfile(owner: "other", profileID: UUID())
        mock.rows[key] = []
        await service.refresh()
        XCTAssertNotNil(service.cache[key])
        mock.rows = [:]
        await service.refresh()
        XCTAssertTrue(service.cache.isEmpty)
        mock.rows[key] = []
        await service.refresh()
        service.reset()
        XCTAssertTrue(service.cache.isEmpty)
    }

    @MainActor
    func testDashboardBoundaries() throws {
        var calendar = Calendar(identifier: .iso8601)
        calendar.timeZone = try XCTUnwrap(TimeZone(secondsFromGMT: 0))
        let now = try XCTUnwrap(calendar.date(from: DateComponents(year: 2026, month: 1, day: 7, hour: 12)))
        let person = Person()
        func row(_ daysAgo: Int) throws -> SessionSummary {
            let date = try XCTUnwrap(calendar.date(byAdding: .day, value: -daysAgo, to: now))
            let session = WorkoutSession(person: person, startedAt: date)
            session.startTimeZoneID = "UTC"
            session.endedAt = date.addingTimeInterval(600)
            session.activeSeconds = 600
            session.endReason = .completed
            return try XCTUnwrap(SessionSummary(session))
        }
        let a = FamilyProfile(owner: "A", profileID: try XCTUnwrap(person.profileID))
        let b = FamilyProfile(owner: "B", profileID: a.profileID)
        let latest = try row(0)
        let rows = try [row(21), row(14), row(7), row(2),
                        latest, latest, row(2), row(-1)]
        let stats = ProfileStats.dashboard([a: rows, b: [try row(10)]], now: now,
                                          calendar: calendar, recentLimit: 1)
        let first = try XCTUnwrap(stats[a])
        XCTAssertEqual(first.weeklyCount, 2)
        XCTAssertEqual(first.streakWeeks, 4)
        XCTAssertEqual(first.recent, [latest])
        XCTAssertEqual(stats[b]?.weeklyCount, 0)
        let gap = ProfileStats.dashboard([a: [try row(7), try row(21)], b: []],
                                        now: now, calendar: calendar)
        XCTAssertEqual(gap[a]?.streakWeeks, 1)
    }
}

extension FamilyTests {
    @MainActor
    func testInviteScope() throws {
        func share(_ name: String) -> CKShare {
            let share = CKShare(recordZoneID: .init(zoneName: name, ownerName: CKCurrentUserDefaultName))
            share.publicPermission = .none
            return share
        }
        let id = CloudFamilyStore.identifier
        XCTAssertFalse(CloudFamilyStore.validInvitation(container: id, share: share("ParentStrength-" + UUID().uuidString)))
        let good = share(CloudFamilyStore.zoneName(UUID(), grant: UUID()))
        XCTAssertTrue(CloudFamilyStore.validInvitation(container: id, share: good))
        XCTAssertFalse(CloudFamilyStore.validInvitation(container: "other", share: good))
        XCTAssertFalse(CloudFamilyStore.validInvitation(container: id, share: share("ParentStrength-bad")))
        good.publicPermission = .readOnly
        XCTAssertFalse(CloudFamilyStore.validInvitation(container: id, share: good))
    }

    @MainActor
    func testRecordBindingAndStopPrivacy() throws {
        let person = Person()
        let session = WorkoutSession(person: person)
        session.endedAt = .now
        session.activeSeconds = 320
        session.endReason = .expired
        XCTAssertNil(SessionSummary(session))
        session.endReason = .discomfort
        let row = try XCTUnwrap(SessionSummary(session))
        XCTAssertEqual(row.status, .partial)
        let data = try JSONEncoder().encode(row)
        func record(_ profile: UUID, _ name: UUID, _ type: String = "FamilySession") -> CKRecord {
            let zone = CKRecordZone.ID(zoneName: CloudFamilyStore.zoneName(profile, grant: recipient.grant), ownerName: "A")
            let record = CKRecord(recordType: type, recordID: .init(recordName: name.uuidString, zoneID: zone))
            record["summary"] = data as NSData
            return record
        }
        let valid = record(row.profileID, row.id)
        XCTAssertEqual(CloudFamilyStore.decode(valid), row)
        XCTAssertNil(CloudFamilyStore.decode(record(UUID(), row.id)))
        XCTAssertNil(CloudFamilyStore.decode(record(row.profileID, UUID())))
        XCTAssertNil(CloudFamilyStore.decode(record(row.profileID, row.id, "Other")))
        var old = try XCTUnwrap(JSONSerialization.jsonObject(with: data) as? [String: Any])
        old["difficulty"] = "easy"
        valid["summary"] = try JSONSerialization.data(withJSONObject: old) as NSData
        XCTAssertNil(CloudFamilyStore.decode(valid))
        old.removeValue(forKey: "difficulty")
        old["version"] = 1
        valid["summary"] = try JSONSerialization.data(withJSONObject: old) as NSData
        XCTAssertNil(CloudFamilyStore.decode(valid))
        valid["summary"] = Data([1]) as NSData
        XCTAssertNil(CloudFamilyStore.decode(valid))
    }

    @MainActor
    func testStaleSnapshotAndFailedRead() async throws {
        let mock = MockFamilyStore()
        let service = FamilySharing(store: mock, queue: try Outbox(url: url))
        mock.rows[FamilyProfile(owner: "other", profileID: UUID())] = []
        mock.beforeSnapshot = { service.reset() }
        await service.refresh()
        XCTAssertTrue(service.cache.isEmpty)
        mock.beforeSnapshot = nil
        await service.refresh()
        XCTAssertFalse(service.cache.isEmpty)
        mock.beforeSnapshot = { throw URLError(.notConnectedToInternet) }
        await service.refresh()
        XCTAssertTrue(service.cache.isEmpty)
        XCTAssertNotNil(service.lastError)
    }

    func testJitteredEighteenMinutes() {
        var timer = WorkoutTimer()
        timer.start()
        var elapsed = 0
        let steps = [17, 183, 204, 99, 601, 2333, 262]
        var ticks = 0
        while elapsed < 1_079_999 {
            let step = min(steps[ticks % steps.count], 1_079_999 - elapsed)
            elapsed += step
            timer.advance(by: .milliseconds(step))
            ticks += 1
            let scheduled = timer.intervals.prefix(timer.index + 1).reduce(0) { $0 + $1.seconds * 1000 }
            XCTAssertEqual(timer.state, .running)
            XCTAssertEqual(timer.remaining, .milliseconds(scheduled - elapsed))
        }
        XCTAssertEqual(timer.remaining, .milliseconds(1))
        timer.advance(by: .milliseconds(1))
        XCTAssertEqual(timer.state, .finished)
        XCTAssertEqual(timer.remaining, .zero)
        print("Timer checked at \(ticks + 1) instants")
    }
}

extension FamilyTests {
    @MainActor
    func testRecipientIsolationAcrossRetryAndWithdrawal() async throws {
        let mock = MockFamilyStore()
        let person = Person()
        let session = WorkoutSession(person: person)
        session.activeSeconds = 30
        session.endedAt = .now
        session.endReason = .completed
        let row = try XCTUnwrap(SessionSummary(session))
        let later = Recipient(owner: "A", viewer: "C", grant: UUID())
        XCTAssertNotEqual(CloudFamilyStore.zoneName(row.profileID, grant: recipient.grant),
                          CloudFamilyStore.zoneName(row.profileID, grant: later.grant))
        let box = try Outbox(url: url)
        var change = Publication(profileID: row.profileID, sessionID: row.id, summary: row)
        XCTAssertThrowsError(try box.enqueue(change, account: "A"))
        change.recipient = recipient
        XCTAssertThrowsError(try box.enqueue(change, account: "other"))
        try box.enqueue(change, account: "A")
        try await box.flush(to: mock, account: "A")
        XCTAssertEqual(mock.writes.map(\.recipient), [recipient])
        change.recipient = later
        try box.enqueue(change, account: "A")
        try box.enqueue(Publication(profileID: row.profileID, sessionID: row.id, summary: nil,
                                    recipient: recipient), account: "A")
        try await Outbox(url: url).flush(to: mock, account: "A")
        XCTAssertEqual(mock.writes.map(\.recipient), [recipient, later, recipient])
        XCTAssertEqual(mock.writes.map(\.summary), [row, row, nil])
        let pending = try Outbox(url: url)
        try pending.enqueue(change, account: "A")
        change.recipient = recipient
        try pending.enqueue(change, account: "A")
        try pending.cancel(recipient)
        try await Outbox(url: url).flush(to: mock, account: "A")
        XCTAssertEqual(mock.writes.count, 4)
        XCTAssertEqual(mock.writes.last?.recipient, later)
        change.recipient = nil
        let migrated = try JSONDecoder().decode(Publication.self, from: JSONEncoder().encode(change))
        XCTAssertNil(migrated.summary)
    }
}
