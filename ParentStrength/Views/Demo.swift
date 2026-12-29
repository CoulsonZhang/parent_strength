#if DEBUG
import Foundation
import SwiftData

/// Debug-only launch options for screenshots and walkthroughs. Uses a temporary in-memory store.
/// Example: -demo workout -demoAt 280 -demoRole mother
@MainActor
enum Demo {
    nonisolated static var name: String? { UserDefaults.standard.string(forKey: "demo") }
    nonisolated static var isActive: Bool { name != nil }

    /// Keeps demo progress away from a real unfinished workout.
    static let defaults = UserDefaults(suiteName: "ParentStrengthDemo") ?? .standard

    nonisolated static func container() -> ModelContainer? {
        try? ModelContainer(for: DeviceIdentity.self, Person.self, WorkoutSession.self, CheckIn.self,
                            configurations: ModelConfiguration(isStoredInMemoryOnly: true, cloudKitDatabase: .none))
    }

    static var role: Person.Role { Person.Role(rawValue: UserDefaults.standard.string(forKey: "demoRole") ?? "") ?? .father }

    static let familyFeeds: FamilyCache = {
        var result = FamilyCache()
        for index in 1...2 {
            let person = Person()
            let key = FamilyProfile(owner: "sample-\(index)", profileID: person.profileID!)
            let duration = index * 360
            let row = WorkoutSession(person: person, startedAt: .now.addingTimeInterval(-Double(duration)))
            row.endReason = index == 1 ? .completed : .stopped
            row.activeSeconds = duration
            row.endedAt = .now
            result[key] = [SessionSummary(row)!]
        }
        return result
    }()

    static func open(context: ModelContext, make: (Person.Role) -> WorkoutController,
                     show: (RootView.Screen, WorkoutController?) -> Void) {
        if name != "empty" { seed(context) }
        switch name {
        case "family":
            let sample = WorkoutSession(person: Person.find(role, in: context), startedAt: .now.addingTimeInterval(-600))
            sample.endReason = .completed
            sample.activeSeconds = 600
            sample.endedAt = .now
            context.insert(sample)
            show(.family, nil)
        case "calendar": show(.calendar, nil)
        case "place": show(.place(role), nil)
        case "body": show(.body(role), nil)
        case "unwell": show(.unwell(duringWorkout: false), nil)
        case "workout", "paused":
            let workout = make(role)
            workout.person.screening = .under69
            if UserDefaults.standard.bool(forKey: "demoNoImages") { workout.person.showExerciseImages = false }
            workout.start()
            workout.advance(by: .seconds(UserDefaults.standard.integer(forKey: "demoAt")))
            if name == "paused" { workout.pause() }
            show(.workout, workout)
        case "checkin", "completed":
            let session = WorkoutSession(person: Person.find(role, in: context))
            context.insert(session)
            session.endReason = .completed
            show(name == "checkin" ? .checkIn(session, .full) : .completed(session), nil)
        default: break
        }
    }

    private static func seed(_ context: ModelContext) {
        let calendar = TrainingLog.mondayCalendar
        for (role, days) in [(Person.Role.father, [3, 6, 10, 13, 17]), (.mother, [2, 6, 9, 13])] {
            let person = Person.find(role, in: context)
            for day in days {
                context.insert(WorkoutSession(person: person,
                                              startedAt: calendar.date(byAdding: .day, value: -day, to: .now)!))
            }
        }
    }
}
#endif
