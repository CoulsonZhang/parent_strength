import AudioToolbox
import AVFoundation
import Network
import SwiftData
import SwiftUI

/// One straight path through the app. Screens replace each other, so there is no swipe-back to discover.
struct RootView: View {
    enum Screen {
        case home, calendar, video, family
        case pick(firstTime: Bool), settings, address, sharing, consent(ShareRequest), lab
        case age(Person.Role), doctor(Person.Role)
        case trainedToday(Person.Role), place(Person.Role), body(Person.Role)
        case unwell(duringWorkout: Bool)
        case workout, continueWorkout, review(Person.Role)
        case checkIn(WorkoutSession, CheckIn.Completion), completed(WorkoutSession), askReminder
        case message(String, String)

        var key: String { String(describing: self).components(separatedBy: "(")[0] }
    }

    @Environment(\.modelContext) private var context
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @AppStorage("reminderAsked") private var reminderAsked = false
    // Whose phone this is. Empty until someone answers, or when it is a family member's phone.
    @AppStorage("phoneRole", store: AppDefaults.store) private var phoneRole = ""
    @AppStorage("familyPhone", store: AppDefaults.store) private var familyPhone = false
    // Offered once. Leaving halfway falls back to the default companion instead of asking forever.
    @AppStorage("companionOffered", store: AppDefaults.store) private var companionOffered = false
    @Query private var sessions: [WorkoutSession]
    @StateObject private var speech = WorkoutSpeech()
    @State private var screen = Screen.home
    @State private var workout: WorkoutController?
    @State private var screeningSaveFailed = false

    var body: some View {
        content
            .modifier(TapGuard())
            .id(screen.key)
            .transition(.opacity)
            .animation(reduceMotion ? nil : .easeInOut(duration: 0.2), value: screen.key)
            .preferredColorScheme(.light)
            .alert("没能保存回答，请重试", isPresented: $screeningSaveFailed) {
                Button("好的") {}
            }
            .onAppear(perform: launch)
            .onChange(of: scenePhase) { _, phase in phaseChanged(phase) }
    }

    @ViewBuilder
    private var content: some View {
        switch screen {
        case .home:
            if let role = Person.Role(rawValue: phoneRole) {
                HomeView(person: Person.find(role, in: context), role: role, start: { choose(role) },
                         openCalendar: { screen = .calendar }, openSettings: { screen = .settings })
            } else {
                WhoView(choose: adopt, family: { familyPhone = true; screen = .family })
            }
        case let .pick(firstTime):
            if let person { CharacterPickView(person: person, back: firstTime ? nil : { screen = .settings }) {
                screen = firstTime ? .home : .settings
            } }
        case .settings:
            if let person {
                SettingsView(person: person, watchers: watchers, back: { screen = .home },
                             pickCompanion: { screen = .pick(firstTime: false) }, editAddress: { screen = .address },
                             openSharing: { screen = .sharing }, switchPerson: { phoneRole = ""; screen = .home })
            }
        case .address:
            if let person { AddressView(person: person) { screen = .settings } }
        case .sharing: sharing
        case let .consent(request): consent(request)
        case .lab:
            #if DEBUG && !targetEnvironment(simulator)
            FamilyLab { screen = .home }
            #else
            EmptyView()
            #endif
        case .calendar:
            CalendarView(back: { screen = .home }, openVideo: { screen = .video })
        case .video:
            VideoView { screen = .calendar }
        case .family:
            family
        case let .age(role):
            MessagePage(title: "您满 69 岁了吗？", text: "满 69 岁，请先问医生能否做力量训练。回答只保存在这台手机上。") {
                Button("已满 69 岁") { answer(.needsDoctor, role) }.buttonStyle(.main(role.color))
                Button("还没满 69 岁") { answer(.under69, role) }.buttonStyle(.second())
                Button("今天不练") { cancelScreening() }.buttonStyle(.second())
            }
        case let .doctor(role):
            MessagePage(title: "医生同意您做力量训练了吗？", text: "还没问过或不确定，今天先休息。") {
                Button("先问医生，今天不练") { cancelScreening() }.buttonStyle(.main(role.color))
                Button("医生已同意") { answer(.doctorConfirmed, role) }.buttonStyle(.second())
                Button("重新选择年龄") { screen = .age(role) }.buttonStyle(.second())
            }
        case let .trainedToday(role):
            MessagePage(title: "\u{4eca}\u{5929}\u{5df2}\u{7ecf}\u{7ec3}\u{8fc7}\u{4e86}", text: "\u{808c}\u{8089}\u{4e5f}\u{8981}\u{4f11}\u{606f}\u{ff0c}\u{8fc7}\u{4e00}\u{4e24}\u{5929}\u{518d}\u{7ec3}\u{66f4}\u{597d}\u{3002}") {
                Button("\u{8fd8}\u{60f3}\u{518d}\u{7ec3}\u{4e00}\u{6b21}") { showPlace(role) }.buttonStyle(.second()).padding(.bottom, 8)
                Button("\u{597d}\u{ff0c}\u{4eca}\u{5929}\u{4f11}\u{606f}") { screen = .home }.buttonStyle(.main(role.color))
            }
        case let .place(role):
            PlaceCheckView(role: role, back: { speech.silence(); screen = .home },
                           next: { speech.silence(); screen = .body(role) })
        case let .body(role):
            BodyCheckView(role: role, minutes: Person.find(role, in: context).practiceStage().minutes, back: { showPlace(role) }, unwell: { screen = .unwell(duringWorkout: false) },
                          start: { begin(role) })
        case let .unwell(duringWorkout):
            StopAndRestView(duringWorkout: duringWorkout) { screen = .home }
        case let .review(role):
            MessagePage(title: "\u{4e0a}\u{6b21}\u{7ec3}\u{4e60}\u{65f6}\u{4e0d}\u{8212}\u{670d}", text: "\u{8fd8}\u{6709}\u{4e0d}\u{9002}\u{5c31}\u{5148}\u{4f11}\u{606f}\u{3002}\u{8bf7}\u{5148}\u{54a8}\u{8be2}\u{533b}\u{751f}\u{ff0c}\u{786e}\u{8ba4}\u{53ef}\u{4ee5}\u{6062}\u{590d}\u{8bad}\u{7ec3}\u{3002}") {
                Button("\u{4eca}\u{5929}\u{4f11}\u{606f}") { screen = .home }.buttonStyle(.main(role.color))
                Button("\u{5df2}\u{6062}\u{590d}\u{ff0c}\u{786e}\u{8ba4}\u{53ef}\u{4ee5}\u{7ec3}") { begin(role, symptomsResolved: true) }.buttonStyle(.second())
            }
        case .workout:
            if let workout { WorkoutView(workout: workout, finished: finished) }
        case .continueWorkout:
            if let workout {
                MessagePage(title: "\u{521a}\u{624d}\u{7ec3}\u{5230}\(workout.timer.placeName)\u{ff0c}\u{63a5}\u{7740}\u{7ec3}\u{5417}\u{ff1f}") {
                    Button("\u{4e0d}\u{7ec3}\u{4e86}") {
                        workout.endEarly()
                        settle()
                    }
                    .buttonStyle(.second()).padding(.bottom, 8)
                    Button("\u{63a5}\u{7740}\u{7ec3}") {
                        workout.resume()
                        if workout.outcome == nil { screen = .workout } else { settle() }
                    }
                    .buttonStyle(.main(workout.role.color))
                }
            }
        case let .checkIn(session, suggested):
            CheckInView(session: session, role: role(of: session), suggested: suggested) {
                screen = .completed(session)
            }
        case let .completed(session):
            CompletionView(session: session) { screen = reminderAsked ? .home : .askReminder }
        case .askReminder:
            MessagePage(title: "\u{8981}\u{4e0d}\u{8981}\u{63d0}\u{9192}\u{60a8}\u{4e0b}\u{6b21}\u{8bad}\u{7ec3}\u{ff1f}", text: "\u{6bcf}\u{5468}\u{4e8c}\u{3001}\u{5468}\u{4e94}\u{4e0a}\u{5348} 9 \u{70b9}\u{63d0}\u{9192}\u{4e00}\u{6b21}\u{3002}") {
                Button("\u{4e0d}\u{7528}\u{4e86}") { reminderAsked = true; screen = .home }.buttonStyle(.second()).padding(.bottom, 8)
                Button("\u{597d}\u{ff0c}\u{63d0}\u{9192}\u{6211}") {
                    reminderAsked = true
                    screen = .home
                    Task { await Reminders.enable() }
                }
                .buttonStyle(.main(.neutral))
            }
        case let .message(title, text):
            MessagePage(title: title, text: text) {
                Button("\u{597d}\u{7684}") { screen = .home }.buttonStyle(.main(.neutral))
            }
        }
    }

    private var person: Person? {
        Person.Role(rawValue: phoneRole).map { Person.find($0, in: context) }
    }

    private var watchers: [String] { person?.profileID.map { ConsentLog().granted($0) } ?? [] }

    @ViewBuilder
    private var family: some View {
        let goTrain = { familyPhone = false; screen = .home }
        #if DEBUG
        if Demo.isActive { Demo.family(goTrain: goTrain) } else { FamilyView(goTrain: goTrain) }
        #else
        FamilyView(goTrain: goTrain)
        #endif
    }

    private var sharing: some View {
        MessagePage(title: watchers.isEmpty ? "现在没有人在看" : "\(watchers.joined(separator: "、"))能看您哪天练过",
                    text: "哪里不舒服，只留在这部手机上。", background: .porcelain) {
            ForEach(watchers, id: \.self) { name in
                Button("不给\(name)看了") {
                    if let id = person?.profileID { ConsentLog().record(.withdrawn, requester: name, profile: id) }
                    screen = .settings
                }
                .buttonStyle(.enamelSecond())
            }
            #if DEBUG && !targetEnvironment(simulator)
            Button("开发测试") { screen = .lab }.buttonStyle(.enamelSecond())
            #endif
            Button("好的") { screen = .settings }.buttonStyle(.enamel())
        }
    }

    @ViewBuilder
    private func consent(_ request: ShareRequest) -> some View {
        if let person, let role = Person.Role(rawValue: phoneRole) {
            ConsentView(request: request, board: ElderBoard.own(name: request.elderName, role: role, sessions: sessions)) { agreed in
                if let id = person.profileID {
                    ConsentLog().record(agreed ? .granted : .declined, requester: request.requester, profile: id)
                }
                // The child's suggestion never replaces a form of address the elder already chose.
                if agreed, person.addressForm.isEmpty, !request.address.isEmpty {
                    person.addressForm = request.address
                    try? context.save()
                }
                goHome()
            }
        }
    }

    private func adopt(_ role: Person.Role) {
        phoneRole = role.rawValue
        companionOffered = false
        goHome()
    }

    /// Home, with the companion choice in front of it the first time.
    private func goHome() {
        guard let person, !person.hasChosenCompanion, !companionOffered else { return screen = .home }
        companionOffered = true
        screen = .pick(firstTime: true)
    }

    private func role(of session: WorkoutSession) -> Person.Role? {
        session.person.flatMap { Person.Role(rawValue: $0.roleKey) }
    }

    private func choose(_ role: Person.Role) {
        switch Person.find(role, in: context).screening {
        case .doctorConfirmed: proceed(role)
        case .needsDoctor: screen = .doctor(role)
        default: screen = .age(role)
        }
    }

    private func answer(_ answer: Person.Screening, _ role: Person.Role) {
        let person = Person.find(role, in: context)
        person.screening = answer
        do { try context.save() } catch {
            context.rollback()
            screeningSaveFailed = true
            return
        }
        if person.canTrain { proceed(role) } else { screen = .doctor(role) }
    }

    private func cancelScreening() {
        if let workout { workout.endEarly(); settle() } else { screen = .home }
    }

    private func proceed(_ role: Person.Role) {
        if workout != nil { screen = .continueWorkout; return }
        if TrainingLog(sessions).trained(role, on: .now) { screen = .trainedToday(role) } else { showPlace(role) }
    }

    private func showPlace(_ role: Person.Role) {
        screen = .place(role)
        say(CoachScript.place)
    }

    private func say(_ line: CoachScript.Line) {
        // Without a Chinese voice, a tone still marks each change.
        if AVSpeechSynthesisVoice(language: "zh-CN") == nil { AudioServicesPlaySystemSound(1013) }
        speech.speak(.line(line.text, line.priority))
    }

    private func makeController(_ role: Person.Role) -> WorkoutController {
        #if DEBUG
        let defaults = Demo.isActive ? Demo.defaults : .standard
        #else
        let defaults = UserDefaults.standard
        #endif
        return WorkoutController(role: role, context: context, defaults: defaults, say: { say($0) }, hush: { speech.silence() })
    }

    private func begin(_ role: Person.Role, symptomsResolved: Bool = false) {
        let controller = makeController(role)
        do {
            try controller.prepare(symptomsResolved: symptomsResolved)
            workout = controller
            screen = .workout
        } catch {
            screen = symptomsResolved ? .message("\u{6682}\u{65f6}\u{65e0}\u{6cd5}\u{5b89}\u{6392}\u{8bad}\u{7ec3}", "\u{8bf7}\u{5148}\u{4f11}\u{606f}\u{3002}") : .review(role)
        }
    }

    /// Moves on once the controller has an outcome. If saving failed, WorkoutView shows the retry page.
    private func settle() {
        if let outcome = workout?.outcome { finished(outcome) } else { screen = .workout }
    }

    private func finished(_ outcome: WorkoutController.Outcome) {
        guard let workout else { return }
        switch outcome {
        case .checkIn:
            if let session = workout.session {
                screen = .checkIn(session, workout.suggestedCompletion)
            } else {
                screen = .home
            }
        case .nothingRecorded: screen = .message("\u{6ca1}\u{5173}\u{7cfb}\u{ff0c}\u{4e0b}\u{6b21}\u{518d}\u{6765}", "")
        case .discomfort: screen = .unwell(duringWorkout: true)
        case let .expired(recorded):
            screen = .message("\u{9694}\u{5f97}\u{6709}\u{70b9}\u{4e45}", recorded ? "\u{4eca}\u{5929}\u{5c31}\u{7ec3}\u{5230}\u{8fd9}\u{3002}\u{5df2}\u{7ecf}\u{8bb0}\u{4e0b}\u{4e86}\u{3002}" : "\u{4e0b}\u{6b21}\u{4ece}\u{5934}\u{6765}\u{3002}")
        }
        self.workout = nil
    }

    private func launch() {
        #if DEBUG && targetEnvironment(simulator)
        if ProcessInfo.processInfo.arguments.contains("-measureHome") {
            print("Root appeared at \(Date().timeIntervalSince1970)")
            fflush(stdout)
        }
        #endif
        guard workout == nil, case .home = screen else { return }
        #if DEBUG
        if Demo.isActive {
            Demo.open(context: context, make: makeController) { workout = $1; screen = $0 }
            return
        }
        #endif
        guard let progress = WorkoutProgress.load() else { return openPhone() }
        let controller = makeController(progress.role)
        guard controller.restore(progress) else {
            WorkoutProgress.clear()
            return openPhone()
        }
        workout = controller
        controller.expireIfNeeded()
        if controller.outcome != nil || controller.saveFailed { settle() } else { choose(progress.role) }
    }

    private func openPhone() {
        if familyPhone { return screen = .family }
        if phoneRole.isEmpty {
            // Phones that already trained keep going without being asked, if only one person used them.
            let log = TrainingLog(sessions)
            let used = Person.Role.allCases.filter(log.hasRecords)
            guard used.count == 1 else { return }
            phoneRole = used[0].rawValue
        }
        goHome()
    }

    private func phaseChanged(_ phase: ScenePhase) {
        switch phase {
        case .active:
            Reminders.cancelReturn()
            if workout?.expireIfNeeded() == true { settle() }
        case .inactive, .background:
            workout?.pause(.left)
            if workout == nil { speech.silence() }
            if phase == .background, workout != nil { Reminders.scheduleReturn() }
        @unknown default: break
        }
    }
}

struct VideoView: View {
    let back: () -> Void
    @Environment(\.openURL) private var openURL
    @State private var offline = false

    var body: some View {
        if offline {
            MessagePage(title: "\u{73b0}\u{5728}\u{6ca1}\u{6709}\u{7f51}\u{ff0c}\u{770b}\u{4e0d}\u{4e86}\u{89c6}\u{9891}", text: "\u{8bad}\u{7ec3}\u{4e0d}\u{7528}\u{7f51}\u{ff0c}\u{53ef}\u{4ee5}\u{7167}\u{5e38}\u{7ec3}\u{3002}") {
                Button("\u{597d}\u{7684}", action: back).buttonStyle(.main(.neutral))
            }
        } else {
            MessagePage(title: "\u{8981}\u{6253}\u{5f00}\u{54d4}\u{54e9}\u{54d4}\u{54e9}\u{770b}\u{89c6}\u{9891}", text: "\u{770b}\u{5b8c}\u{70b9}\u{5c4f}\u{5e55}\u{5de6}\u{4e0a}\u{89d2}\u{7684}\u{201c}\u{2039} \u{8fd4}\u{56de}\u{201d}\u{ff0c}\u{5c31}\u{80fd}\u{56de}\u{5230}\u{8fd9}\u{91cc}\u{3002}") {
                Button("\u{4e0d}\u{770b}\u{4e86}", action: back).buttonStyle(.second()).padding(.bottom, 8)
                Button("\u{6253}\u{5f00}\u{89c6}\u{9891}") {
                    Task {
                        if await Self.isOffline() { offline = true; return }
                        openURL(URL(string: "https://www.bilibili.com/video/BV1JigWzGEjA")!)
                    }
                }
                .buttonStyle(.main(.neutral))
            }
        }
    }

    private static func isOffline() async -> Bool {
        for await path in NWPathMonitor() {
            // A denied reason only limits this app. The browser may still be online.
            return path.status == .unsatisfied && path.unsatisfiedReason == .notAvailable
        }
        return false
    }
}
