import XCTest
import SwiftData
@testable import ParentStrength

final class FeedbackLifecycleTests: XCTestCase {
    private let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    private let profile = UUID(), a = UUID(), b = UUID()
    private var file: FeedbackFile { FeedbackFile(profile: profile, root: root) }
    private var url: URL { root.appendingPathComponent("LocalFeedback/" + profile.uuidString + ".json") }
    override func tearDown() { try? FileManager.default.removeItem(at: root) }

    private func setAside() throws -> [URL] {
        try FileManager.default.contentsOfDirectory(at: url.deletingLastPathComponent(), includingPropertiesForKeys: nil)
            .filter { $0.lastPathComponent.hasPrefix(profile.uuidString + ".json.damaged-") }
    }
    /// The answer is saved in a new file, and the damaged bytes are kept beside it.
    private func assertNextAnswerSetsAside(_ bytes: Data, line: UInt = #line) throws {
        XCTAssertEqual(try file.update(.like, session: b, move: nil).entries.map(\.rating), [.like], line: line)
        XCTAssertEqual(try file.read().entries.map(\.rating), [.like], line: line)
        XCTAssertTrue(try setAside().contains { try Data(contentsOf: $0) == bytes }, line: line)
    }

    @MainActor func testSetAsideFileGoesWithItsPerson() async throws {
        let (db, p, _) = try fixture()
        try Data("invalid".utf8).write(to: url)
        _ = try file.update(.like, session: b, move: nil)
        FeedbackLifecycle.reconcile(db, root: root)
        XCTAssertEqual(try setAside().count, 1)
        db.mainContext.delete(p)
        try db.mainContext.save()
        FeedbackLifecycle.reconcile(db, root: root)
        XCTAssertTrue(try setAside().isEmpty)
        XCTAssertFalse(FileManager.default.fileExists(atPath: url.path))
    }

    @MainActor private func fixture() throws -> (ModelContainer, Person, WorkoutSession) {
        let db = try ModelContainer(for: Person.self, WorkoutSession.self, CheckIn.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true, cloudKitDatabase: .none))
        let p = Person()
        p.profileID = profile
        db.mainContext.insert(p)
        let first = WorkoutSession(person: p), second = WorkoutSession(person: p)
        first.sessionID = a
        second.sessionID = b
        db.mainContext.insert(first)
        db.mainContext.insert(second)
        try db.mainContext.save()
        _ = try file.update(.pain, session: a, move: nil)
        _ = try file.update(.like, session: a, move: "push")
        _ = try file.update(.easy, session: b, move: nil)
        return (db, p, first)
    }

    @MainActor func testCommittedProfileDelete() async throws {
        let (db, p, _) = try fixture()
        let other = Person()
        db.mainContext.insert(other)
        let kept = WorkoutSession(person: other)
        kept.sessionID = b
        db.mainContext.insert(kept)
        let sibling = FeedbackFile(profile: try XCTUnwrap(other.profileID), root: root)
        _ = try sibling.update(.like, session: b, move: nil)
        let watch = FeedbackLifecycle.observe(db, root: root)
        defer { watch.cancel() }
        db.mainContext.delete(p)
        try db.mainContext.save()
        for _ in 0..<100 where FileManager.default.fileExists(atPath: url.path) {
            try await Task.sleep(for: .milliseconds(10))
        }
        XCTAssertFalse(FileManager.default.fileExists(atPath: url.path))
        XCTAssertEqual(try sibling.read().entries.map(\.rating), [.like])
    }

    @MainActor func testCommittedSessionDeletePrunesAllScopes() async throws {
        let (db, _, first) = try fixture()
        let watch = FeedbackLifecycle.observe(db, root: root)
        defer { watch.cancel() }
        db.mainContext.delete(first)
        try db.mainContext.save()
        for _ in 0..<100 where try file.read().entries.count != 1 {
            try await Task.sleep(for: .milliseconds(10))
        }
        XCTAssertEqual(try file.read().entries.map(\.session), [b])
    }

    @MainActor func testRollbackAndLaunchRetry() async throws {
        let (db, _, first) = try fixture()
        db.mainContext.delete(first)
        db.mainContext.rollback()
        FeedbackLifecycle.reconcile(db, root: root)
        XCTAssertEqual(try file.read().entries.count, 3)
        let row = try XCTUnwrap(db.mainContext.fetch(FetchDescriptor<WorkoutSession>()).first { $0.sessionID == a })
        db.mainContext.delete(row)
        try db.mainContext.save()
        FeedbackLifecycle.reconcile(db, root: root)
        XCTAssertEqual(try file.read().entries.map(\.session), [b])
    }

    func testCapacityOldestFirstAndStableTies() throws {
        _ = try file.update(.like, session: a, move: nil)
        var log = LocalFeedback()
        for i in 0..<LocalFeedback.capacity {
            log.set(.like, session: a, move: String(i), now: Date(timeIntervalSince1970: i == 3 ? 0 : 1))
        }
        try JSONEncoder().encode(log).write(to: url)
        _ = try file.update(.easy, session: b, move: nil)
        _ = try file.update(.like, session: b, move: "push")
        let rows = try file.read().entries
        XCTAssertEqual(rows.count, LocalFeedback.capacity)
        XCTAssertEqual(rows.first?.move, "1")
        XCTAssertFalse(rows.contains { $0.move == "3" || $0.move == "0" })
        XCTAssertEqual(rows.last?.move, "push")
    }

    @MainActor func testCorruptReadUpdateAndSweepPreserveBytes() async throws {
        let (db, _, _) = try fixture()
        let row = try XCTUnwrap(file.read().entries.first)
        for bytes in [Data("{".utf8), try JSONEncoder().encode(LocalFeedback(entries: [row, row]))] {
            try bytes.write(to: url)
            XCTAssertThrowsError(try file.read())
            FeedbackLifecycle.reconcile(db, root: root)
            XCTAssertEqual(try Data(contentsOf: url), bytes)
            try assertNextAnswerSetsAside(bytes)
        }
    }

    @MainActor func testBrokenFeedbackCannotBlockWorkoutSave() async throws {
        let (db, p, first) = try fixture()
        let watch = FeedbackLifecycle.observe(db, root: root)
        defer { watch.cancel() }
        let bad = Data("invalid".utf8)
        try bad.write(to: url)
        db.mainContext.delete(first)
        let workout = WorkoutSession(person: p)
        workout.endedAt = .now
        db.mainContext.insert(workout)
        try db.mainContext.save()
        await Task.yield()
        XCTAssertEqual(try Data(contentsOf: url), bad)
        try assertNextAnswerSetsAside(bad)
        let reopened = ModelContext(db)
        XCTAssertTrue(try reopened.fetch(FetchDescriptor<WorkoutSession>()).contains {
            $0.sessionID == workout.sessionID && $0.endedAt != nil
        })
    }
}

extension FeedbackLifecycleTests {
    private func fill(_ date: Date) throws {
        _ = try file.update(.like, session: a, move: nil)
        var ledger = LocalFeedback()
        for i in 0..<LocalFeedback.capacity {
            ledger.set(.like, session: UUID(), move: nil, now: date.addingTimeInterval(Double(i)))
        }
        try JSONEncoder().encode(ledger).write(to: url)
    }

    func testClockReversalCannotDropAcknowledgedAnswer() throws {
        try fill(.distantFuture)
        let previous = try file.read()
        let result = try file.update(.pain, session: b, move: nil)
        let disk = try file.read()
        XCTAssertEqual(disk.entries.count, LocalFeedback.capacity)
        XCTAssertEqual(disk.history(for: [b]).first?.rating, .pain)
        XCTAssertFalse(disk.entries.contains(previous.entries[0]))
        XCTAssertTrue(result == disk)
    }

    func testFullSheetDoesNotOfferEvictedAnswer() throws {
        try fill(.distantPast)
        let result = try file.update(.easy, session: b, move: "push")
        XCTAssertEqual(result.entries.count, LocalFeedback.capacity)
        XCTAssertTrue(try file.read() == result)
    }

    @MainActor func testDamagedMoveKeyCannotBecomeWholeWorkout() async throws {
        let (db, _, _) = try fixture()
        _ = try file.update(nil, session: a, move: nil)
        let text = try String(contentsOf: url, encoding: .utf8)
        let damaged = Data(text.replacingOccurrences(of: "\"move\"", with: "\"moue\"").utf8)
        XCTAssertNotEqual(damaged, Data(text.utf8))
        try damaged.write(to: url)
        XCTAssertThrowsError(try file.read())
        FeedbackLifecycle.reconcile(db, root: root)
        XCTAssertEqual(try Data(contentsOf: url), damaged)
        try assertNextAnswerSetsAside(damaged)
    }

    @MainActor func testQueuedSweepWithPendingProfileDeleteThenRollback() async throws {
        let (db, p, first) = try fixture()
        let watch = FeedbackLifecycle.observe(db, root: root)
        defer { watch.cancel() }
        db.mainContext.autosaveEnabled = false
        db.mainContext.delete(first)
        try db.mainContext.save()
        db.mainContext.delete(p)
        for _ in 0..<100 where try file.read().entries.count != 1 {
            try await Task.sleep(for: .milliseconds(10))
        }
        db.mainContext.rollback()
        XCTAssertEqual(try file.read().entries.map(\.session), [b])
    }
}

extension FeedbackLifecycleTests {
    @MainActor func testUnknownEnvelopeAndNullScopePreserveBytes() async throws {
        let (db, _, _) = try fixture()
        _ = try file.update(nil, session: a, move: nil)
        let text = try String(contentsOf: url, encoding: .utf8)
        for value in [text.replacingOccurrences(of: "\"entries\":", with: "\"extra\":0,\"entries\":"),
                      text.replacingOccurrences(of: "\"push\"", with: "null")] {
            let bytes = Data(value.utf8)
            XCTAssertNotEqual(bytes, Data(text.utf8))
            try bytes.write(to: url)
            FeedbackLifecycle.reconcile(db, root: root)
            XCTAssertEqual(try Data(contentsOf: url), bytes)
            try assertNextAnswerSetsAside(bytes)
        }
    }

    func testOversizedCorrectionAfterClockReversal() throws {
        try fill(.distantFuture)
        var ledger = try file.read()
        ledger.set(.hard, session: b, move: nil, now: .distantFuture)
        try JSONEncoder().encode(["entries": ledger.entries]).write(to: url)
        let result = try file.update(.easy, session: b, move: nil)
        XCTAssertEqual(result.entries.count, LocalFeedback.capacity)
        XCTAssertEqual(result.history(for: [b]).map(\.rating), [.easy])
        XCTAssertTrue(try file.read() == result)
    }
}
