import AVFoundation
import SwiftUI

/// What the player shows for the current moment. Pure, so every phase can be checked in tests.
struct PlayerScene: Equatable {
    var top: String
    var position: String?
    var name: String
    var hint: String
    var side: String?
    var next: String?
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
            position = Self.position(exercise)
            hint = (elapsed / 15) % 2 == 0 ? guide.amount : guide.hint
            next = Self.nextWork(after: timer)
            image = guide.image
            if guide.bothSides {
                mirrored = elapsed >= 20
                side = mirrored ? "换左边" : "先练右边"
            }
        case .transition:
            (top, name, hint, active) = ("换动作", upcoming?.name ?? "", upcoming?.setup ?? "", false)
            position = timer.upcoming.flatMap(Self.position)
            image = upcoming?.image
        case .rest where elapsed < 30:
            (top, name, hint, active) = ("第 1 轮做完了", "歇一歇", "坐下来，喝口水", false)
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
            let moves = warming ? SmallMove.warmup : SmallMove.cooldown
            (top, name, hint, active) = (warming ? "热身" : "放松", moves[step].name, moves[step].hint, true)
            position = "第 \(step + 1) 个，共 \(moves.count) 个"
            next = step + 1 < moves.count ? moves[step + 1].name : warming ? upcoming?.name : nil
        }
    }

    private static func position(_ exercise: Exercise) -> String? {
        BeginnerV1.exercises.firstIndex(of: exercise).map { "第 \($0 + 1) 个，共 \(BeginnerV1.exercises.count) 个" }
    }

    private static func nextWork(after timer: WorkoutTimer) -> String? {
        guard timer.index + 1 < timer.intervals.count else { return nil }
        switch timer.intervals[timer.index + 1].phase {
        case .rest: return "歇一歇"
        case .cooldown: return "放松"
        default: return timer.upcoming.map { ExerciseGuide.of($0).name }
        }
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
            MessagePage(title: "还没记好，请再点一次") {
                Button("再试一次") { workout.retrySave() }.buttonStyle(.main(workout.role.color))
            }
        } else {
            switch workout.stage {
            case .training: PlayerView(workout: workout)
            case .resuming: countIn
            case .paused: paused.modifier(TapGuard())
            case .confirmingEnd: confirmEnd.modifier(TapGuard())
            }
        }
    }

    private func run() async {
        workout.start()
        while !Task.isCancelled {
            if let outcome = workout.outcome { return finished(outcome) }
            do { try await Task.sleep(for: .milliseconds(100)) } catch { return }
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

    private var countIn: some View {
        Page(background: .resting) { height in
            VStack(spacing: 12) {
                Text("站好，马上继续").type(34, .bold)
                Text("\(workout.resumeCount)")
                    .font(.system(size: 200, weight: .bold).monospacedDigit())
                Text(workout.timer.placeName).type(34, .bold, cap: 48)
            }
            .frame(minHeight: height)
        } footer: {
            Button("暂停") { workout.pause() }.buttonStyle(.main(workout.role.color))
        }
    }

    private var paused: some View {
        let title = switch workout.pauseReason {
        case .tapped: "先歇一会儿"
        case .left: "刚才停在这里"
        case .audioLost: "声音断开了"
        }
        return Page(background: .resting) { _ in
            VStack(spacing: 16) {
                Heading(title)
                Note("停在：\(workout.timer.placeName)，还剩 \(workout.timer.visibleCountdown) 秒")
                Button("接着练") { workout.resume() }
                    .buttonStyle(.main(workout.role.color, height: 100))
                    .padding(.top, 20)
                Button("今天就练到这") { workout.askToEnd() }.buttonStyle(.second())
            }
            .padding(.top, 40)
        } footer: {
            Button { workout.reportDiscomfort() } label: {
                Label("身体不舒服", systemImage: "exclamationmark.triangle.fill")
            }
            .buttonStyle(.danger)
        }
    }

    private var confirmEnd: some View {
        MessagePage(title: "今天就练到这里吗？", background: .resting) {
            Button("结束训练") { workout.endEarly() }.buttonStyle(.second()).padding(.bottom, 8)
            Button("接着练") { workout.resume() }.buttonStyle(.main(workout.role.color))
        }
    }
}

struct PlayerView: View {
    let workout: WorkoutController
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var volumeLow = false
    @State private var skipReady = true

    var body: some View {
        let scene = PlayerScene(workout.timer)
        GeometryReader { space in
            let width = space.size.width
            // A missing picture falls back to the no-picture layout without touching the saved choice.
            let artwork = scene.image.flatMap { UIImage(named: $0 + "_start") == nil ? nil : $0 }
            let showsImages = artwork != nil && workout.person.showExerciseImages
            VStack(spacing: 0) {
                header(scene, hasArtwork: artwork != nil)
                Spacer(minLength: 0)
                if scene.isPreparation {
                    preparation(scene)
                } else {
                    if let artwork, showsImages {
                        ExerciseImages(name: artwork, hint: scene.hint, mirrored: scene.mirrored,
                                       size: width < 375 ? 110 : width < 390 ? 150 : 160)
                        Spacer(minLength: 0)
                    }
                    Text(scene.name)
                        .font(.system(size: showsImages || width < 375 ? 56 : 64, weight: .bold))
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                        .accessibilityAddTraits(.isHeader)
                    if let side = scene.side { Text(side).type(28, .bold, cap: 36).foregroundStyle(workout.role.color) }
                    countdown(showsImages ? 120 : width < 390 ? 200 : 240)
                    Text(scene.hint)
                        .type(28, .semibold, cap: 36)
                        .lineLimit(2)
                        .minimumScaleFactor(0.8)
                        .multilineTextAlignment(.center)
                    if let next = scene.next, !workout.canUndo, showsNext(scene, width: width, images: showsImages) {
                        Text("下一个：\(next)").type(24, cap: 32).modifier(SoftText()).padding(.top, 4)
                    }
                }
                Spacer(minLength: 0)
                controls
            }
            .padding(.horizontal, 20)
            .animation(reduceMotion ? nil : .easeInOut(duration: 0.2), value: showsImages)
        }
        .foregroundStyle(Color.ink)
        .background((scene.active ? workout.role.paleColor : .resting).ignoresSafeArea())
        .sensoryFeedback(.impact(weight: .heavy), trigger: scene.name)
        .modifier(TapGuard())
        .task {
            while !Task.isCancelled {
                volumeLow = AVAudioSession.sharedInstance().outputVolume < 0.3
                try? await Task.sleep(for: .seconds(1))
            }
        }
    }

    private func showsNext(_ scene: PlayerScene, width: CGFloat, images: Bool) -> Bool {
        guard images else { return true }
        return width >= 390 || (width >= 375 && scene.side == nil)
    }

    private func header(_ scene: PlayerScene, hasArtwork: Bool) -> some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 2) {
                Text(scene.top).type(24, .bold, cap: 32)
                if let position = scene.position { Text(position).type(24, cap: 32) }
            }
            .accessibilityElement(children: .combine)
            Spacer(minLength: 8)
            if hasArtwork {
                let shown = workout.person.showExerciseImages
                Button(shown ? "隐藏图" : "显示图") { workout.toggleImages() }
                    .buttonStyle(BigButton(kind: .outline, height: 60, size: 24, cap: 28))
                    .frame(width: 104)
                    .accessibilityLabel(shown ? "隐藏动作图" : "显示动作图")
            }
        }
        .frame(minHeight: 64, alignment: .top)
        .padding(.top, 4)
    }

    private func countdown(_ size: CGFloat) -> some View {
        Text("\(workout.timer.visibleCountdown)")
            .font(.system(size: size, weight: .bold).monospacedDigit())
            .lineLimit(1)
            .minimumScaleFactor(0.7)
            // Digits have no descenders, so the default line height wastes space.
            .frame(height: size * 0.92)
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

    private var controls: some View {
        VStack(spacing: 16) {
            if workout.canUndo {
                Button("退回去做") { workout.undoSkip() }
                    .buttonStyle(.second(height: 60))
                    .modifier(TapGuard())
            }
            GeometryReader { space in
                HStack(spacing: 16) {
                    Button("暂停") { workout.pause() }.buttonStyle(.main(workout.role.color))
                    if workout.timer.canSkip {
                        Button("跳过") {
                            guard skipReady else { return }
                            skipReady = false
                            workout.skip()
                            Task {
                                try? await Task.sleep(for: .milliseconds(500))
                                skipReady = true
                            }
                        }
                        .buttonStyle(BigButton(kind: .outline))
                        .frame(width: (space.size.width - 16) / 3)
                    }
                }
            }
            .frame(height: 80)
        }
        .padding(.bottom, 16)
    }
}

/// Start position on the left, effort on the right. Mirrored in place for the left side.
struct ExerciseImages: View {
    let name: String
    let hint: String
    let mirrored: Bool
    let size: CGFloat

    var body: some View {
        HStack(spacing: 4) {
            card("_start")
            Image(systemName: "chevron.right").font(.system(size: 20, weight: .bold))
            card("_effort")
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("动作图：\(hint)")
        .allowsHitTesting(false)
    }

    private func card(_ suffix: String) -> some View {
        Image(name + suffix)
            .resizable()
            .scaledToFit()
            .scaleEffect(x: mirrored ? -1 : 1)
            .frame(width: size, height: size)
            .background(Color.page)
            .clipShape(RoundedRectangle(cornerRadius: 16))
    }
}
