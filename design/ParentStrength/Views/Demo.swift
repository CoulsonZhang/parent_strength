#if DEBUG
import Foundation
import SwiftData
import SwiftUI

/// Debug-only launch options for screenshots and walkthroughs. Uses a temporary in-memory store.
/// Example: -demo workout -demoAt 280 -demoRole mother
/// Family screens: -demo family | familyDetail | familySetup | familyInvite | familyEmpty, with -demoAnswer accepted | declined
/// Elder screens: -demo who | pick | home | settings | consent, with -demoCompanion lan
@MainActor
enum Demo {
    nonisolated static var name: String? { UserDefaults.standard.string(forKey: "demo") }
    nonisolated static var isActive: Bool { name != nil }

    /// Keeps demo progress away from a real unfinished workout.
    nonisolated(unsafe) static let defaults = UserDefaults(suiteName: "ParentStrengthDemo") ?? .standard

    nonisolated static func container() -> ModelContainer? {
        // Every demo starts clean, so an earlier walkthrough never leaks into a screenshot.
        defaults.removePersistentDomain(forName: "ParentStrengthDemo")
        return try? ModelContainer(for: Person.self, WorkoutSession.self, CheckIn.self,
                            configurations: ModelConfiguration(isStoredInMemoryOnly: true, cloudKitDatabase: .none))
    }

    static func open(context: ModelContext, make: (Person.Role) -> WorkoutController,
                     show: (RootView.Screen, WorkoutController?) -> Void) {
        let role = Person.Role(rawValue: UserDefaults.standard.string(forKey: "demoRole") ?? "") ?? .father
        if name != "empty" { seed(context) }
        if name != "who" && name != "empty" { defaults.set(role.rawValue, forKey: "phoneRole") }
        if let companion = UserDefaults.standard.string(forKey: "demoCompanion") { Person.find(role, in: context).characterID = companion }
        switch name {
        case "family", "familyDetail", "familySetup", "familyInvite", "familyEmpty": show(.family, nil)
        case "pick": show(.pick(firstTime: true), nil)
        case "settings": show(.settings, nil)
        case "consent": show(.consent(FamilyFixture.request), nil)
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

    static func family(goTrain: @escaping () -> Void) -> FamilyView {
        let directory = FamilyDirectory(defaults: defaults)
        directory.requester = "张敏"
        let invites = FixtureInviteService()
        switch UserDefaults.standard.string(forKey: "demoAnswer") {
        case "accepted": invites.answer = .accepted(FamilyFixture.mother)
        case "declined": invites.answer = .declined
        default: break
        }
        var draft = directory.newElder()
        draft.name = "王秀兰"
        draft.relation = "妈妈"
        let empty = ["familyEmpty", "familySetup", "familyInvite"].contains(name)
        if !empty && directory.elders.isEmpty { FamilyFixture.elders.forEach(directory.save) }
        let route: FamilyView.Route = switch name {
        case "familyDetail": .detail(FamilyFixture.elders[0].id)
        case "familySetup": .setup(draft)
        case "familyInvite": .invite(draft, Invite(url: URL(string: "https://yinglang.invalid/i/482916")!, code: "482916",
                                                   expires: .now.addingTimeInterval(600)))
        default: .overview
        }
        return FamilyView(goTrain: goTrain, invites: invites, directory: directory, route: route,
                          fixture: { elders in
                              // An invited elder's record appears only after they agree.
                              FamilyFixture.cache.filter { row in elders.contains { $0.profile == row.key } }
                          },
                          heard: FamilyFixture.heard, clock: { FamilyFixture.now })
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
