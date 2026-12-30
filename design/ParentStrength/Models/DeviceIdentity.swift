import Foundation
import SwiftData

/// Whose phone this is. One row per installation. No row means setup is still pending.
/// The role can be changed later; the person who trains here cannot be swapped for someone else.
@Model
final class DeviceIdentity {
    /// Decides which screen opens first. Either role may train, and either may look at the family.
    enum Role: String, Codable { case elder, family }

    private(set) var installationID = UUID()
    // The engineering store had only elderID. Empty roleKey identifies those rows.
    private var elderID: UUID?
    private var roleKey = ""
    /// The one person who trains on this phone. Nil only for a family member who just looks.
    private(set) var profileID: UUID?
    var role: Role { Role(rawValue: roleKey) ?? .elder }

    private init(role: Role, profileID: UUID?) {
        roleKey = role.rawValue
        self.profileID = profileID
    }

    enum Destination {
        case setup, phone(Role, Person?)
    }

    /// What builds before round 16 remembered in UserDefaults.
    struct Legacy {
        var roleKey = ""
        var familyPhone = false

        init(roleKey: String = "", familyPhone: Bool = false) {
            self.roleKey = roleKey
            self.familyPhone = familyPhone
        }
        init(_ defaults: UserDefaults) {
            roleKey = defaults.string(forKey: "phoneRole") ?? ""
            familyPhone = defaults.bool(forKey: "familyPhone")
        }
    }

    @MainActor
    static func resolve(in context: ModelContext, legacy: Legacy = Legacy()) throws -> Destination {
        let devices = try context.fetch(FetchDescriptor<DeviceIdentity>())
        guard devices.count <= 1 else { throw FamilyError.invalidIdentity }
        let people = try context.fetch(FetchDescriptor<Person>())
        if let device = devices.first {
            if device.roleKey.isEmpty {
                device.profileID = device.elderID
                device.roleKey = (device.elderID == nil ? Role.family : .elder).rawValue
                do { try context.save() } catch { context.rollback(); throw error }
            }
            guard let id = device.profileID else {
                guard device.role == .family else { throw FamilyError.invalidIdentity }
                return .phone(.family, nil)
            }
            // Never fall back to somebody else's record.
            let matches = people.filter { $0.profileID == id }
            guard matches.count == 1 else { throw FamilyError.invalidIdentity }
            return .phone(device.role, matches[0])
        }
        if legacy.familyPhone { return try bind(.family, nil, in: context) }
        // Old builds created blank profiles for both parents, so only a used one says anything.
        let used = people.filter { !($0.sessions ?? []).isEmpty }
        let chosen = people.filter { !legacy.roleKey.isEmpty && $0.roleKey == legacy.roleKey }
            .filter { used.contains($0) || $0.hasChosenCompanion }
        if chosen.count == 1 { return try bind(.elder, chosen[0], in: context) }
        // Two histories and no answer: ask, and leave both untouched rather than guess.
        return used.count == 1 ? try bind(.elder, used[0], in: context) : .setup
    }

    /// Writes the binding. A phone that is already bound is never handed to someone else.
    @discardableResult @MainActor
    static func bind(_ role: Role, _ person: Person?, in context: ModelContext) throws -> Destination {
        guard try context.fetchCount(FetchDescriptor<DeviceIdentity>()) == 0, role == .family || person != nil else {
            throw FamilyError.invalidIdentity
        }
        let id = person.map { adopt($0, in: context) }
        context.insert(DeviceIdentity(role: role, profileID: id))
        do { try context.save() } catch { context.rollback(); throw error }
        return .phone(role, person)
    }

    /// A family member who only looked decides to train too. Allowed once, because then the phone has its person.
    @discardableResult @MainActor
    static func startTraining(_ person: Person, in context: ModelContext) throws -> Destination {
        let devices = try context.fetch(FetchDescriptor<DeviceIdentity>())
        guard devices.count == 1, devices[0].profileID == nil else { throw FamilyError.invalidIdentity }
        devices[0].profileID = adopt(person, in: context)
        do { try context.save() } catch { context.rollback(); throw error }
        return .phone(devices[0].role, person)
    }

    /// A wrong tap at setup is corrected here. Records and sharing choices stay exactly as they were.
    @discardableResult @MainActor
    static func change(to role: Role, adding person: Person? = nil, in context: ModelContext) throws -> Destination {
        let devices = try context.fetch(FetchDescriptor<DeviceIdentity>())
        guard devices.count == 1 else { throw FamilyError.invalidIdentity }
        let device = devices[0]
        if device.profileID == nil, role == .elder {
            guard let person else { throw FamilyError.invalidIdentity }
            device.profileID = adopt(person, in: context)
        } else if person != nil { throw FamilyError.invalidIdentity }
        device.roleKey = role.rawValue
        do { try context.save() } catch { context.rollback(); throw error }
        return try resolve(in: context)
    }

    @MainActor
    private static func adopt(_ person: Person, in context: ModelContext) -> UUID {
        if person.modelContext == nil { context.insert(person) }
        let id = person.profileID ?? UUID()
        person.profileID = id
        return id
    }
}
