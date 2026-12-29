#if DEBUG
import Foundation
import SwiftData
import SwiftUI

/// Debug-only launch options for screenshots and walkthroughs. Uses a temporary in-memory store and makes no sound.
/// First launch: -demo setup. The pairing code is 482916.
/// Elder phone: -demo home | settings | sharing | join | consent | elderFamily | age | doctor | calendar | workout -demoAt 280 ...
/// Family phone: -demo family | familyDetail | familySetup | familyInvite | familyEmpty | familyTrains, with -demoAnswer accepted | declined
/// Also: -demoCompanion lan, -demoAddress 王老师
@MainActor
enum Demo {
    nonisolated static var name: String? { UserDefaults.standard.string(forKey: "demo") }
    nonisolated static var isActive: Bool { name != nil }
    private static func option(_ key: String) -> String? { UserDefaults.standard.string(forKey: key) }

    /// Keeps demo progress away from a real unfinished workout.
    nonisolated(unsafe) static let defaults = UserDefaults(suiteName: "ParentStrengthDemo") ?? .standard

    nonisolated static func container() -> ModelContainer? {
        // Every demo starts clean, so an earlier walkthrough never leaks into a screenshot.
        defaults.removePersistentDomain(forName: "ParentStrengthDemo")
        return try? ModelContainer(for: DeviceIdentity.self, Person.self, WorkoutSession.self, CheckIn.self,
                            configurations: ModelConfiguration(isStoredInMemoryOnly: true, cloudKitDatabase: .none))
    }

    static var setupStep: SetupView.Step { name == "pick" ? .pick : name == "address" ? .address : .who }

    /// Binds the sample phone through the same path as a real one.
    static func phone(context: ModelContext, directory: FamilyDirectory) -> DeviceIdentity.Destination {
        if ["setup", "pick", "address"].contains(name) { return .setup }
        let person = Person()
        person.characterID = option("demoCompanion") ?? "lan"
        person.addressForm = option("demoAddress") ?? ""
        let destination: DeviceIdentity.Destination?
        if name?.hasPrefix("family") == true {
            directory.requester = "张敏"
            if !["familyEmpty", "familySetup", "familyInvite"].contains(name) { FamilyFixture.family.forEach(directory.save) }
            destination = try? DeviceIdentity.bind(.family, name == "familyTrains" ? person : nil, in: context)
        } else {
            if !["empty", "join", "consent"].contains(name) {
                try? directory.join(FamilyFixture.request)
                FamilyFixture.elderView.forEach(directory.save)
                if let id = person.profileID { ConsentLog().record(.granted, for: FamilyFixture.request.audience, profile: id) }
            }
            destination = try? DeviceIdentity.bind(.elder, person, in: context)
        }
        if name != "empty" { seed(person, context) }
        return destination ?? .setup
    }

    static let source: FamilySource = {
        let invites = FixtureInviteService()
        switch option("demoAnswer") {
        case "accepted": invites.answer = .accepted(FamilyFixture.mother)
        case "declined": invites.answer = .declined
        default: break
        }
        let calendar = FamilyFixture.calendar
        let shift = calendar.dateComponents([.day], from: calendar.startOfDay(for: FamilyFixture.now), to: calendar.startOfDay(for: .now)).day ?? 0
        let cache = FamilyFixture.cache(shiftedBy: shift)
        // A member's record appears only after they are connected.
        return FamilySource(invites: invites, fixture: { members in cache.filter { row in members.contains { $0.profile == row.key } } },
                            heard: FamilyFixture.heard(shiftedBy: shift))
    }()

    static var familyRoute: FamilyView.Route {
        var draft = FamilyMember(name: "王秀兰", relation: "妈妈")
        draft.id = FamilyFixture.mother.profileID
        return switch name {
        case "familyDetail": .detail(FamilyFixture.family[0].id)
        case "familySetup": .setup(draft)
        case "familyInvite": .invite(draft, Invite(url: URL(string: "https://yinglang.invalid/i/482916")!, code: "482916",
                                                   expires: .now.addingTimeInterval(600)))
        default: .overview
        }
    }

    static func open(person: Person, context: ModelContext, make: () -> WorkoutController,
                     show: (RootView.Screen, WorkoutController?) -> Void) {
        switch name {
        case "settings": show(.settings, nil)
        case "sharing": show(.sharing, nil)
        case "join": show(.join, nil)
        case "consent": show(.consent(FamilyFixture.request), nil)
        case "elderFamily": show(.family, nil)
        case "age": show(.age(fromSettings: false), nil)
        case "doctor": show(.doctor, nil)
        case "calendar": show(.calendar, nil)
        case "place": show(.place, nil)
        case "body": show(.body, nil)
        case "unwell": show(.unwell(duringWorkout: false), nil)
        case "workout", "paused":
            person.screening = .under69
            if UserDefaults.standard.bool(forKey: "demoNoImages") { person.showExerciseImages = false }
            let workout = make()
            workout.start()
            workout.advance(by: .seconds(UserDefaults.standard.integer(forKey: "demoAt")))
            if name == "paused" { workout.pause() }
            show(.workout, workout)
        case "checkin", "completed":
            let session = WorkoutSession(person: person)
            context.insert(session)
            session.endReason = .completed
            show(name == "checkin" ? .checkIn(session, .full) : .completed(session), nil)
        default: break
        }
    }

    private static func seed(_ person: Person, _ context: ModelContext) {
        for day in [3, 6, 10, 13, 17] {
            let start = TrainingLog.mondayCalendar.date(byAdding: .day, value: -day, to: .now)!
            let session = WorkoutSession(person: person, startedAt: start)
            context.insert(session)
            session.endedAt = start.addingTimeInterval(1080)
            session.activeSeconds = 1080
            session.endReason = .completed
        }
    }
}
#endif
