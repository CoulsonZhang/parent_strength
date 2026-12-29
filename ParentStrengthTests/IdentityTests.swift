import CloudKit
import SwiftData
import XCTest
@testable import ParentStrength

@MainActor
final class IdentityTests: XCTestCase {
    private func database() throws -> ModelContainer {
        try ModelContainer(for: DeviceIdentity.self, Person.self, WorkoutSession.self, CheckIn.self,
                           configurations: ModelConfiguration(isStoredInMemoryOnly: true, cloudKitDatabase: .none))
    }

    func testSilentHost() {
        XCTAssertTrue(WorkoutSpeech.muted)
    }

    func testBindingSurvivesReloadAndRejectsReplacement() throws {
        let db = try database()
        let context = db.mainContext
        guard case .setup = try DeviceIdentity.resolve(in: context) else { return XCTFail() }
        let person = Person()
        person.addressForm = "小林"
        person.characterID = "tree"
        _ = try DeviceIdentity.bind(person, in: context)
        let device = try XCTUnwrap(context.fetch(FetchDescriptor<DeviceIdentity>()).first)
        let next = ModelContext(db)
        guard case .elder(let restored) = try DeviceIdentity.resolve(in: next) else { return XCTFail() }
        XCTAssertEqual(restored.addressForm, "小林")
        XCTAssertEqual(restored.characterID, "tree")
        XCTAssertEqual(restored.roleKey, person.profileID?.uuidString)
        XCTAssertEqual(device.installationID, try next.fetch(FetchDescriptor<DeviceIdentity>()).first?.installationID)
        XCTAssertThrowsError(try DeviceIdentity.bind(Person(), in: next))
        XCTAssertThrowsError(try DeviceIdentity.bind(nil, in: next))
        next.delete(restored)
        try next.save()
        XCTAssertThrowsError(try DeviceIdentity.resolve(in: next))
    }

    func testAmbiguousHistoryNeverMergedOrAssignedToNewOwner() throws {
        let db = try database()
        let context = db.mainContext
        for role in [Person.Role.father, .mother] {
            context.insert(WorkoutSession(person: Person(role: role)))
        }
        try context.save()
        guard case .setup = try DeviceIdentity.resolve(in: context) else { return XCTFail() }
        let person = Person()
        _ = try DeviceIdentity.bind(person, in: context)
        let rows = try context.fetch(FetchDescriptor<WorkoutSession>())
        XCTAssertEqual(Set(rows.compactMap { $0.person?.roleKey }), ["father", "mother"])
        XCTAssertFalse(TrainingLog(rows).hasRecords(try XCTUnwrap(Person.Role(rawValue: person.roleKey))))
        XCTAssertTrue((person.sessions ?? []).isEmpty)
    }

    func testMotherMigrationAndOldProgress() throws {
        let db = try database()
        let person = Person(role: .mother)
        person.screening = .under69
        let original = person.profileID
        db.mainContext.insert(person)
        try db.mainContext.save()
        guard case .elder(let elder) = try DeviceIdentity.resolve(in: db.mainContext) else { return XCTFail() }
        XCTAssertEqual(elder.profileID, original)
        XCTAssertEqual(elder.screening, .under69)
        let old = try JSONDecoder().decode(Person.Role.self, from: Data("\"mother\"".utf8))
        var progress = WorkoutProgress(role: old, timer: WorkoutTimer().snapshot, startedAt: .now, savedAt: .now)
        XCTAssertTrue(progress.matches(elder))
        progress.role = .father
        XCTAssertFalse(progress.matches(elder))
        progress.role = old
        progress.profileID = UUID()
        XCTAssertFalse(progress.matches(elder))
    }

    func testViewerAndMutualCircle() throws {
        let db = try database()
        _ = try DeviceIdentity.bind(nil, in: db.mainContext)
        guard case .viewer = try DeviceIdentity.resolve(in: ModelContext(db)) else { return XCTFail() }
        XCTAssertEqual(try db.mainContext.fetchCount(FetchDescriptor<Person>()), 0)
        let first = Person(), second = Person()
        let session = WorkoutSession(person: first)
        session.endReason = .completed
        session.activeSeconds = 60
        session.endedAt = .now
        let row = try XCTUnwrap(SessionSummary(session))
        let a = FamilyProfile(owner: "A", profileID: row.profileID)
        let b = FamilyProfile(owner: "B", profileID: try XCTUnwrap(second.profileID))
        let viewer = FamilyCircle(local: nil, accepted: [a: [row], b: [row]])
        XCTAssertEqual(viewer.feeds.count, 2)
        XCTAssertEqual(viewer.feeds[b], [])
        XCTAssertFalse(viewer.canPublish(session))
        let participant = FamilyCircle(local: first, accepted: [b: []])
        XCTAssertTrue(participant.canPublish(session))
        XCTAssertEqual(participant.feeds[b], [])
        let peer = FamilyCircle(local: second, accepted: [a: [row]])
        XCTAssertFalse(peer.canPublish(session))
        XCTAssertEqual(peer.feeds[a], [row])
        XCTAssertTrue(FamilyCircle(local: second, accepted: [:]).feeds.isEmpty)
    }

    func testUnissuedOrWrongProfileTokenRejected() {
        let id = UUID()
        let share = CKShare(recordZoneID: .init(zoneName: "ParentStrength-" + id.uuidString,
                                                ownerName: CKCurrentUserDefaultName))
        share.publicPermission = .none
        XCTAssertNil(PairingToken(share: share, elderID: UUID()))
        XCTAssertNil(PairingToken(share: share, elderID: id))
    }
}
