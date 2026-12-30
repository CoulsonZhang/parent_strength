import SwiftUI

private extension Dose.Movement {
    var artStem: String { self == .raise ? "heel" : rawValue }
}

extension WorkoutTimer {
    var mountain: Double {
        guard hasReachedRoundOne else { return 0 }
        let total = intervals.filter { if case .work = $0.phase { true } else { false } }.count
        return total == 0 ? 0 : min(1, 0.25 + 0.75 * guidedSets / Double(total))
    }

    // The same cursor drives the coach's words, the sun and the pose. No animation clock.
    func pose(reduced: Bool) -> String? {
        guard let current else { return nil }
        if restUntil != nil { return nil }
        let time = Double(current.seconds) - remaining / .seconds(1)
        if let step = smallMoveIndex, let moves = current.moves,
           let key = moves[step].motion ?? (current.phase == .warmup ? [0:"marchStep",3:"tableHinge",4:"stand.slow"][step] : nil) {
            return WindowMotion.pose(key, at: time - Double(step * SmallMove.seconds), reduced: reduced)
        }
        switch current.phase {
        case .preparation: return "sit"
        case .warmup where smallMoveIndex == 0: return "march"
        case .rest where elapsed < 30: return "sit"
        case .warmup where smallMoveIndex != nil: return nil
        case .transition, .warmup, .rest:
            if let next = upcoming, SupportedMove(rawValue:next.id) != nil {
                return WindowMotion.pose(next.id,at:0,reduced:false)
            }
            guard let next = upcoming, let dose = next.dose else { return nil }
            if next.id == "hinge" { return "freeHinge_0" }
            if dose.movement == .tandem {
                let fraction = min(1, max(0, (5 - remaining / .seconds(1)) / 5))
                return "tandem_right_" + String(reduced ? 8 : Int((fraction * 8).rounded()))
            }
            return dose.movement == .stationary ? "hold" : dose.movement.artStem + "_0"
        case let .work(_, exercise):
            if (exercise.id == "tandem" || SupportedMove(rawValue:exercise.id) != nil), restUntil == nil {
                return WindowMotion.pose(exercise.id, at: time, reduced: reduced)
            }
            guard restUntil == nil, let dose = exercise.dose, let pace, pace.side != .switching else { return nil }
            if dose.movement == .stationary { return pace.side == .left ? "hold_left" : "hold" }
            let stem = exercise.id == "hinge" ? "freeHinge" : (exercise.id == "row" && pace.side == .left ? "row_left" : dose.movement.artStem)
            let sideStart = pace.side == .left ? dose.sideSeconds + dose.switchSeconds : 0
            var offset = time - Double(sideStart + ((pace.rep ?? 1) - 1) * dose.secondsPerRep)
            for (index, beat) in dose.movement.beats.enumerated() {
                if offset < Double(beat.seconds) {
                    let t = max(0, offset / Double(beat.seconds))
                    let motion = reduced ? 1 : t * t * (3 - 2 * t)
                    let amount: Double
                    if index == 0 { amount = motion }
                    else if beat.word == "停" || beat.word == "停住" { amount = dose.movement == .stand ? 0 : 1 }
                    else { amount = 1 - motion }
                    return stem + "_" + String(Int((8 * amount).rounded()))
                }
                offset -= Double(beat.seconds)
            }
            return nil
        default: return nil
        }
    }
}

struct TrainingWindow: View {
    let timer: WorkoutTimer
    let scene: PlayerScene
    let showCoach: Bool
    let volumeLow: Bool
    @Environment(\.accessibilityReduceMotion) private var reduced

    #if DEBUG
    var reviewKey: String?
    #endif

    var pose: String? {
        #if DEBUG
        if let reviewKey { return WindowMotion.pose(reviewKey, at: Double(timer.current?.seconds ?? 0) - timer.remaining / .seconds(1), reduced: reduced) }
        #endif
        return timer.pose(reduced: reduced)
    }

    var cue: String {
        #if DEBUG
        if let reviewKey {
            switch reviewKey {
            case "toeTaps":
                if (20..<25).contains(timer.elapsed) { return "换脚" }
                if timer.elapsed % 5 >= 3 { return "收回来" }
                return timer.elapsed < 20 ? "右脚点旁边" : "左脚点旁边"
            case "sideSteps":
                if timer.elapsed >= 40 { return "站稳" }
                if timer.elapsed % 10 >= 8 { return "停住" }
                return timer.elapsed % 20 < 10 ? "往右一小步" : "往左一小步"
            default:
                let id = String(reviewKey.split(separator: ".").first ?? "")
                return ExerciseLibrary.byID[id]?.name ?? "审图"
            }
        }
        #endif
        if scene.isPreparation { return "坐好，马上开始" }
        if timer.restUntil != nil || timer.pace?.side == .switching { return scene.hint }
        if timer.pace?.rep == nil, let action = scene.action { return action }
        if case .rest = timer.current?.phase, timer.elapsed >= 6 && timer.elapsed < 30 { return "坐下歇一歇" }
        if case .transition = timer.current?.phase, timer.upcoming?.id == "chairStand" { return "坐到椅子上" }
        if case let .work(_,exercise) = timer.current?.phase {
            let hand = timer.pace?.side == .left ? "左手" : "右手"
            if exercise.id == "row", let action = scene.action { return hand + action }
            if exercise.dose?.movement == .stationary { return hand + "提稳" }
            return [scene.side, scene.action ?? scene.name].compactMap { $0 }.joined(separator: " ")
        }
        return scene.active ? scene.name : scene.hint
    }

    private var displayedCount: Int {
        #if DEBUG
        if reviewKey != nil { return timer.countdown }
        #endif
        return scene.rep ?? timer.visibleCountdown
    }

    var body: some View {
        let count = displayedCount
        let unit = scene.rep == nil ? "秒" : "次"
        VStack(spacing: 0) {
            GeometryReader { proxy in
                let scale = min(proxy.size.width / 393, proxy.size.height / 612)
                let height = reduced ? (timer.mountain * 16).rounded(.down) / 16 : timer.mountain
                ZStack(alignment: .topLeading) {
                    layer("view")
                    layer("today").offset(y: 217 * (1 - height))
                        .frame(height: 418, alignment: .top).clipped()
                    layer("room")
                    if showCoach, let pose {
                        layer("min_" + pose)
                    } else if showCoach, let image = scene.image, scene.side != Dose.Side.switching.rawValue {
                        Image(image + "_start").resizable().scaledToFit()
                            .frame(width: 302, height: 302).background(Color.page, in: RoundedRectangle(cornerRadius: 28))
                            .position(x: 196, y: 409)
                    } else {
                        Text((scene.isPreparation || scene.active) ? scene.hint : scene.name)
                            .font(.system(size: 34, weight: .bold)).multilineTextAlignment(.center)
                            .padding(16).frame(width: 350).background(Color.page, in: RoundedRectangle(cornerRadius: 20))
                            .position(x: 196, y: 355)
                    }
                    VStack(spacing: -6) {
                        Text("\(count)").font(.system(size: count > 9 ? 66 : 76, weight: .bold).monospacedDigit())
                        Text(unit).font(.system(size: 24, weight: .bold))
                    }.position(x: 302, y: 152)
                }
                .frame(width: 393, height: 612)
                .scaleEffect(scale, anchor: .topLeading)
                .frame(width: 393 * scale, height: 612 * scale, alignment: .topLeading)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
            }
            .background(Color(hex: 0xEBDFCA))
            .clipped()
            .ignoresSafeArea(edges: .top)
            Rectangle().fill(Color.enamel).frame(height: 5)
            Text(cue).type(52, .bold, cap: 60).foregroundStyle(Color.enamel)
                .lineLimit(1).minimumScaleFactor(0.45).padding(.horizontal, 12).frame(height: 84)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel([scene.name, scene.rep == nil ? "还剩 \(count) 秒" : "第 \(count) 次", cue]
            .filter { !$0.isEmpty }.joined(separator: "，"))
        if volumeLow {
            Label("声音太小，按侧面的音量键", systemImage: "speaker.wave.1")
                .type(22, .semibold, cap: 28).foregroundStyle(Color.warning)
                .lineLimit(1).minimumScaleFactor(0.7).padding(.bottom, 5)
        }
    }

    private func layer(_ name: String) -> some View {
        Image("window_" + name).resizable().frame(width: 393, height: 612)
    }
}
