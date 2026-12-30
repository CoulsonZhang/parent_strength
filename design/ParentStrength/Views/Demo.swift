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
    nonisolated static var reference: Bool { isActive && UserDefaults.standard.bool(forKey:"referenceFrame") }
    static var referenceDay: Date { FamilyFixture.date(2026,12,29,9,41) }
    nonisolated static var name: String? { step?.demo ?? UserDefaults.standard.string(forKey: "demo") }
    nonisolated static var isActive: Bool { name != nil }
    private static func option(_ key: String) -> String? { step?.options[key] ?? UserDefaults.standard.string(forKey: key) }

    /// Set while DesignTour walks the screens.
    nonisolated(unsafe) static var step: DesignTour.Step?
    nonisolated static var touring: Bool { step != nil }
    /// The mockups are set on this morning, so every demo is too.
    nonisolated static let now: Date? = isLaunched ? TrainingLog.mondayCalendar.date(from: DateComponents(year: 2026, month: 12, day: 29, hour: 9, minute: 41)) : nil
    private nonisolated static var isLaunched: Bool { UserDefaults.standard.string(forKey: "demo") != nil }
    private static var clock: Date { now ?? .now }
    /// The current page's own button handler, so the tour presses real buttons.
    private(set) static var press: ((String) -> Void)?
    static func register(_ tap: @escaping (String) -> Void) { if touring { press = tap } }

    /// Keeps demo progress away from a real unfinished workout.
    nonisolated(unsafe) static let defaults = UserDefaults(suiteName: "ParentStrengthDemo") ?? .standard

    nonisolated static func container() -> ModelContainer? {
        // Every demo starts clean, so an earlier walkthrough never leaks into a screenshot.
        defaults.removePersistentDomain(forName: "ParentStrengthDemo")
        return try? ModelContainer(for: DeviceIdentity.self, Person.self, WorkoutSession.self, CheckIn.self,
                            configurations: ModelConfiguration(isStoredInMemoryOnly: true, cloudKitDatabase: .none))
    }

    static var setupStep: SetupView.Step { name == "volume" ? .volume : name == "pick" ? .pick : name == "address" ? .address : name == "identity" ? .who : .welcome }

    /// Binds the sample phone through the same path as a real one.
    static func phone(context: ModelContext, directory: FamilyDirectory) -> DeviceIdentity.Destination {
        if ["setup", "volume", "identity", "pick", "address"].contains(name) { return .setup }
        let person = Person()
        person.characterID = option("demoCompanion") ?? (touring ? "min" : "lan")
        person.addressForm = option("demoAddress") ?? ""
        let destination: DeviceIdentity.Destination?
        if touring {
            DesignTour.fill(directory, person)
            let family = name?.hasPrefix("family") == true
            destination = try? DeviceIdentity.bind(family ? .family : .elder, family ? nil : person, in: context)
        } else if name?.hasPrefix("family") == true {
            directory.requester = "张敏"
            if !["familyEmpty", "familySetup", "familyInvite"].contains(name) {
                var members = reference ? FamilyFixture.elders : FamilyFixture.family
                if reference {
                    members[2].owner = nil
                    members[2].profileID = nil
                }
                members.forEach(directory.save)
            }
            destination = try? DeviceIdentity.bind(.family, name == "familyTrains" ? person : nil, in: context)
        } else {
            if reference && name == "sharing" {
                let r = FamilyFixture.request
                let members = [r.audience[0],CircleContact(id:r.audience[2].id,name:"张强",role:.family)]
                try? directory.join(ShareRequest(circleID:r.circleID, memberID:r.memberID, memberName:r.memberName,address:"",audience:members))
                if let id = person.profileID { ConsentLog().record(.granted,for:[members[0]],profile:id) }
            } else if !(reference && name == "settings") && !["empty", "join", "consent", "oneConsent"].contains(name) {
                try? directory.join(FamilyFixture.request)
                FamilyFixture.elderView.forEach(directory.save)
                if let id = person.profileID {
                    let audience = FamilyFixture.request.audience
                    ConsentLog().record(.granted, for:name == "sharing" ? Array(audience.prefix(1)) : audience, profile:id)
                }
            }
            destination = try? DeviceIdentity.bind(.elder, person, in: context)
        }
        if name != "empty" && name != "calendarEmpty" { seed(person, context) }
        return destination ?? .setup
    }

    /// What the TestFlight build has today: no invitation service.
    static var offlineSource: FamilySource? { option("demoNoInvites") == "1" ? FamilySource() : nil }
    static let source: FamilySource = {
        let invites = FixtureInviteService()
        switch option("demoAnswer") {
        case "accepted": invites.answer = .accepted(FamilyFixture.mother)
        case "declined": invites.answer = .declined
        default: break
        }
        if reference {
            let mom = FamilyFixture.mother, dad = FamilyFixture.father
            let cache = [mom:FamilyFixture.rows(mom,[1,4,8,15,18,22,29].map { FamilyFixture.date(2026,12,$0) }),
                         dad:FamilyFixture.rows(dad,[24,27].map { FamilyFixture.date(2026,12,$0) })]
            return FamilySource(invites:invites,fixture:{ members in cache.filter { row in members.contains { $0.profile == row.key } } },
                                heard:[mom:referenceDay,dad:referenceDay],clock:{ referenceDay })
        }
        let calendar = FamilyFixture.calendar
        let shift = calendar.dateComponents([.day], from: calendar.startOfDay(for: FamilyFixture.now), to: calendar.startOfDay(for: clock)).day ?? 0
        let cache = touring ? DesignTour.cache : FamilyFixture.cache(shiftedBy: shift)
        // A member's record appears only after they are connected.
        return FamilySource(invites: invites, fixture: { members in cache.filter { row in members.contains { $0.profile == row.key } } },
                            heard: FamilyFixture.heard(shiftedBy: shift), clock: { clock })
    }()

    static var familyRoute: FamilyView.Route {
        var draft = FamilyMember(name: "王秀兰", relation: "妈妈")
        draft.id = FamilyFixture.mother.profileID
        return switch name {
        case "familyDetail": .detail(FamilyFixture.family[0].id)
        case "familySetup": .setup(draft)
        case "familyInvite", "familyExpired": .invite(draft, Invite(url: URL(string: "https://yinglang.invalid/i/482916")!, code: "482916",
                                                   expires: .now.addingTimeInterval(name == "familyExpired" ? -1 : 600)))
        default: .overview
        }
    }

    static func open(person: Person, context: ModelContext, make: () -> WorkoutController,
                     show: (RootView.Screen, WorkoutController?) -> Void) {
        switch name {
        case "after":
            let session = WorkoutSession(person:person,startedAt:clock)
            context.insert(session)
            session.endReason = .completed
            session.endedAt = clock.addingTimeInterval(1080)
            session.checkIn = CheckIn(difficulty:.moderate,discomforts:[.none],completion:.full)
            show(.home,nil)
        case "again": show(.trainedToday,nil)
        case "reminder": show(.askReminder,nil)
        case "calendarEmpty": show(.calendar,nil)
        case "stopped": show(.unwell(duringWorkout:true),nil)
        case "gate": show(.companion(.toeTaps),nil)
        case "gate2": show(.companion(.sideSteps),nil)
        case "table": show(.table,nil)
        case "stable": show(.stable(WorkoutSession(person:person,startedAt:clock),.toeTaps),nil)
        case "support":
            CompanionGate(taps:clock).save(person,defaults:defaults)
            show(.settings,nil)
        case "settings": show(.settings, nil)
        case "sharing": show(.sharing, nil)
        case "join": show(.join, nil)
        case "oneConsent":
            let r = FamilyFixture.request
            show(.consent(ShareRequest(circleID:r.circleID,memberID:r.memberID,memberName:r.memberName,address:r.address,audience:Array(r.audience.prefix(1)))),nil)
        case "consent": show(.consent(FamilyFixture.request), nil)
        case "wrongCode","joinOffline": show(.join,nil)
        case "video","offlineVideo": show(.video,nil)
        case "elderFamily": show(.family, nil)
        case "age": show(.age(fromSettings: false), nil)
        case "doctor": show(.doctor, nil)
        case "calendar": show(.calendar, nil)
        case "role": show(.role, nil)
        case "sore": show(.sore("膝盖"), nil)
        case "review": show(.review, nil)
        case "place": show(.place, nil)
        case "body": show(.body, nil)
        case "unwell": show(.unwell(duringWorkout: false), nil)
        case "carry":
            var library = Array(ExerciseLibrary.current.dropLast())
            guard var carry = ExerciseLibrary.original.last else { return }
            carry.dose = Dose(.stationary,stage:.introduction)
            carry.version = 3
            library.append(carry)
            let plan = WorkoutPlan(id:"A",version:3,slots:library.map { .init($0.pattern,$0.id) })
            guard let program = try? plan.compose(library:library) else { return }
            let workout = make()
            var timer = WorkoutTimer(intervals:program.intervals)
            timer.start()
            timer.advance(by:.seconds(529))
            let progress = WorkoutProgress(timer:timer.snapshot,startedAt:.now,savedAt:.now,program:program,profileID:person.profileID)
            guard workout.restore(progress) else { return }
            workout.resume()
            workout.advance(by:.seconds(workout.resumeCount))
            show(.workout,workout)
        case "workout", "paused", "unwellCheck", "low", "skipped", "resume", "ending", "counting", "leftApp":
            if UserDefaults.standard.bool(forKey: "demoNoImages") { person.showExerciseImages = false }
            let workout = make()
            if option("demoLong") == "1",
               let program = try? WorkoutPlan.practice(.ongoing,alternate:option("demoPlanB") == "1").compose(stage:.ongoing) {
                var timer = WorkoutTimer(intervals:program.intervals)
                timer.start()
                let progress = WorkoutProgress(timer:timer.snapshot,startedAt:.now,savedAt:.now,program:program,profileID:person.profileID)
                guard workout.restore(progress) else { return }
                workout.resume()
                workout.advance(by:.seconds(workout.resumeCount))
            } else { workout.start() }
            workout.advance(by: .seconds(Int(option("demoAt") ?? "") ?? 0))
            if let step { step.seek(workout) }
            if name != "workout" && name != "low" { workout.pause(name == "leftApp" ? .left : .tapped) }
            if name == "ending" { workout.askToEnd() }
            if name == "counting" { workout.resume() }
            if name == "skipped" { workout.skip() }
            if name == "resume" { return show(.continueWorkout,workout) }
            if name == "unwellCheck" { workout.askIfUnwell() }
            show(.workout, workout)
        case "previousStop": show(.previousStop, nil)
        case "checkin", "symptoms", "where", "part", "amount", "completed":
            let session = WorkoutSession(person: person, startedAt: clock)
            context.insert(session)
            session.endReason = .completed
            if name == "part" {
                session.checkIn = CheckIn(difficulty:.moderate,discomforts:[.none],completion:.partial)
                return show(.completed(session),nil)
            }
            if name == "completed" {
                session.checkIn = CheckIn(difficulty: .moderate, discomforts: [.none], completion: .full)
            }
            show(name != "completed" ? .checkIn(session) : .completed(session), nil)
        default: break
        }
    }

    private static func seed(_ person: Person, _ context: ModelContext) {
        // Five qualifying visits make the next workout a week-three B session.
        let program = option("demoPlan") == "B" ? try? WorkoutPlan.a.compose() : nil
        // The mockups' December: 1, 4, 8, 15, 18 and 22, and the 29th where today is already done.
        for day in [7, 11, 14, 21, 25, 28] + (option("demoToday") == nil ? [] : [0]) {
            let start = TrainingLog.mondayCalendar.date(byAdding: .day, value: -day, to: clock)!
            let session = WorkoutSession(person: person, startedAt: start, program: program)
            if program != nil {
                session.checkIn = CheckIn(difficulty: .moderate, discomforts: [.none], completion: .full)
            }
            context.insert(session)
            session.endedAt = start.addingTimeInterval(1080)
            session.activeSeconds = 1080
            session.endReason = .completed
        }
    }
}
#endif

#if DEBUG
/// Isolated art review. No controller, speech, history or program selection.
struct MotionReview: View {
    @State private var timer: WorkoutTimer
    private let key: String
    private let name: String

    init() {
        let defaults = UserDefaults.standard
        let key = defaults.string(forKey: "motionKey") ?? "toeTaps"
        self.key = key
        name = ExerciseLibrary.byID[String(key.split(separator: ".").first ?? "")]?.name ?? ""
        let duration = WindowMotion.tracks[key]?.reduce(0) { $0 + $1.seconds } ?? 30
        var timer = WorkoutTimer(intervals: [Interval(phase: .cooldown, seconds: duration)])
        timer.start()
        timer.advance(by: .seconds(min(max(0, defaults.integer(forKey: "demoAt")), duration - 1)))
        if defaults.object(forKey: "demoAt") != nil { timer.pause() }
        _timer = State(initialValue: timer)
    }

    var body: some View {
        VStack {
            TrainingWindow(timer: timer, scene: PlayerScene(timer), showCoach: true, volumeLow: false, reviewKey: key)
            Text("仅供审图 · " + name).font(.title2.bold()).frame(height: 90)
        }
        .foregroundStyle(Color.ink).background(Color.page).preferredColorScheme(.light)
        .task {
            while timer.state == .running {
                do { try await Task.sleep(for: .milliseconds(100)) } catch { return }
                if timer.remaining <= .milliseconds(100) { break }
                timer.advance(by: .milliseconds(100))
            }
        }
    }
}
#endif
