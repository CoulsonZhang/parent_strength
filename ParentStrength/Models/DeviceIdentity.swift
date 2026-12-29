import Foundation
import SwiftData

/// One installation, one immutable binding. Absence of a row means setup is pending.
@Model
final class DeviceIdentity {
    private(set) var installationID = UUID()
    private(set) var elderID: UUID?

    private init(elderID: UUID?) { self.elderID = elderID }

    enum Destination {
        case setup, viewer, elder(Person)
    }

    @MainActor
    static func resolve(in context: ModelContext) throws -> Destination {
        let devices = try context.fetch(FetchDescriptor<DeviceIdentity>())
        guard devices.count <= 1 else { throw FamilyError.invalidSession }
        let people = try context.fetch(FetchDescriptor<Person>())
        if let device = devices.first {
            guard let id = device.elderID else { return .viewer }
            let matching = people.filter { $0.profileID == id }
            guard matching.count == 1, let person = matching.first,
                  person.roleKey == id.uuidString else { throw FamilyError.invalidSession }
            return .elder(person)
        }
        // An old shared phone cannot tell us who now owns it. Leave both rows intact.
        guard people.count == 1, let person = people.first else { return .setup }
        return try bind(person, in: context)
    }

    @MainActor
    static func bind(_ elder: Person?, in context: ModelContext) throws -> Destination {
        guard try context.fetchCount(FetchDescriptor<DeviceIdentity>()) == 0 else {
            throw FamilyError.invalidSession
        }
        if let elder {
            if elder.modelContext == nil { context.insert(elder) }
            guard elder.modelContext === context else { throw FamilyError.invalidSession }
            elder.migrateKey()
        }
        context.insert(DeviceIdentity(elderID: elder?.profileID))
        do { try context.save() }
        catch { context.rollback(); throw error }
        return elder.map(Destination.elder) ?? .viewer
    }
}
