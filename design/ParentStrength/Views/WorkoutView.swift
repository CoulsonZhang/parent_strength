import AVFoundation
import SwiftUI

/// What the player shows for the current moment. Pure, so every phase can be checked in tests.
struct PlayerScene: Equatable {
    var top: String
    /// Shown on the pause screen, not while moving.
    var position: String?
    /// The repetition the voice is counting, and what to do now. The only number on screen while they are set.
    var rep: Int?
    var action: String?
    var name: String
    var hint: String
    var side: String?
    var image: String?
    var mirrored = false
    var active: Bool
    var isPreparation = false

    init(_ timer: WorkoutTimer) {
        let elapsed = timer.elapsed
        let upcoming = timer.upcoming.map(ExerciseGuide.of)
        switch timer.current?.phase {
        case .preparation, nil:
            (top, name, hint, active) = ("准备", "", "用力到有点累，还能说话就正好", false)
            isPreparation = true
        case let .work(round, exercise):
            let guide = ExerciseGuide.of(exercise)
            (top, name, active) = ("第 \(round) 轮", guide.name, true)
            position = Self.position(exercise, in: timer)
            hint = (elapsed / 15) % 2 == 0 ? guide.amount : guide.hint
            image = guide.image
            if let pace = timer.pace {
                side = pace.side?.rawValue
                hint = timer.restUntil != nil ? "慢慢收好，歇一歇" : pace.rep == nil ? pace.hint : guide.hint
                if timer.restUntil == nil { (rep, action) = (pace.rep, pace.action) }
                if timer.restUntil != nil { active = false; image = nil }
                if pace.side == .switching { image = nil }
                mirrored = guide.mirrorOnSwitch && pace.side == .left
            } else if guide.bothSides {
                mirrored = guide.mirrorOnSwitch && elapsed >= 20
                if (20..<25).contains(elapsed) { hint = "放稳哑铃，再换手" }
                side = elapsed >= 20 ? "换左边" : "先练右边"
            }
        case .transition:
            (top, name, hint, active) = ("换动作", upcoming?.name ?? "", upcoming?.setup ?? "", false)
            if timer.previousWasWeighted && elapsed < 5 { hint = "先放稳哑铃，再准备下一项" }
            position = timer.upcoming.flatMap { Self.position($0, in: timer) }
            image = upcoming?.image
        case .rest where elapsed < 30:
            (top, name, hint, active) = ("第 1 轮做完了", "歇一歇", "坐下来，喝口水", false)
            if elapsed < 6 && timer.previousWasWeighted { hint = "先放稳哑铃，再坐下" }
        case .rest:
            (top, name, hint, active) = ("准备第 2 轮", upcoming?.name ?? "", upcoming?.setup ?? "", false)
            image = upcoming?.image
        case .warmup, .cooldown:
            let warming = timer.current?.phase == .warmup
            guard let step = timer.smallMoveIndex else {
                (top, name, hint, active) = ("准备第 1 个动作", upcoming?.name ?? "", upcoming?.setup ?? "", false)
                image = upcoming?.image
                return
            }
            let moves = timer.current?.moves ?? (warming ? SmallMove.warmup : SmallMove.cooldown)
            (top, name, hint, active) = (warming ? "热身" : "放松", moves[step].name, moves[step].hint, true)
            position = "第 \(step + 1) 个，共 \(moves.count) 个"
            if timer.current?.moves != nil { action = moves[step].instruction(Int(timer.smallMoveTime(moves[step], at: Double(elapsed % SmallMove.seconds)))) }
            else if !warming && step == 0 { hint = "放稳哑铃，空手慢慢走" }
        }
    }

    private static func position(_ exercise: Exercise, in timer: WorkoutTimer) -> String? {
        let ids = timer.intervals.compactMap { interval -> String? in
            if case let .work(1, item) = interval.phase { return item.id }
            return nil
        }
        return ids.firstIndex(of: exercise.id).map { "第 \($0 + 1) 个，共 \(ids.count) 个" }
    }
}

/// Routes between training, paused, end confirmation and save retry.
struct WorkoutView: View {
    let workout: WorkoutController
    let finished: (WorkoutController.Outcome) -> Void

    var body: some View {
        content
            .task { await run() }
            .onReceive(NotificationCenter.default.publisher(for: AVAudioSession.interruptionNotification)
                .receive(on: RunLoop.main), perform: interrupted)
            .onReceive(NotificationCenter.default.publisher(for: AVAudioSession.routeChangeNotification)
                .receive(on: RunLoop.main), perform: routeChanged)
            .onChange(of: workout.stage, initial: true) { _, stage in
                UIApplication.shared.isIdleTimerDisabled = stage == .training || stage == .resuming
            }
            .onDisappear { UIApplication.shared.isIdleTimerDisabled = false }
            .accessibilityAction(.magicTap) {
                if workout.stage == .training { workout.pause() } else { workout.resume() }
            }
    }

    @ViewBuilder
    private var content: some View {
        if workout.saveFailed && workout.outcome == nil {
            RetryPage(retry:workout.retrySave,home:{ workout.leaveUnsaved() })
        } else {
            switch workout.stage {
            case .training: PlayerView(workout: workout)
            case .resuming: countIn
            case .paused:
                WindowPage(id:workout.canUndo ? 31 : 30,who:workout.person.companion.rawValue,words:workout.canUndo ? [:] : pausedTitle) { key in
                    switch key {
                    case "接着练": workout.resume()
                    case "不练了": workout.askToEnd()
                    case "退回去，还是做吧": workout.undoSkip()
                    case "身体不舒服": workout.askIfUnwell()
                    default: break
                    }
                }
                .modifier(TapGuard()).id(workout.canUndo)
            case .confirmingEnd: confirmEnd.modifier(TapGuard())
            case .confirmingUnwell:
                UnwellCheckView(who: workout.person.companion.rawValue, hush: workout.quiet, confirm: workout.reportDiscomfort, back: workout.notUnwell)
            }
        }
    }

    private func run() async {
        workout.start()
        while !Task.isCancelled {
            if let outcome = workout.outcome { return finished(outcome) }
            do { try await Task.sleep(for: .milliseconds(100)) } catch { return }
            #if DEBUG
            if Demo.touring || Demo.isActive && UserDefaults.standard.bool(forKey:"freezeFrame") { continue }
            #endif
            workout.tick()
        }
    }

    private func interrupted(_ note: Notification) {
        let kind = note.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt
        if kind == AVAudioSession.InterruptionType.began.rawValue { workout.pause(.left) }
    }

    private func routeChanged(_ note: Notification) {
        let reason = note.userInfo?[AVAudioSessionRouteChangeReasonKey] as? UInt
        if reason == AVAudioSession.RouteChangeReason.oldDeviceUnavailable.rawValue { workout.pause(.audioLost) }
    }

    /// The training page, holding still while the voice counts down.
    private var countIn: some View {
        WindowPage(id:21,who:workout.person.companion.rawValue,words:[0:"准备好，接着练",2:"\(workout.resumeCount)"],
                   growth:workout.timer.mountain,pose:workout.timer.startPose) { _ in workout.pause() }
    }

    private var pausedTitle: [Int: String] {
        switch workout.pauseReason {
        case .tapped: [:]
        case .left: [0: "刚才停在这里"]
        case .audioLost: [0: "声音断开了"]
        }
    }

    private var confirmEnd: some View {
        WindowPage(id:96,who:workout.person.companion.rawValue, disabled:workout.canSkipPaused ? [] : ["只是这个动作"]) { key in
            if key == "身体不舒服" { workout.askIfUnwell() }
            else if key == "今天都不练了" { workout.endEarly() }
            else { workout.stopChoice(skip:key == "只是这个动作") }
        }
    }
}

struct PlayerView: View {
    let workout: WorkoutController
    // Read here: TrainingWindow is only used as a value on this page, so its own setting is never filled in.
    @Environment(\.accessibilityReduceMotion) private var reduce
    @State private var volumeLow = false

    var body: some View {
        let scene = PlayerScene(workout.timer)
        let window = TrainingWindow(timer:workout.timer,scene:scene,showCoach:true,volumeLow:volumeLow)
        let id = layout(scene)
        let timer = workout.timer
        let hidden = (timer.change != nil && timer.countdown > 3) || timer.previewsSmallMove
        WindowPage(id:id,who:workout.person.companion.rawValue,
                   words:Self.words(timer,scene,cue:window.cue,layout:id),
                   growth:reduce ? floor(timer.displayMountain * 16) / 16 : timer.displayMountain,
                   pose:timer.pose(reduced:reduce) ?? resting,
                   hides:{ hidden && ($0.index ?? 0) >= 2 },
                   controls:AnyView(TrainingGuide(timer:timer).allowsHitTesting(false)),
                   pulse:timer.breathTime ?? (timer.change == .breathe ? timer.preciseTime-3 : nil),
                   watchPreview:timer.change == .watch,
                   secondsLeft:scene.rep == nil ? timer.holdSeconds ?? timer.visibleCountdown : nil) { _ in workout.pause() }
        .foregroundStyle(Color.ink)
        .background(Color.page.ignoresSafeArea())
        .sensoryFeedback(.impact(weight: .heavy), trigger: scene.name)
        .modifier(TapGuard())
        .task {
            while !Task.isCancelled {
                #if DEBUG
                if Demo.isActive { volumeLow = Demo.name == "low"; return }
                #endif
                volumeLow = AVAudioSession.sharedInstance().outputVolume < 0.3
                try? await Task.sleep(for: .seconds(1))
            }
        }
    }

    /// The instruction and the one number on the page. The unit is drawn by the layout: 秒 for time, 次 for repetitions.
    static func words(_ timer: WorkoutTimer, _ scene: PlayerScene, cue: String, layout id: Int) -> [Int: String] {
        let number = scene.rep ?? timer.holdSeconds ?? timer.visibleCountdown
        return [0: cue, id == 29 ? 4 : scene.rep != nil ? 3 : 2: String(number)]
    }

    /// Between two movements there is no frame to play: stand ready with the next hand, or sit when resting.
    private var resting: String {
        guard case let .work(_,exercise) = workout.timer.current?.phase, workout.timer.restUntil == nil else { return "sit" }
        if exercise.id == "row" { return "row_left_0" }
        return exercise.dose?.movement == .stationary ? "hold_left" : "march"
    }

    private func layout(_ scene: PlayerScene) -> Int { Self.layout(workout.timer, scene, volumeLow: volumeLow) }
    static func layout(_ timer: WorkoutTimer, _ scene: PlayerScene, volumeLow: Bool) -> Int {
        if scene.isPreparation { return 12 }
        if scene.rep != nil && volumeLow { return 29 }
        switch timer.current?.phase {
        case .rest: return 28
        case .transition: return 21
        case let .work(_,exercise):
            guard scene.rep != nil else { return 27 }
            return ["wallPush":23,"row":24,"wallHinge":25,"hinge":25,"heelRaise":26][exercise.id] ?? 22
        case .cooldown: return 28
        default: return 20
        }
    }

    private func countdown(_ size: CGFloat) -> some View {
        // Every number names its unit, so seconds are never read as repetitions.
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            Text("\(workout.timer.visibleCountdown)").font(.system(size: size, weight: .bold).monospacedDigit())
            Text("秒").type(34, .bold, cap: 40)
        }
        .lineLimit(1)
        .minimumScaleFactor(0.7)
        // Digits have no descenders, so the default line height wastes space.
        .frame(height: size * 0.96)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("还剩 \(workout.timer.visibleCountdown) 秒")
    }

    private func preparation(_ scene: PlayerScene) -> some View {
        VStack(spacing: 14) {
            Text("有这些情况，马上停").type(34, .bold, cap: 44)
            Grid(horizontalSpacing: 28, verticalSpacing: 8) {
                GridRow { stopSign("胸口痛"); stopSign("喘不上气") }
                GridRow { stopSign("头晕"); stopSign("关节特别疼") }
            }
            countdown(120)
            Text(volumeLow ? "声音有点小，按侧面的音量键调大" : scene.hint)
                .type(24, .semibold, cap: 32)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private func stopSign(_ text: String) -> some View {
        Text(text).type(28, .semibold, cap: 36).foregroundStyle(Color.warning)
            .lineLimit(1).minimumScaleFactor(0.7)
    }
}

/// The only button while moving: large, alone, always in the same place.
struct PauseButton: View {
    let action: () -> Void
    var body: some View {
        Button(action: action) { Label("暂停", systemImage: "pause.fill") }
            .buttonStyle(BigButton(kind: .filled(.enamel), height: 100, size: 38, cap: 48))
    }
}

private extension Interval.Phase {
    /// Only offer to hide pictures where one would be showing.
    var hasPicture: Bool {
        switch self {
        case let .work(_, exercise): exercise.id == "tandem" || ExerciseGuide.of(exercise).image != nil
        case .transition, .warmup, .cooldown: true
        default: false
        }
    }
}
