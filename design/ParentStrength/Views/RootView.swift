import AudioToolbox
import AVFoundation
import Network
import SwiftData
import SwiftUI

/// Everything on a phone whose person trains. One straight path: screens replace each other, so there is no
/// swipe-back to discover. The person is fixed by DeviceIdentity; nothing here can switch it.
struct RootView: View {
    enum Screen {
        case home, calendar, video, family
        case pick, settings, address, sharing, join, consent(ShareRequest), lab
        case age(fromSettings: Bool), doctor
        case trainedToday, place, body
        case unwell(duringWorkout: Bool)
        case workout, continueWorkout, review
        case checkIn(WorkoutSession, CheckIn.Completion), completed(WorkoutSession), askReminder
        case message(String, String)

        var key: String { String(describing: self).components(separatedBy: "(")[0] }
    }

    let person: Person
    let role: DeviceIdentity.Role
    let source: FamilySource
    @Environment(\.modelContext) private var context
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @EnvironmentObject private var directory: FamilyDirectory
    @AppStorage("reminderAsked") private var reminderAsked = false
    @StateObject private var speech = WorkoutSpeech()
    @State private var screen: Screen
    @State private var launched = false
    @State private var workout: WorkoutController?
    @State private var screeningSaveFailed = false

    init(person: Person, role: DeviceIdentity.Role, source: FamilySource, pairFirst: Bool = false) {
        self.person = person
        self.role = role
        self.source = source
        // A family member mostly looks, so their phone opens on the family. Elders open on their own home.
        let first: Screen = role == .family ? .family : pairFirst && source.invites.isAvailable ? .join : .home
        _screen = State(initialValue: first)
    }

    var body: some View {
        content
            .modifier(TapGuard())
            .id(screen.key)
            .transition(.opacity)
            .animation(reduceMotion ? nil : .easeInOut(duration: 0.2), value: screen.key)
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
            HomeView(person: person, start: start, openCalendar: { screen = .calendar },
                     openFamily: { screen = .family }, openSettings: { screen = .settings })
        case .pick:
            CharacterPickView(selected: person.companion, back: { screen = .settings }) {
                try person.choose($0, in: context)
                screen = .settings
            }
        case .settings:
            SettingsView(person: person, watching: watching, back: { screen = .home },
                         pickCompanion: { screen = .pick }, editAddress: { screen = .address },
                         openSharing: { screen = .sharing }, editAge: { screen = .age(fromSettings: true) })
        case .address:
            AddressView(address: person.addressForm, back: { screen = .settings }) {
                try setAddress($0)
                screen = .settings
            }
        case .sharing:
            SharingView(person: person, members: directory.joined) { screen = role == .family ? .family : .settings }
        case .join:
            JoinView(invites: source.invites, skipTitle: "以后再说", skip: { screen = landing }) { screen = .consent($0) }
        case let .consent(request):
            ConsentView(request: request, board: .own(person, name: request.memberName)) { decide(request, $0) }
        case .lab:
            #if DEBUG && !targetEnvironment(simulator)
            FamilyLab { screen = .home }
            #else
            EmptyView()
            #endif
        case .calendar:
            CalendarView(person: person, back: { screen = .home }, openVideo: { screen = .video })
        case .video:
            VideoView { screen = .calendar }
        case .family:
            if role == .family {
                FamilyView(source: source, me: person, train: { screen = .home }, openSharing: { screen = .sharing },
                           consent: { screen = .consent($0) })
            } else {
                ElderFamilyView(person: person, source: source, back: { screen = .home },
                                openSharing: { screen = .sharing }, join: { screen = .join })
            }
        case let .age(fromSettings):
            MessagePage(title: "您满 69 岁了吗？", text: "回答只保存在这台手机上。") {
                Button("已满 69 岁") { answer(.needsDoctor, fromSettings) }.buttonStyle(.main(.enamel))
                Button("还没满 69 岁") { answer(.under69, fromSettings) }.buttonStyle(.second())
                Button(fromSettings ? "不改了" : "今天不练") { if fromSettings { screen = .settings } else { cancelScreening() } }
                    .buttonStyle(.second())
            }
        case .doctor:
            MessagePage(title: "温馨提醒", text: "满 69 岁，建议先问医生能否做力量训练。") {
                Button("继续") { if stampAge() { proceed() } }.buttonStyle(.main(.enamel))
                Button("先问医生，今天不练") { cancelScreening() }.buttonStyle(.second())
                Button("重新选择年龄") { screen = .age(fromSettings: false) }.buttonStyle(.second())
            }
        case .trainedToday:
            MessagePage(title: "今天已经练过了", text: "肌肉也要休息，过一两天再练更好。") {
                Button("还想再练一次", action: showPlace).buttonStyle(.second()).padding(.bottom, 8)
                Button("好，今天休息") { screen = .home }.buttonStyle(.main(.enamel))
            }
        case .place:
            PlaceCheckView(back: { speech.silence(); screen = .home }, next: { speech.silence(); screen = .body })
        case .body:
            BodyCheckView(minutes: person.practiceStage().minutes, remindDoctor: person.screening == .needsDoctor,
                          back: showPlace, unwell: { screen = .unwell(duringWorkout: false) }, start: { begin() })
        case let .unwell(duringWorkout):
            StopAndRestView(duringWorkout: duringWorkout) { screen = .home }
        case .review:
            MessagePage(title: "\u{4e0a}\u{6b21}\u{7ec3}\u{4e60}\u{65f6}\u{4e0d}\u{8212}\u{670d}", text: "\u{8fd8}\u{6709}\u{4e0d}\u{9002}\u{5c31}\u{5148}\u{4f11}\u{606f}\u{3002}\u{8bf7}\u{5148}\u{54a8}\u{8be2}\u{533b}\u{751f}\u{ff0c}\u{786e}\u{8ba4}\u{53ef}\u{4ee5}\u{6062}\u{590d}\u{8bad}\u{7ec3}\u{3002}") {
                Button("\u{4eca}\u{5929}\u{4f11}\u{606f}") { screen = .home }.buttonStyle(.main(.enamel))
                Button("\u{5df2}\u{6062}\u{590d}\u{ff0c}\u{786e}\u{8ba4}\u{53ef}\u{4ee5}\u{7ec3}") { begin(symptomsResolved: true) }.buttonStyle(.second())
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
                    .buttonStyle(.main(.enamel))
                }
            }
        case let .checkIn(session, suggested):
            CheckInView(session: session, suggested: suggested) {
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

    private var landing: Screen { role == .family ? .family : .home }

    /// Only people who are still in the circle count.
    private var watching: Int {
        guard let id = person.profileID else { return 0 }
        return ConsentLog().granted(id).intersection(directory.joined.map(\.id)).count
    }

    private func setAddress(_ address: String) throws {
        let previous = person.addressForm
        person.addressForm = address
        do { try context.save() } catch { person.addressForm = previous; throw error }
    }

    private func decide(_ request: ShareRequest, _ selected: Set<UUID>?) {
        guard let id = person.profileID else { return }
        if selected != nil {
            do { try directory.join(request) } catch {
                screen = .message("这部手机已经在一个家里了", "先不用再接。要换的话，请家里人帮忙。")
                return
            }
            // The inviter's suggestion never replaces a form of address already chosen here.
            if person.addressForm.isEmpty, !request.address.isEmpty { try? setAddress(request.address) }
        }
        for contact in request.audience {
            ConsentLog().record(selected?.contains(contact.id) == true ? .granted : .declined, for: [contact], profile: id)
        }
        screen = landing
    }

    // MARK: Before a workout

    private func start() {
        switch person.screening {
        case .doctorConfirmed: proceed()
        case .needsDoctor: if person.needsAgeCheck() { screen = .doctor } else { proceed() }
        default: if person.needsAgeCheck() { screen = .age(fromSettings: false) } else { proceed() }
        }
    }

    private func answer(_ answer: Person.Screening, _ fromSettings: Bool) {
        person.screening = answer
        // At 69 the yearly date starts when the reminder is read, not when the button is pressed.
        guard saveAge(answer == .under69 ? .now : nil) else { return }
        if fromSettings { screen = .settings } else if answer == .needsDoctor { screen = .doctor } else { proceed() }
    }

    private func stampAge() -> Bool { saveAge(.now) }

    private func saveAge(_ date: Date?) -> Bool {
        person.screenedAt = date
        do { try context.save(); return true } catch {
            context.rollback()
            screeningSaveFailed = true
            return false
        }
    }

    private func cancelScreening() {
        if let workout { workout.endEarly(); settle() } else { screen = .home }
    }

    private func proceed() {
        if workout != nil { screen = .continueWorkout; return }
        if TrainingLog(person).trained(on: .now) { screen = .trainedToday } else { showPlace() }
    }

    private func showPlace() {
        screen = .place
        say(CoachScript.place)
    }

    private func say(_ line: CoachScript.Line) {
        guard !WorkoutSpeech.muted else { return }
        // Without a Chinese voice, a tone still marks each change.
        if AVSpeechSynthesisVoice(language: "zh-CN") == nil { AudioServicesPlaySystemSound(1013) }
        speech.speak(.line(line.text, line.priority))
    }

    private func makeController() -> WorkoutController {
        #if DEBUG
        let defaults = Demo.isActive ? Demo.defaults : .standard
        #else
        let defaults = UserDefaults.standard
        #endif
        return WorkoutController(person: person, context: context, defaults: defaults, say: { say($0) }, hush: { speech.silence() })
    }

    private func begin(symptomsResolved: Bool = false) {
        let controller = makeController()
        do {
            try controller.prepare(symptomsResolved: symptomsResolved)
            workout = controller
            screen = .workout
        } catch {
            screen = symptomsResolved ? .message("\u{6682}\u{65f6}\u{65e0}\u{6cd5}\u{5b89}\u{6392}\u{8bad}\u{7ec3}", "\u{8bf7}\u{5148}\u{4f11}\u{606f}\u{3002}") : .review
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
        guard !launched else { return }
        launched = true
        #if DEBUG
        if Demo.isActive {
            Demo.open(person: person, context: context, make: makeController) { workout = $1; screen = $0 }
            return
        }
        #endif
        guard let progress = WorkoutProgress.load() else { return }
        let controller = makeController()
        guard controller.restore(progress) else { return WorkoutProgress.clear() }
        workout = controller
        controller.expireIfNeeded()
        if controller.outcome != nil || controller.saveFailed { settle() } else { start() }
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
