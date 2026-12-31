import AudioToolbox
import AVFoundation
import Network
import SwiftData
import SwiftUI

/// Everything on a phone whose person trains. One straight path: screens replace each other, so there is no
/// swipe-back to discover. The person is fixed by DeviceIdentity; nothing here can switch it.
struct RootView: View {
    enum Screen {
        case home, calendar, video, family, companion(SupportedMove), table, stable(WorkoutSession, SupportedMove)
        case pick, settings, address, role, sharing, join, consent(ShareRequest), lab
        case age(fromSettings: Bool), doctor
        case previousStop, trainedToday, sore(String), place, body
        case unwell(duringWorkout: Bool)
        case workout, continueWorkout, review
        case checkIn(WorkoutSession, mountain: Double? = nil), completed(WorkoutSession), askReminder
        case message(String, String)

        var key: String { String(describing: self).components(separatedBy: "(")[0] }
    }

    let person: Person
    let role: DeviceIdentity.Role
    let source: FamilySource
    let changeRole: (DeviceIdentity.Role) -> Void
    @Environment(\.modelContext) private var context
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @EnvironmentObject private var directory: FamilyDirectory
    @AppStorage("reminderAsked") private var reminderAsked = false
    @StateObject private var speech = WorkoutSpeech()
    @State private var screen: Screen
    @State private var launched = false
    @State private var workout: WorkoutController?
    @State private var retryScreening: (() -> Void)?
    @State private var screeningSaveFailed = false
    /// The age answer given on the way into this workout, shown once more so a wrong tap can be fixed.
    @State private var ageAnswer: String?
    /// They said the ache or symptom from last time is gone.
    @State private var symptomsResolved = false

    init(person: Person, role: DeviceIdentity.Role, source: FamilySource, pairFirst: Bool = false,
         changeRole: @escaping (DeviceIdentity.Role) -> Void) {
        self.person = person
        self.role = role
        self.source = source
        self.changeRole = changeRole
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
            .saveRecovery($screeningSaveFailed, retry: { retryScreening?() }, home: { retryScreening = nil; screen = .home })
            .onAppear(perform: launch)
            .onChange(of: scenePhase) { _, phase in phaseChanged(phase) }
            #if DEBUG || INTERNAL
            .overlayPreferenceValue(HidesShortcuts.self) { ShortcutLayer(hidden: $0, next: shortcutNext, actions: shortcuts) }
            #endif
    }

    #if DEBUG || INTERNAL
    // MARK: Internal shortcuts, see InternalTools

    private var training: WorkoutController? {
        if case .workout = screen { return workout }
        return nil
    }

    private var shortcutNext: (() -> Void)? {
        training == nil ? nil : { jump(\.untilNextMove) }
    }

    private func jump(_ time: @escaping (WorkoutTimer) -> Duration) {
        speech.silence()
        workout?.fastForward(time)
    }

    private var shortcuts: [ShortcutAction] {
        if training != nil {
            return [.init(title: "下一个动作", icon: "forward.end.fill") { jump(\.untilNextMove) },
                    .init(title: "结束这一段（这组／休息）", icon: "forward.fill") { jump(\.untilNextPart) },
                    .init(title: "快进 10 秒", icon: "goforward.10") { jump { _ in .seconds(10) } },
                    .init(title: "直接到练后三问", icon: "checklist") { jump(\.untilEnd) },
                    resetShortcut]
        }
        let next = Companion.allCases[(Companion.allCases.firstIndex(of: person.companion)! + 1) % Companion.allCases.count]
        return [.init(title: "回首页", icon: "house") { leave(for: .home) },
                .init(title: "直接到练后三问", icon: "checklist") { finishedWorkout(answered: false) },
                .init(title: "直接到练完页（说说感受）", icon: "heart.text.square") { finishedWorkout(answered: true) },
                .init(title: "换陪练的人：" + next.look, icon: "person.2") { try? person.choose(next, in: context) },
                role == .elder ? .init(title: "换成家人的手机", icon: "iphone") { speech.silence(); changeRole(.family) }
                    : .init(title: "换成长辈的手机", icon: "iphone") { speech.silence(); changeRole(.elder) },
                resetShortcut]
    }

    private var resetShortcut: ShortcutAction {
        .init(title: "重置今日记录", icon: "trash", destructive: true) {
            leave(for: .home)
            workout = nil
            do { try person.resetToday(in: context, defaults: localDefaults, now: Today.now) }
            catch { screen = .message("没能重置", "记录没有动。") }
        }
    }

    private func leave(for next: Screen) {
        speech.silence()
        screen = next
    }

    /// A whole workout in no time, saved by the same code as a real one.
    private func finishedWorkout(answered: Bool) {
        speech.silence()
        let controller = makeController()
        do { try controller.prepare(symptomsResolved: true) } catch { screen = .message("这次没能开始", ""); return }
        controller.start()
        controller.fastForward(\.untilEnd)
        speech.silence()
        workout = nil
        guard let session = controller.session, controller.outcome != nil else { screen = .message("没存好", ""); return }
        guard answered else { screen = .checkIn(session, mountain: controller.timer.mountain); return }
        session.recordFeedback(.moderate, [.none], completion: .full)
        do { try context.save(); screen = .completed(session) } catch { context.rollback(); screen = .message("没存好", "") }
    }
    #endif

    @ViewBuilder
    private var content: some View {
        switch screen {
        case .home:
            HomeView(person: person, start: start, openCalendar: { screen = .calendar }, openSettings: { screen = .settings },
                     openFamily: role == .family ? { screen = .family } : nil)
        case .pick:
            CharacterPickView(selected: person.companion, back: { screen = .settings }) {
                try person.choose($0, in: context)
                screen = .settings
            }
        case .settings:
            SettingsView(person: person, role: role, showsSharing: !directory.joined.isEmpty, canInvite: source.invites.isAvailable, watching: watching, back: { screen = .home },
                         pickCompanion: { screen = .pick }, editAddress: { screen = .address },
                         openSharing: { screen = .sharing }, openFamily: { screen = .family }, editAge: { screen = .age(fromSettings: true) }, editRole: { screen = .role })
        case .role:
            RoleView(current: role, back: { screen = .settings }) { changeRole($0) }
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
            ConsentView(request: request, board: .own(person, name: request.memberName, now: Today.now)) { decide(request, $0) }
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
                           consent: { screen = .consent($0) }, becomeElder: { changeRole(.elder) })
            } else {
                ElderFamilyView(person: person, source: source, back: { screen = .home },
                                openSharing: { screen = .sharing }, join: { screen = .join })
            }
        case let .age(fromSettings):
            // Two equal answers: neither looks like the right one.
            MessagePage(title: "您满 69 岁了吗？", text: "回答只保存在这台手机上。", back: { screen = fromSettings ? .settings : .home }) {
                Button("已满 69 岁") { answer(.needsDoctor, fromSettings) }.buttonStyle(.second(height: 88, size: 30))
                Button("还没满 69 岁") { answer(.under69, fromSettings) }.buttonStyle(.second(height: 88, size: 30))
            }
        case .doctor:
            Page(back: { screen = .home }) { _ in
                VStack(spacing: 20) {
                    AnswerRow(answer: "已满 69 岁") { screen = .age(fromSettings: false) }
                    Heading("温馨提醒")
                    Note("满 69 岁，建议先问医生能不能做力量练习。")
                }
                .padding(.top, 12)
            } footer: {
                Button("先问医生，今天不练") { screen = .home }.buttonStyle(.second()).padding(.bottom, 8)
                Button("继续") { if stampAge() { proceed() } }.buttonStyle(.main(.enamel))
            }
        case .trainedToday:
            WindowPage(id:63,who:person.companion.rawValue) { key in
                if key.hasPrefix("还想") { checkLastTime() } else { screen = .home }
            }
        case .place:
            WindowPage(id:11,who:person.companion.rawValue) { key in
                speech.silence()
                if key == "返回" { if MVP.healthScreening { showBody() } else { screen = .home } }
                else if let base = try? person.nextProgram(symptomsResolved:symptomsResolved),
                        let move = gate.candidate(for:person,program:base), !gate.allows(move) { screen = .companion(move) }
                else { begin() }
            }
        case let .companion(move):
            WindowPage(id:80,who:person.companion.rawValue) { key in
                if key == "返回" { showPlace() }
                else if key == "今天没有" { record(move,false); begin() }
                else if move == .sideSteps { screen = .table }
                else { begin(move) }
            }
        case .table:
            WindowPage(id:82,who:person.companion.rawValue) { key in
                if key == "返回" { screen = .companion(.sideSteps) }
                else { begin(key == "够长" ? .sideSteps : nil) }
            }
        case let .stable(session,move):
            WindowPage(id:81,who:person.companion.rawValue,words:move == .sideSteps ? [0:"侧步的时候\n站得稳吗？"] : [:]) { key in
                record(move,key != "不太稳")
                screen = .completed(session)
            }
        case .body:
            BodyCheckView(minutes: person.practiceStage().minutes, remindDoctor: person.screening == .needsDoctor,
                          ageAnswer: ageAnswer, changeAge: { speech.silence(); screen = .age(fromSettings: false) },
                          back: { speech.silence(); screen = .home },
                          unwell: { speech.silence(); screen = .unwell(duringWorkout: false) }, next: showPlace)
        case let .unwell(duringWorkout):
            StopAndRestView(duringWorkout: duringWorkout, who: person.companion.rawValue, back: duringWorkout ? nil : showBody,
                            say: { say(CoachScript.discomfort) }, hush: { speech.silence() }) { screen = .home }
        case .review:
            if MVP.healthScreening {
                WindowPage(id:85,who:person.companion.rawValue) { key in
                    if key == "医生说可以练" { symptomsResolved = true; showBody() }
                    else { screen = .home }
                }
            } else {
                // The mandatory post-red-flag safeguard survives the hidden screening flow.
                lastTimePage
            }
        case .previousStop:
            lastTimePage
        case let .sore(place):
            if MVP.healthScreening {
                WindowPage(id:84,who:person.companion.rawValue,words:[1:"上次"+place+"不舒服\n今天还疼吗？"]) { key in
                    if key == "不疼了" { symptomsResolved = true; showBody() }
                    else { screen = .home }
                }
            } else { Color.clear.onAppear { screen = .home } }
        case .workout:
            if let workout { WorkoutView(workout: workout, finished: finished) }
        case .continueWorkout:
            if let workout {
                WindowPage(id:64,who:person.companion.rawValue,words:[0:"刚才练到\(workout.timer.placeName.replacingOccurrences(of: "俯卧撑", with: ""))\n接着练吗？"]) { key in
                    if key == "不练了" { workout.askToEnd() } else { workout.resume() }
                    settle()
                }
            }
        case let .checkIn(session, mountain):
            CheckInView(session: session, mountain: mountain, returnHome: { screen = .home }, say: say, hush: { speech.silence() }) {
                if let move = session.completedSupport, !gate.allows(move) { screen = .stable(session,move) }
                else { screen = .completed(session) }
            }
        case let .completed(session):
            CompletionView(session: session) { screen = reminderAsked ? .home : .askReminder }
        case .askReminder:
            ReminderPage { reminderAsked = true; screen = .home }
        case let .message(title, text):
            MessagePage(title: title, text: text) {
                Button("好的") { screen = .home }.buttonStyle(.main(.enamel))
            }
        }
    }

    private var lastTimePage: some View {
        WindowPage(id:65,who:person.companion.rawValue) { key in
            // Chest pain or dizziness is never sent home without the advice. 还是不舒服 there leads to the 120 button.
            if key.hasPrefix("胸口") { screen = MVP.healthScreening ? .review : .unwell(duringWorkout: true) }
            else if key.hasPrefix("已经好了") { symptomsResolved = true; showBody() }
            else { screen = .home }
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
                screen = .message("这部手机已经接上家里人了", "先不用再接。要换的话，请家里人帮忙。")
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
        ageAnswer = nil
        symptomsResolved = false
        guard MVP.healthScreening else { return proceed() }
        switch person.screening {
        case .doctorConfirmed: proceed()
        case .needsDoctor: if person.needsAgeCheck() { screen = .doctor } else { proceed() }
        default: if person.needsAgeCheck() { screen = .age(fromSettings: false) } else { proceed() }
        }
    }

    private func answer(_ answer: Person.Screening, _ fromSettings: Bool) {
        person.screening = answer
        // At 69 the yearly date starts when the reminder is read, not when the button is pressed.
        retryScreening = { self.answer(answer, fromSettings) }
        guard saveAge(answer == .under69 ? .now : nil) else { return }
        if fromSettings { screen = .settings } else if answer == .needsDoctor { ageAnswer = nil; screen = .doctor } else {
            ageAnswer = "还没满 69 岁"
            proceed()
        }
    }

    private func stampAge() -> Bool {
        retryScreening = { if stampAge() { proceed() } }
        return saveAge(.now)
    }

    private func saveAge(_ date: Date?) -> Bool {
        person.screenedAt = date
        do { try context.save(); retryScreening = nil; return true } catch {
            context.rollback()
            screeningSaveFailed = true
            return false
        }
    }

    private func proceed() {
        if workout != nil { screen = .continueWorkout; return }
        if TrainingLog(person).trained(on: Today.now) { screen = .trainedToday } else { checkLastTime() }
    }

    /// Asked before anyone moves a chair. Only red flags lead to the doctor page.
    private func checkLastTime() {
        switch symptomsResolved ? .fine : person.lastTime {
        case .review: screen = MVP.healthScreening ? .review : .previousStop
        case .previousStop: screen = .previousStop
        case let .sore(place):
            if MVP.healthScreening { screen = .sore(place) } else { symptomsResolved = true; showBody() }
        case .fine: showBody()
        }
    }

    private func showBody() {
        guard MVP.healthScreening else { return showPlace() }
        screen = .body
        say(CoachScript.body)
    }

    private func showPlace() {
        screen = .place
        say(CoachScript.place)
    }

    private func say(_ line: CoachScript.Line) {
        guard !WorkoutSpeech.muted else { return }
        speech.speak(.line(line.text, line.priority), id: line.id)
    }

    private func makeController() -> WorkoutController {
        #if DEBUG
        let defaults = Demo.isActive ? Demo.defaults : .standard
        #else
        let defaults = UserDefaults.standard
        #endif
        return WorkoutController(person: person, context: context, defaults: defaults, say: { say($0) }, hush: { speech.silence() })
    }

    private var localDefaults: UserDefaults {
        #if DEBUG
        if Demo.isActive { return Demo.defaults }
        #endif
        return .standard
    }

    private var gate: CompanionGate { CompanionGate.read(person,defaults:localDefaults) }

    private func record(_ move: SupportedMove, _ stable: Bool) {
        var value = gate
        value.answer(move,stable:stable)
        value.save(person,defaults:localDefaults)
    }

    private func begin(_ accompanied: SupportedMove? = nil) {
        let controller = makeController()
        do {
            try controller.prepare(symptomsResolved:symptomsResolved,accompanied:accompanied)
            workout = controller
            screen = .workout
        } catch {
            // A plan that will not load is our fault, not a symptom.
            if !symptomsResolved, person.lastTime != .fine { checkLastTime() } else {
                screen = .message("这次没能开始", "不怪您。回首页，再点一次“开始练”。")
            }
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
                screen = .checkIn(session, mountain: workout.timer.mountain)
            } else {
                screen = .home
            }
        case .unsaved: screen = landing
        case .nothingRecorded: screen = .message("没关系，下次再来", "")
        case .discomfort: screen = .unwell(duringWorkout: true)
        case let .expired(recorded):
            screen = .message("隔得有点久", recorded ? "今天就练到这里。已经记下了。" : "下次从头来。")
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
        if controller.outcome != nil || controller.saveFailed { settle() } else if person.mayTrain { screen = .continueWorkout } else { start() }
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
    @State private var offline: Bool = {
        #if DEBUG
        if Demo.name == "offlineVideo" { return true }
        #endif
        return false
    }()

    var body: some View {
        WindowPage(id:offline ? 88 : 89, words:offline ? [:] : [2:"看完点左上角的小字“硬朗”\n就回到这里"]) { key in
            guard key == "打开视频" else { return back() }
            Task {
                if await Self.isOffline() { offline = true; return }
                openURL(URL(string: "https://www.bilibili.com/video/BV1JigWzGEjA")!)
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
