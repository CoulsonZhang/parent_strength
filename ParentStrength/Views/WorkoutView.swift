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
            (top, name, hint, active) = ("\u{51c6}\u{5907}", "", "\u{7528}\u{529b}\u{5230}\u{6709}\u{70b9}\u{7d2f}\u{ff0c}\u{8fd8}\u{80fd}\u{8bf4}\u{8bdd}\u{5c31}\u{6b63}\u{597d}", false)
            isPreparation = true
        case let .work(round, exercise):
            let guide = ExerciseGuide.of(exercise)
            (top, name, active) = ("\u{7b2c} \(round) \u{8f6e}", guide.name, true)
            position = Self.position(exercise, in: timer)
            hint = (elapsed / 15) % 2 == 0 ? guide.amount : guide.hint
            next = Self.nextWork(after: timer)
            image = guide.image
            if let pace = timer.pace {
                side = pace.side?.rawValue
                hint = timer.restUntil == nil ? pace.hint : "慢慢收好，歇一歇"
                if timer.restUntil != nil { active = false; image = nil }
                if pace.side == .switching { image = nil }
                mirrored = guide.mirrorOnSwitch && pace.side == .left
            } else if guide.bothSides {
                mirrored = guide.mirrorOnSwitch && elapsed >= 20
                if (20..<25).contains(elapsed) { hint = "\u{653e}\u{7a33}\u{54d1}\u{94c3}\u{ff0c}\u{518d}\u{6362}\u{624b}" }
                side = elapsed >= 20 ? "\u{6362}\u{5de6}\u{8fb9}" : "\u{5148}\u{7ec3}\u{53f3}\u{8fb9}"
            }
        case .transition:
            (top, name, hint, active) = ("\u{6362}\u{52a8}\u{4f5c}", upcoming?.name ?? "", upcoming?.setup ?? "", false)
            if timer.previousWasWeighted && elapsed < 5 { hint = "先放稳哑铃，再准备下一项" }
            position = timer.upcoming.flatMap { Self.position($0, in: timer) }
            image = upcoming?.image
        case .rest where elapsed < 30:
            (top, name, hint, active) = ("\u{7b2c} 1 \u{8f6e}\u{505a}\u{5b8c}\u{4e86}", "\u{6b47}\u{4e00}\u{6b47}", "\u{5750}\u{4e0b}\u{6765}\u{ff0c}\u{559d}\u{53e3}\u{6c34}", false)
            if elapsed < 6 { hint = "先放稳哑铃，再坐下" }
        case .rest:
            (top, name, hint, active) = ("\u{51c6}\u{5907}\u{7b2c} 2 \u{8f6e}", upcoming?.name ?? "", upcoming?.setup ?? "", false)
            image = upcoming?.image
        case .warmup, .cooldown:
            let warming = timer.current?.phase == .warmup
            guard let step = timer.smallMoveIndex else {
                (top, name, hint, active) = ("\u{51c6}\u{5907}\u{7b2c} 1 \u{4e2a}\u{52a8}\u{4f5c}", upcoming?.name ?? "", upcoming?.setup ?? "", false)
                image = upcoming?.image
                return
            }
            let moves = warming ? SmallMove.warmup : SmallMove.cooldown
            (top, name, hint, active) = (warming ? "\u{70ed}\u{8eab}" : "\u{653e}\u{677e}", moves[step].name, moves[step].hint, true)
            position = "\u{7b2c} \(step + 1) \u{4e2a}\u{ff0c}\u{5171} \(moves.count) \u{4e2a}"
            if !warming && step == 0 { hint = "放稳哑铃，空手慢慢走" }
            next = step + 1 < moves.count ? moves[step + 1].name : warming ? upcoming?.name : nil
        }
    }

    private static func position(_ exercise: Exercise, in timer: WorkoutTimer) -> String? {
        let ids = timer.intervals.compactMap { interval -> String? in
            if case let .work(1, item) = interval.phase { return item.id }
            return nil
        }
        return ids.firstIndex(of: exercise.id).map { "\u{7b2c} \($0 + 1) \u{4e2a}\u{ff0c}\u{5171} \(ids.count) \u{4e2a}" }
    }

    private static func nextWork(after timer: WorkoutTimer) -> String? {
        guard timer.index + 1 < timer.intervals.count else { return nil }
        switch timer.intervals[timer.index + 1].phase {
        case .rest: return "\u{6b47}\u{4e00}\u{6b47}"
        case .cooldown: return "\u{653e}\u{677e}"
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
            MessagePage(title: "\u{8fd8}\u{6ca1}\u{8bb0}\u{597d}\u{ff0c}\u{8bf7}\u{518d}\u{70b9}\u{4e00}\u{6b21}") {
                Button("\u{518d}\u{8bd5}\u{4e00}\u{6b21}") { workout.retrySave() }.buttonStyle(.main(workout.role.color))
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
                Text("\u{7ad9}\u{597d}\u{ff0c}\u{9a6c}\u{4e0a}\u{7ee7}\u{7eed}").type(34, .bold)
                Text("\(workout.resumeCount)")
                    .font(.system(size: 200, weight: .bold).monospacedDigit())
                Text(workout.timer.placeName).type(34, .bold, cap: 48)
            }
            .frame(minHeight: height)
        } footer: {
            Button("\u{6682}\u{505c}") { workout.pause() }.buttonStyle(.main(workout.role.color))
        }
    }

    private var paused: some View {
        let title = switch workout.pauseReason {
        case .tapped: "\u{5148}\u{6b47}\u{4e00}\u{4f1a}\u{513f}"
        case .left: "\u{521a}\u{624d}\u{505c}\u{5728}\u{8fd9}\u{91cc}"
        case .audioLost: "\u{58f0}\u{97f3}\u{65ad}\u{5f00}\u{4e86}"
        }
        return Page(background: .resting) { _ in
            VStack(spacing: 16) {
                Heading(title)
                Note("\u{505c}\u{5728}\u{ff1a}\(workout.timer.placeName)\u{ff0c}\u{8fd8}\u{5269} \(workout.timer.visibleCountdown) \u{79d2}")
                Button("\u{63a5}\u{7740}\u{7ec3}") { workout.resume() }
                    .buttonStyle(.main(workout.role.color, height: 100))
                    .padding(.top, 20)
                Button("\u{4eca}\u{5929}\u{5c31}\u{7ec3}\u{5230}\u{8fd9}") { workout.askToEnd() }.buttonStyle(.second())
            }
            .padding(.top, 40)
        } footer: {
            Button { workout.reportDiscomfort() } label: {
                Label("\u{8eab}\u{4f53}\u{4e0d}\u{8212}\u{670d}", systemImage: "exclamationmark.triangle.fill")
            }
            .buttonStyle(.danger)
        }
    }

    private var confirmEnd: some View {
        MessagePage(title: "\u{4eca}\u{5929}\u{5c31}\u{7ec3}\u{5230}\u{8fd9}\u{91cc}\u{5417}\u{ff1f}", background: .resting) {
            Button("\u{7ed3}\u{675f}\u{8bad}\u{7ec3}") { workout.endEarly() }.buttonStyle(.second()).padding(.bottom, 8)
            Button("\u{63a5}\u{7740}\u{7ec3}") { workout.resume() }.buttonStyle(.main(workout.role.color))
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
                    countdown(showsImages ? 110 : width < 390 ? 160 : 200)
                    Text(scene.hint)
                        .type(28, .semibold, cap: 36)
                        .lineLimit(2)
                        .minimumScaleFactor(0.8)
                        .multilineTextAlignment(.center)
                    if let next = scene.next, !workout.canUndo, showsNext(scene, width: width, images: showsImages) {
                        Text("\u{4e0b}\u{4e00}\u{4e2a}\u{ff1a}\(next)").type(24, cap: 32).modifier(SoftText()).padding(.top, 4)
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
                Button(shown ? "\u{9690}\u{85cf}\u{56fe}" : "\u{663e}\u{793a}\u{56fe}") { workout.toggleImages() }
                    .buttonStyle(BigButton(kind: .outline, height: 60, size: 24, cap: 28))
                    .frame(width: 104)
                    .accessibilityLabel(shown ? "\u{9690}\u{85cf}\u{52a8}\u{4f5c}\u{56fe}" : "\u{663e}\u{793a}\u{52a8}\u{4f5c}\u{56fe}")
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
            .accessibilityLabel("\u{8fd8}\u{5269} \(workout.timer.visibleCountdown) \u{79d2}")
    }

    private func preparation(_ scene: PlayerScene) -> some View {
        VStack(spacing: 14) {
            Text("\u{6709}\u{8fd9}\u{4e9b}\u{60c5}\u{51b5}\u{ff0c}\u{9a6c}\u{4e0a}\u{505c}").type(34, .bold, cap: 44)
            Grid(horizontalSpacing: 28, verticalSpacing: 8) {
                GridRow { stopSign("\u{80f8}\u{53e3}\u{75db}"); stopSign("\u{5598}\u{4e0d}\u{4e0a}\u{6c14}") }
                GridRow { stopSign("\u{5934}\u{6655}"); stopSign("\u{5173}\u{8282}\u{7279}\u{522b}\u{75bc}") }
            }
            countdown(120)
            Text(volumeLow ? "\u{58f0}\u{97f3}\u{6709}\u{70b9}\u{5c0f}\u{ff0c}\u{6309}\u{4fa7}\u{9762}\u{7684}\u{97f3}\u{91cf}\u{952e}\u{8c03}\u{5927}" : scene.hint)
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
            if let pace = workout.timer.pace, pace.side != .switching, workout.timer.restUntil == nil {
                Button("先歇一歇") { workout.restEarly() }.buttonStyle(.second(height: 60))
            } else if workout.canUndo {
                Button("\u{9000}\u{56de}\u{53bb}\u{505a}") { workout.undoSkip() }
                    .buttonStyle(.second(height: 60))
                    .modifier(TapGuard())
            }
            GeometryReader { space in
                HStack(spacing: 16) {
                    Button("\u{6682}\u{505c}") { workout.pause() }.buttonStyle(.main(workout.role.color))
                    if workout.timer.canSkip {
                        Button("\u{8df3}\u{8fc7}") {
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
        .accessibilityLabel("\u{52a8}\u{4f5c}\u{56fe}\u{ff1a}\(hint)")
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
