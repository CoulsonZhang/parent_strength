import AudioToolbox
import AVFoundation
import Network
import SwiftData
import SwiftUI

/// One straight path through the app. Screens replace each other, so there is no swipe-back to discover.
struct RootView: View {
    enum Screen {
        case home, calendar, video, family
        case trainedToday(Person.Role), place(Person.Role), body(Person.Role)
        case unwell(duringWorkout: Bool)
        case workout, continueWorkout
        case checkIn(WorkoutSession, CheckIn.Completion), completed(WorkoutSession), askReminder
        case message(String, String)

        var key: String { String(describing: self).components(separatedBy: "(")[0] }
    }

    @Environment(\.modelContext) private var context
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @AppStorage("reminderAsked") private var reminderAsked = false
    @Query private var sessions: [WorkoutSession]
    @StateObject private var speech = WorkoutSpeech()
    @State private var screen = Screen.home
    @State private var workout: WorkoutController?

    var body: some View {
        content
            .modifier(TapGuard())
            .id(screen.key)
            .transition(.opacity)
            .animation(reduceMotion ? nil : .easeInOut(duration: 0.2), value: screen.key)
            .preferredColorScheme(.light)
            .onAppear(perform: launch)
            .onChange(of: scenePhase) { _, phase in phaseChanged(phase) }
    }

    @ViewBuilder
    private var content: some View {
        switch screen {
        case .home:
            HomeView(choose: choose, openCalendar: { screen = .calendar }, openFamily: { screen = .family })
        case .calendar:
            CalendarView(back: { screen = .home }, openVideo: { screen = .video })
        case .video:
            VideoView { screen = .calendar }
        case .family:
            MessagePage(title: "这里是给家人看的", text: "这个页面还在做。要训练，点下面的按钮。") {
                Button("回到训练首页") { screen = .home }.buttonStyle(.main(.neutral))
            }
        case let .trainedToday(role):
            MessagePage(title: "今天已经练过了", text: "肌肉也要休息，过一两天再练更好。") {
                Button("还想再练一次") { showPlace(role) }.buttonStyle(.second()).padding(.bottom, 8)
                Button("好，今天休息") { screen = .home }.buttonStyle(.main(role.color))
            }
        case let .place(role):
            PlaceCheckView(role: role, back: { speech.silence(); screen = .home },
                           next: { speech.silence(); screen = .body(role) })
        case let .body(role):
            BodyCheckView(role: role, back: { showPlace(role) }, unwell: { screen = .unwell(duringWorkout: false) },
                          start: { begin(role) })
        case let .unwell(duringWorkout):
            StopAndRestView(duringWorkout: duringWorkout) { screen = .home }
        case .workout:
            if let workout { WorkoutView(workout: workout, finished: finished) }
        case .continueWorkout:
            if let workout {
                MessagePage(title: "刚才练到\(workout.timer.placeName)，接着练吗？") {
                    Button("不练了") {
                        workout.endEarly()
                        settle()
                    }
                    .buttonStyle(.second()).padding(.bottom, 8)
                    Button("接着练") {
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
            MessagePage(title: "要不要提醒您下次训练？", text: "每周二、周五上午 9 点提醒一次。") {
                Button("不用了") { reminderAsked = true; screen = .home }.buttonStyle(.second()).padding(.bottom, 8)
                Button("好，提醒我") {
                    reminderAsked = true
                    screen = .home
                    Task { await Reminders.enable() }
                }
                .buttonStyle(.main(.neutral))
            }
        case let .message(title, text):
            MessagePage(title: title, text: text) {
                Button("好的") { screen = .home }.buttonStyle(.main(.neutral))
            }
        }
    }

    private func role(of session: WorkoutSession) -> Person.Role {
        session.person.flatMap { Person.Role(rawValue: $0.roleKey) } ?? .father
    }

    private func choose(_ role: Person.Role) {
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

    private func begin(_ role: Person.Role) {
        workout = makeController(role)
        screen = .workout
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
        case .nothingRecorded: screen = .message("没关系，下次再来", "")
        case .discomfort: screen = .unwell(duringWorkout: true)
        case let .expired(recorded):
            screen = .message("隔得有点久", recorded ? "今天就练到这。已经记下了。" : "下次从头来。")
        }
        self.workout = nil
    }

    private func launch() {
        guard workout == nil, case .home = screen else { return }
        #if DEBUG
        if Demo.isActive {
            Demo.open(context: context, make: makeController) { workout = $1; screen = $0 }
            return
        }
        #endif
        guard let progress = WorkoutProgress.load() else { return }
        let controller = makeController(progress.role)
        guard controller.restore(progress) else { return WorkoutProgress.clear() }
        workout = controller
        controller.expireIfNeeded()
        if controller.outcome != nil || controller.saveFailed { settle() } else { screen = .continueWorkout }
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
            MessagePage(title: "现在没有网，看不了视频", text: "训练不用网，可以照常练。") {
                Button("好的", action: back).buttonStyle(.main(.neutral))
            }
        } else {
            MessagePage(title: "要打开哔哩哔哩看视频", text: "看完点屏幕左上角的“‹ 返回”，就能回到这里。") {
                Button("不看了", action: back).buttonStyle(.second()).padding(.bottom, 8)
                Button("打开视频") {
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
