import SwiftData
import XCTest
@testable import ParentStrength

@MainActor
final class IdentityTests: XCTestCase {
    private var store: ModelContainer!
    private var context: ModelContext { store.mainContext }

    override func setUp() async throws {
        store = try ModelContainer(for: DeviceIdentity.self, Person.self, WorkoutSession.self, CheckIn.self,
                                   configurations: ModelConfiguration(isStoredInMemoryOnly: true, cloudKitDatabase: .none))
    }

    private func old(_ key: String, trained: Bool = true) -> Person {
        let person = Person(legacyKey: key)
        context.insert(person)
        if trained { context.insert(WorkoutSession(person: person)) }
        return person
    }

    private func resolve(_ legacy: DeviceIdentity.Legacy = .init()) throws -> (DeviceIdentity.Role, Person?)? {
        guard case let .phone(role, person) = try DeviceIdentity.resolve(in: context, legacy: legacy) else { return nil }
        return (role, person)
    }

    func testNewPhoneAsksOnceThenStaysBound() throws {
        XCTAssertNil(try resolve())
        let person = Person()
        try DeviceIdentity.bind(.elder, person, in: context)
        let again = try XCTUnwrap(try resolve())
        XCTAssertEqual(again.0, .elder)
        XCTAssertEqual(again.1, person)
        // No second person, and no switching.
        XCTAssertThrowsError(try DeviceIdentity.bind(.elder, Person(), in: context))
        XCTAssertThrowsError(try DeviceIdentity.startTraining(Person(), in: context))
        XCTAssertEqual(try context.fetchCount(FetchDescriptor<Person>()), 1)
    }

    func testFamilyPhoneCanStartTrainingOnceAndStaysAFamilyPhone() throws {
        try DeviceIdentity.bind(.family, nil, in: context)
        XCTAssertNil(try XCTUnwrap(try resolve()).1)
        let person = Person()
        try DeviceIdentity.startTraining(person, in: context)
        let now = try XCTUnwrap(try resolve())
        XCTAssertEqual(now.0, .family)
        XCTAssertEqual(now.1, person)
        XCTAssertThrowsError(try DeviceIdentity.startTraining(Person(), in: context))
    }

    func testAWrongRoleCanBeChangedBothWaysWithoutLosingAnything() throws {
        try DeviceIdentity.bind(.family, nil, in: context)
        XCTAssertThrowsError(try DeviceIdentity.change(to: .elder, in: context), "needs someone to train")
        let person = Person()
        try DeviceIdentity.change(to: .elder, adding: person, in: context)
        XCTAssertEqual(try XCTUnwrap(try resolve()).0, .elder)
        context.insert(WorkoutSession(person: person))
        try DeviceIdentity.change(to: .family, in: context)
        XCTAssertEqual(try XCTUnwrap(try resolve()).0, .family)
        XCTAssertThrowsError(try DeviceIdentity.change(to: .elder, adding: Person(), in: context), "never a second person")
        try DeviceIdentity.change(to: .elder, in: context)
        let now = try XCTUnwrap(try resolve())
        XCTAssertEqual(now.0, .elder)
        XCTAssertEqual(now.1, person)
        XCTAssertEqual(now.1?.sessions?.count, 1)
    }

    func testAnElderPhoneNeedsAPerson() {
        XCTAssertThrowsError(try DeviceIdentity.bind(.elder, nil, in: context))
    }

    func testOldPhonesKeepTheirRecords() throws {
        // The old app made blank rows for both parents.
        _ = old("father", trained: false)
        let mother = old("mother")
        XCTAssertEqual(try XCTUnwrap(try resolve()).1, mother)
        XCTAssertEqual(mother.sessions?.count, 1)
    }

    func testTwoOldHistoriesUseTheOldAnswerOrAsk() throws {
        let father = old("father"), mother = old("mother")
        XCTAssertNil(try resolve())
        XCTAssertEqual([father, mother].map { $0.sessions?.count }, [1, 1])
        XCTAssertEqual(try XCTUnwrap(try resolve(.init(roleKey: "mother"))).1, mother)
        XCTAssertEqual(father.sessions?.count, 1)
    }

    func testOldFamilyPhoneStaysAFamilyPhone() throws {
        let phone = try XCTUnwrap(try resolve(.init(familyPhone: true)))
        XCTAssertEqual(phone.0, .family)
        XCTAssertNil(phone.1)
    }

    func testMissingPersonNeverFallsBackToSomeoneElse() throws {
        let person = Person()
        try DeviceIdentity.bind(.elder, person, in: context)
        context.insert(Person())
        context.delete(person)
        try context.save()
        XCTAssertThrowsError(try resolve())
    }

    func testUnfinishedWorkoutOnlyResumesForItsOwner() throws {
        let mother = old("mother"), father = old("father")
        var progress = WorkoutProgress(role: "mother", timer: WorkoutTimer().snapshot, startedAt: .now, savedAt: .now)
        XCTAssertTrue(progress.belongs(to: mother))
        XCTAssertFalse(progress.belongs(to: father))
        progress.profileID = father.profileID
        XCTAssertFalse(progress.belongs(to: mother))
        XCTAssertTrue(progress.belongs(to: father))
        progress.role = nil
        progress.profileID = nil
        XCTAssertFalse(progress.belongs(to: Person()))
    }
}
