import Foundation
import SwiftData

/// Day-based counting for one person, shared by the home, completion and calendar screens.
struct TrainingLog {
    let days: Set<Date>
    let calendar: Calendar

    static var mondayCalendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.locale = Locale(identifier: "zh_CN")
        calendar.firstWeekday = 2
        return calendar
    }

    init(_ sessions: [WorkoutSession], calendar: Calendar = TrainingLog.mondayCalendar) {
        self.calendar = calendar
        days = Set(sessions.map { calendar.startOfDay(for: $0.startedAt) })
    }

    init(_ person: Person, calendar: Calendar = TrainingLog.mondayCalendar) {
        self.init(person.sessions ?? [], calendar: calendar)
    }

    func trained(on date: Date) -> Bool { days.contains(calendar.startOfDay(for: date)) }

    func count(in unit: Calendar.Component, of date: Date) -> Int {
        guard let range = calendar.dateInterval(of: unit, for: date) else { return 0 }
        return days.filter { $0 >= range.start && $0 < range.end }.count
    }
}

/// Where an unfinished workout stopped, kept on this phone only.
struct WorkoutProgress: Codable {
    /// Only set by builds before round 16, some of which saved no profile ID.
    var role: String?
    var timer: WorkoutTimer.Snapshot
    var sessionID: UUID?
    var startedAt: Date
    var savedAt: Date
    var activeTime: Duration?
    var startTimeZoneID: String?
    var program: SessionProgram?
    var profileID: UUID?

    func belongs(to person: Person) -> Bool {
        if let profileID { return profileID == person.profileID }
        return role != nil && role == person.roleKey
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
