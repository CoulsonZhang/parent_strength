import SwiftData
import XCTest
@testable import ParentStrength

// Frozen copy of the original on-disk schema.
private enum RoundOne {

    @Model
    final class Person {
        enum Role: String, Codable { case father, mother }
        @Attribute(.unique) private(set) var roleKey: String
        @Relationship(deleteRule: .cascade, inverse: \WorkoutSession.person)
        var sessions: [WorkoutSession] = []

        init(role: Role) { roleKey = role.rawValue }
    }

    @Model
    final class WorkoutSession {
        var person: Person?
        var startedAt: Date
        var endedAt: Date?
        var skippedCount: Int = 0
        @Relationship(deleteRule: .cascade, inverse: \CheckIn.session)
        var checkIn: CheckIn?

        init(person: Person, startedAt: Date = .now) {
            self.person = person
            self.startedAt = startedAt
        }
    }

    @Model
    final class CheckIn {
        enum Difficulty: String, Codable { case easy, moderate, challenging, tooHard }
        enum Discomfort: String, Codable { case none, knee, lowerBack, shoulder, dizziness, other }
        enum Completion: String, Codable { case full, partial, stopped }

        var session: WorkoutSession?
        var difficulty: Difficulty
        var discomfort: Discomfort
        var completion: Completion

        init(difficulty: Difficulty, discomfort: Discomfort, completion: Completion) {
            self.difficulty = difficulty
            self.discomfort = discomfort
            self.completion = completion
        }
    }
}

final class MigrationTests: XCTestCase {
    @MainActor
    func testProfilePreferences() throws {
        let db = try ModelContainer(for: Person.self, WorkoutSession.self, CheckIn.self,
                                    configurations: ModelConfiguration(isStoredInMemoryOnly: true, cloudKitDatabase: .none))
        let person = Person()
        XCTAssertEqual(person.characterID, "default")
        person.addressForm = "  "
        XCTAssertEqual(person.addressPrefix, "")
        person.addressForm = "Alex"
        person.characterID = "oak"
        db.mainContext.insert(person)
        try db.mainContext.save()
        let context = ModelContext(db)
        let saved = try XCTUnwrap(context.fetch(FetchDescriptor<Person>()).first)
        XCTAssertEqual(saved.characterID, "oak")
        XCTAssertEqual(saved.addressForm, "Alex")
        let key = CloudFamilyStore.characterRecordID(try XCTUnwrap(saved.profileID))
        XCTAssertNil(CloudFamilyStore.profile(in: key.zoneID))
    }

    @MainActor
    func testUpgrade() throws {
        let url = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: url) }
        let config = ModelConfiguration(url: url.appending(path: "default.store"), cloudKitDatabase: .none)
        do {
            let original = try ModelContainer(for: RoundOne.Person.self, RoundOne.WorkoutSession.self,
                                              RoundOne.CheckIn.self, configurations: config)
            let session = RoundOne.WorkoutSession(person: RoundOne.Person(role: .father))
            original.mainContext.insert(session)
            session.checkIn = RoundOne.CheckIn(difficulty: .moderate, discomfort: .knee, completion: .partial)
            try original.mainContext.save()
        }
        let upgraded = try ModelContainer(for: DeviceIdentity.self, Person.self, WorkoutSession.self, CheckIn.self, configurations: config)
        let person = try XCTUnwrap(upgraded.mainContext.fetch(FetchDescriptor<Person>()).first)
        XCTAssertEqual(person.roleKey, "father")
        XCTAssertEqual(person.characterID, "default")
        XCTAssertEqual(person.addressForm, "")
        XCTAssertTrue(person.showExerciseImages)
        let session = try XCTUnwrap(person.sessions?.first)
        XCTAssertNil(session.program)
        XCTAssertTrue(session.skippedExercises.isEmpty)
        XCTAssertEqual(session.checkIn?.discomforts, [.knee])
        XCTAssertEqual(session.checkIn?.difficulty, .moderate)
        XCTAssertEqual(session.checkIn?.completion, .partial)
        guard case .elder(let elder) = try DeviceIdentity.resolve(in: upgraded.mainContext) else { return XCTFail() }
        XCTAssertEqual(elder.roleKey, elder.profileID?.uuidString)
        XCTAssertEqual(elder.sessions?.first?.checkIn?.discomforts, [.knee])
        XCTAssertEqual(elder.legacyKey, "father")
    }
}
