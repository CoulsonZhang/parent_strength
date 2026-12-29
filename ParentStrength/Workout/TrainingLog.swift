import Foundation
import SwiftData

/// Day-based counting shared by the home, completion and calendar screens.
struct TrainingLog {
    private(set) var days: [Person.Role: Set<Date>] = [:]
    let calendar: Calendar

    static var mondayCalendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.locale = Locale(identifier: "zh_CN")
        calendar.firstWeekday = 2
        return calendar
    }

    init(_ sessions: [WorkoutSession], calendar: Calendar = TrainingLog.mondayCalendar) {
        self.calendar = calendar
        for session in sessions {
            guard let role = session.person.flatMap({ Person.Role(rawValue: $0.roleKey) }) else { continue }
            days[role, default: []].insert(calendar.startOfDay(for: session.startedAt))
        }
    }

    func hasRecords(_ role: Person.Role) -> Bool { !(days[role] ?? []).isEmpty }

    func trained(_ role: Person.Role, on date: Date) -> Bool {
        days[role]?.contains(calendar.startOfDay(for: date)) ?? false
    }

    func count(_ role: Person.Role, in unit: Calendar.Component, of date: Date) -> Int {
        guard let range = calendar.dateInterval(of: unit, for: date) else { return 0 }
        return (days[role] ?? []).filter { $0 >= range.start && $0 < range.end }.count
    }
}

extension Person {
    /// The same choice the scaffold made: lowest profile ID wins if sync produced duplicates.
    @MainActor
    static func find(_ role: Role, in context: ModelContext) -> Person {
        let matches = ((try? context.fetch(FetchDescriptor<Person>())) ?? []).filter { $0.roleKey == role.rawValue }
        for person in matches where person.profileID == nil { person.profileID = UUID() }
        if let person = matches.min(by: { ($0.profileID?.uuidString ?? "") < ($1.profileID?.uuidString ?? "") }) {
            return person
        }
        let person = Person(role: role)
        context.insert(person)
        return person
    }
}

/// Where an unfinished workout stopped, kept on this phone only.
struct WorkoutProgress: Codable {
    var role: Person.Role
    var timer: WorkoutTimer.Snapshot
    var sessionID: UUID?
    var startedAt: Date
    var savedAt: Date
    var activeTime: Duration?
    var startTimeZoneID: String?
    var program: SessionProgram?
    var profileID: UUID?

    func matches(_ elder: Person) -> Bool {
        if let profileID { return profileID == elder.profileID }
        return role.rawValue == elder.roleKey || role.rawValue == elder.legacyKey
    }

    static let key = "workoutProgress"
    static let limit: TimeInterval = 30 * 60

    static func load(from defaults: UserDefaults = .standard) -> WorkoutProgress? {
        defaults.data(forKey: key).flatMap { try? JSONDecoder().decode(WorkoutProgress.self, from: $0) }
    }

    func save(to defaults: UserDefaults = .standard) {
        defaults.set(try? JSONEncoder().encode(self), forKey: Self.key)
    }

    static func clear(from defaults: UserDefaults = .standard) { defaults.removeObject(forKey: key) }
}
