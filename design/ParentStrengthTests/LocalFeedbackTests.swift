import XCTest
@testable import ParentStrength

final class LocalFeedbackTests: XCTestCase {
    let a = UUID(), b = UUID()
    var log = LocalFeedback()
    func testOptional() { XCTAssertTrue(log.entries.isEmpty) }
    func testScopes() {
        log.set(.like, session: a, move: nil)
        log.set(.hard, session: a, move: "row")
        XCTAssertEqual(log.entries.map(\.rating), [.like, .hard])
    }
    func testCorrectionAndRepeat() {
        for r in [LocalFeedback.Rating.easy,.easy,.hard] { log.set(r, session: a, move: "row") }
        XCTAssertEqual(log.entries.map(\.rating), [.hard])
    }
    func testRemoval() {
        log.set(.pain, session: a, move: "row")
        log.set(.like, session: a, move: "push")
        log.set(nil, session: a, move: "row")
        XCTAssertEqual(log.entries.map(\.rating), [.like])
    }
    func testNewestAndFiltered() {
        log.set(.pain, session: a, move: nil, now: .distantFuture)
        log.set(.hard, session: b, move: nil, now: .distantPast)
        XCTAssertEqual(log.history(for: [b,a]).map(\.rating), [.pain,.hard])
        XCTAssertEqual(log.history(for: [b]).map(\.rating), [.hard])
    }
    func testTotals() {
        log.set(.easy, session: a, move: "row")
        log.set(.easy, session: b, move: "row")
        log.set(.hard, session: b, move: nil)
        XCTAssertEqual(LocalFeedback.counts(log.entries), [.easy:2,.hard:1])
    }
    func testMinimalPainPayload() throws {
        log.set(.pain, session: a, move: nil)
        let obj = try JSONSerialization.jsonObject(with: JSONEncoder().encode(log)) as! [String:[[String:Any]]]
        XCTAssertEqual(Set(obj["entries"]![0].keys), ["session","rating","date"])
    }
    func testOfflineReopenAndIsolation() throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: root) }
        let file = FeedbackFile(profile: a, root: root)
        let saved = try file.update(.pain, session: b, move: "row")
        XCTAssertEqual(try FeedbackFile(profile: a, root: root).read(), saved)
        XCTAssertTrue(try FeedbackFile(profile: b, root: root).read().entries.isEmpty)
        XCTAssertTrue(try file.update(nil, session: b, move: "row").entries.isEmpty)
    }
    func testUnreadableLedgerPreserved() throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: root) }
        let file = FeedbackFile(profile: a, root: root)
        _ = try file.update(.hard, session: b, move: nil)
        let url = root.appendingPathComponent("LocalFeedback/" + a.uuidString + ".json")
        let damaged = Data("invalid".utf8)
        try damaged.write(to: url)
        XCTAssertThrowsError(try file.update(.like, session: b, move: nil))
        XCTAssertEqual(try Data(contentsOf: url), damaged)
    }
}
