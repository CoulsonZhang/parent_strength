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
    func testDamagedLedgerIsSetAsideAndLaterAnswersSave() throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: root) }
        let folder = root.appendingPathComponent("LocalFeedback")
        let file = FeedbackFile(profile: a, root: root), other = FeedbackFile(profile: b, root: root)
        _ = try file.update(.hard, session: b, move: nil)
        let healthy = try other.update(.easy, session: b, move: nil)
        let url = folder.appendingPathComponent(a.uuidString + ".json")
        var expected = Set<Data>()
        for bytes in [Data("invalid".utf8), Data("{\"entries\":[{\"move\":7".utf8), Data()] {
            try bytes.write(to: url)
            expected.insert(bytes)
            XCTAssertThrowsError(try file.read())
            XCTAssertEqual(try Data(contentsOf: url), bytes) // Reading alone changes nothing.
            XCTAssertEqual(try file.update(.like, session: b, move: nil).entries.map(\.rating), [.like])
            XCTAssertEqual(try file.update(.pain, session: b, move: "row").entries.map(\.rating), [.like, .pain])
            XCTAssertEqual(try file.read().entries.map(\.rating), [.like, .pain])
        }
        let aside = try FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil)
            .filter { $0.lastPathComponent.hasPrefix(a.uuidString + ".json.damaged-") }
        XCTAssertEqual(aside.count, 3)
        XCTAssertEqual(Set(try aside.map { try Data(contentsOf: $0) }), expected)
        XCTAssertEqual(try other.read(), healthy)
    }
    /// A file that cannot be opened may be healthy, for example on a locked phone. It must stay where it is.
    func testUnopenableLedgerIsNotSetAside() throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        let folder = root.appendingPathComponent("LocalFeedback"), url = folder.appendingPathComponent(a.uuidString + ".json")
        let fm = FileManager.default
        defer { try? fm.removeItem(at: root) }
        let file = FeedbackFile(profile: a, root: root)
        let saved = try file.update(.hard, session: b, move: nil)
        try fm.setAttributes([.posixPermissions: 0], ofItemAtPath: url.path)
        XCTAssertThrowsError(try file.update(.like, session: b, move: nil))
        XCTAssertEqual(try fm.contentsOfDirectory(atPath: folder.path), [url.lastPathComponent])
        try fm.setAttributes([.posixPermissions: 0o600], ofItemAtPath: url.path)
        XCTAssertEqual(try file.read(), saved)
    }
}
