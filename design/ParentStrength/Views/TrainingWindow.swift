import SwiftUI

private extension Dose.Movement {
    var artStem: String { self == .raise ? "heel" : rawValue }
}

private extension Exercise {
    /// Today's free hinge is done with empty hands. Only plans saved long ago hold dumbbells.
    var freeHingeStem: String { equipment.contains(.dumbbell) ? "freeHinge" : "freeHingeEmpty" }
}

extension WorkoutTimer {
    var mountain: Double {
        guard hasReachedRoundOne else { return 0 }
        let total = intervals.filter { if case .work = $0.phase { true } else { false } }.count
        return total == 0 ? 0 : min(1, 0.25 + 0.75 * guidedSets / Double(total))
    }

    private func motionKey(_ moves: [SmallMove], _ step: Int) -> String? {
        // Watched for five seconds, then done together: these tracks are back at the start when the voice says 来，跟着做.
        if modern, current?.phase == .warmup {
            if moves[step].motion == "fingerMarch" { return "fingerMarch.follow" }
            if step == 3 { return "tableHinge.follow" }
            if step == 4 { return "stand.follow" }
        }
        return moves[step].motion ?? (current?.phase == .warmup ? [0:"marchStep",3:"tableHinge",4:"stand.slow"][step] : nil)
    }

    /// The weight shift first moves at second 3. Two seconds of its last still pose are spent on watching instead,
    /// so the first shift starts at 5, with the voice.
    func smallMoveTime(_ move: SmallMove, at local: Double) -> Double {
        modern && move.motion == "weightShift" ? max(0, local - 2) : local
    }

    // The same cursor drives the coach's words, the sun and the pose. No animation clock.
    func pose(reduced: Bool) -> String? {
        guard let current else { return nil }
        if restUntil != nil { return nil }
        if let pose = changePose(reduced:reduced) { return pose }
        if coolsDownStanding { return "tandem_right_0" }
        if modern && (current.phase == .rest || (current.seconds == 15 && upcoming == nil)) { return "sit" }
        let time = Double(current.seconds) - remaining / .seconds(1)
        if let step = smallMoveIndex, let moves = current.moves,
           let key = motionKey(moves, step) {
            return WindowMotion.pose(key, at: smallMoveTime(moves[step], at: time - Double(step * SmallMove.seconds)), reduced: reduced)
        }
        switch current.phase {
        case .preparation:
            guard modern && countdown <= 6 else { return "sit" }
            // Up from the chair in two seconds, while the voice says 扶稳，慢慢站起来, then standing beside it.
            let t = min(1, (6 - remaining / .seconds(1)) / 2)
            return "stand_" + String(reduced ? 8 : Int((8 * t * t * (3 - 2 * t)).rounded()))
        case .warmup where smallMoveIndex == 0: return "march"
        case .rest where elapsed < 30: return "sit"
        case .warmup where smallMoveIndex != nil: return nil
        case .transition, .warmup, .rest:
            if let next = upcoming, SupportedMove(rawValue:next.id) != nil {
                return WindowMotion.pose(next.id,at:0,reduced:false)
            }
            guard let next = upcoming, let dose = next.dose else { return nil }
            if next.id == "hinge" { return next.freeHingeStem + "_0" }
            if dose.movement == .tandem {
                let fraction = min(1, max(0, (5 - remaining / .seconds(1)) / 5))
                return "tandem_right_" + String(reduced ? 8 : Int((fraction * 8).rounded()))
            }
            return dose.movement == .stationary ? "hold" : dose.movement.artStem + "_0"
        case let .work(_, exercise):
            if (exercise.id == "tandem" || SupportedMove(rawValue:exercise.id) != nil), restUntil == nil {
                let shift = exercise.id == "tandem" && current.seconds == 35 && time >= 15 ? 5.0 : 0
                return WindowMotion.pose(exercise.id, at: time + shift, reduced: reduced)
            }
            guard restUntil == nil, let dose = exercise.dose, let pace, pace.side != .switching else { return nil }
            if dose.movement == .stationary { return pace.side == .left ? "hold_left" : "hold" }
            let stem = exercise.id == "hinge" ? exercise.freeHingeStem : (exercise.id == "row" && pace.side == .left ? "row_left" : dose.movement.artStem)
            let sideStart = pace.side == .left ? dose.sideSeconds + dose.switchSeconds : 0
            var offset = time - Double(sideStart + ((pace.rep ?? 1) - 1) * dose.secondsPerRep)
            for (index, beat) in dose.beats.enumerated() {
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
        if timer.previewsWarmUp { return "先看，别跟" }
        if let title = timer.changeTitle { return title }
        if scene.isPreparation { return timer.modern && timer.countdown <= 6 ? "慢慢站起来" : "坐好，马上开始" }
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

extension WorkoutTimer {
    // Reserve the final part of each completed set's rise for the three-second finish.
    var displayMountain: Double {
        guard modern else { return mountain }
        if case .work = current?.phase, let current, index+1 < intervals.count,
           case .transition = intervals[index+1].phase, index+2 < intervals.count,
           case .work = intervals[index+2].phase {
            return max(0,mountain - 0.03 * preciseTime / Double(current.seconds))
        }
        if change == .finish, case let .work(round,e) = intervals[index-1].phase,
           !skippedExercises.contains(where: { $0.round == round && $0.exerciseID == e.id }) {
            return max(0,mountain - 0.03 * (1 - min(1,preciseTime / 2)))
        }
        return mountain
    }

    /// The change to the cool-down, when its first stretch is at the table. Nobody should sit down for that.
    var coolsDownStanding: Bool {
        guard modern, case .transition = current?.phase, upcoming == nil, index + 1 < intervals.count else { return false }
        return intervals[index + 1].moves?.first?.motion?.hasPrefix("calfStretch") == true
    }

    /// Time to stand up and get back into place. Rowing also needs the dumbbell.
    var resumeSeconds: Int {
        switch current?.phase {
        case let .work(_, exercise): exercise.id == "row" ? 15 : 10
        case .transition: upcoming?.id == "row" ? 15 : 10
        default: 10
        }
    }

    /// Where the movement begins, held still while the voice counts in. The repetition has already been taken back.
    var startPose: String {
        guard let current, restUntil == nil else { return "sit" }
        if change == .watch || change == .ready, let pose = changePose(reduced:false, still:true) { return pose }
        if let step = smallMoveIndex, let moves = current.moves, let motion = motionKey(moves, step), let pose = WindowMotion.pose(motion, at:0, reduced:false) { return pose }
        if case let .work(_, exercise) = current.phase {
            if let move = SupportedMove(rawValue:exercise.id) {
                return WindowMotion.pose(move.rawValue, at:move == .toeTaps && elapsed >= 20 ? 20 : 0, reduced:false) ?? "sit"
            }
            if exercise.id == "tandem" { return pace?.side == .right ? "tandem_right_0" : "tandem_left_0" }
            if exercise.id == "row", pace?.side == .switching { return "row_left_0" }
        }
        return pose(reduced:false) ?? "sit"
    }

    /// Seconds left in a hold, down to 1. The five seconds after a stretch are for letting go.
    var holdSeconds: Int? {
        guard breathTime != nil else { return nil }
        return current?.phase == .cooldown ? 25 - elapsed % SmallMove.seconds : visibleCountdown
    }

    var preciseTime: Double { Double(current?.seconds ?? 0) - remaining / .seconds(1) }

    var breathTime: Double? {
        guard modern, restUntil == nil else { return nil }
        if case let .work(_, e) = current?.phase, e.id == "tandem", pace?.side != .switching {
            return preciseTime - (pace?.side == .left ? Double((e.dose?.sideSeconds ?? 20)+5) : 0)
        }
        if current?.phase == .cooldown, (5..<25).contains(elapsed % 30) {
            return preciseTime.truncatingRemainder(dividingBy:30) - 5
        }
        return nil
    }

    /// The first five seconds of every small move: watching in the warm-up, getting into place in the cool-down.
    var previewsSmallMove: Bool { modern && restUntil == nil && smallMoveIndex != nil && elapsed % SmallMove.seconds < 5 }
    var previewsWarmUp: Bool { previewsSmallMove && current?.phase == .warmup }

    /// Where to stand or what to hold while watching, for the two moves that need it.
    var previewSupport: String? {
        guard previewsWarmUp, let i = smallMoveIndex else { return nil }
        return ["fingerMarch": "面对墙站好", "weightShift": "双手扶稳桌子"][current?.moves?[i].motion ?? ""]
    }

    var guidance: String? {
        guard modern else { return nil }
        // The big line says to watch, so the badge names the move.
        if previewsWarmUp, let i = smallMoveIndex { return (current?.moves ?? SmallMove.warmup)[i].name }
        if change == .watch, let upcoming {
            return "下一个：" + (["wallPush":"推墙","row":"单手划船","heelRaise":"扶稳踮脚"][upcoming.id] ?? upcoming.guide.name)
        }
        // A stretch opens with five seconds for getting into place, and the voice is already saying how.
        if previewsSmallMove { return "跟着慢慢摆好" }
        guard breathTime != nil else { return nil }
        if let i = smallMoveIndex, let move = current?.moves?[i] {
            switch move.motion {
            case "calfStretch.right": return "右脚跟踩实"
            case "calfStretch.left": return "左脚跟踩实"
            case "seatedHamstring.right": return "右腿伸直"
            case "seatedHamstring.left": return "左腿伸直"
            default: return move.name
            }
        }
        return pace?.hint
    }

    var changeTitle: String? {
        guard modern else { return nil }
        if let breathTime {
            if breathTime < 5 {
                if current?.phase == .cooldown, let i = smallMoveIndex {
                    switch current?.moves?[i].motion {
                    case "calfStretch.right": return "右脚往后"
                    case "calfStretch.left": return "左脚往后"
                    default: break
                    }
                } else { return pace?.side == .left ? "左脚在前" : "右脚在前" }
            }
            return "慢慢呼吸"
        }
        if current?.phase == .rest { return "坐下歇一歇" }
        guard case .transition = current?.phase else { return nil }
        guard let upcoming else { return coolsDownStanding ? "扶稳桌子" : "坐下，准备放松" }
        switch change {
        case .finish:
            if previousWasWeighted { return "先放稳哑铃" }
            if case let .work(_,e) = intervals[index-1].phase {
                return (["chairStand":"起立","wallPush":"推墙","heelRaise":"踮脚","row":"划船"][e.id] ?? e.name) + "做完了"
            }
            return intervals[index-1].phase == .rest ? "准备第二轮" : "热身做完了"
        case .breathe:
            return ["chairStand":"走到椅子边","wallPush":"走到墙边","wallHinge":"走到墙边",
                    "row":"拿一只哑铃","hinge":"站到空地方"][upcoming.id] ?? "走到桌边"
        case .watch: return "先看，别跟"
        case .ready: return upcoming.id == "chairStand" ? "坐好，准备" : "站好，准备"
        case nil: return nil
        }
    }

    func changePose(reduced:Bool, still:Bool = false) -> String? {
        guard let change, let upcoming else { return nil }
        switch change {
        case .finish:
            let previous = intervals[index-1]
            if previousWasWeighted { return "putdown" }
            if previous.phase == .rest { return "sit" }
            var last = WorkoutTimer(intervals:[previous])
            last.start()
            last.advance(by:.milliseconds(previous.seconds*1000-1))
            return last.pose(reduced:reduced) ?? "march"
        case .breathe: return upcoming.id == "row" ? "fetch" : "calm"
        case .watch, .ready:
            let t = still || change == .ready ? 0 : max(0,13 - remaining / .seconds(1))
            if change == .watch, reduced, !still { return stillWatch(upcoming, far:t >= 4) }
            if let move = SupportedMove(rawValue:upcoming.id) { return WindowMotion.pose(move.rawValue,at:t,reduced:reduced) }
            guard let dose = upcoming.dose else { return nil }
            if dose.movement == .tandem {
                let frame = still ? 0 : reduced ? 8 : Int(min(8,(change == .ready ? max(0,5 - remaining / .seconds(1)) : t)*4))
                return "tandem_right_\(frame)"
            }
            var demo = WorkoutTimer(intervals:[Interval(phase:.work(round:1,exercise:upcoming),seconds:dose.seconds)])
            demo.start()
            // One repetition in the middle of the eight seconds. The wall push ends with them, to stay with its tip.
            let spare = Double(8-dose.secondsPerRep), start = upcoming.id == "wallPush" && spare > 0 ? spare : spare/2
            demo.advance(by:.seconds(reduced ? 0 : max(0,t - start).clampedBelow(Double(dose.secondsPerRep))))
            return demo.pose(reduced:false)
        }
    }

    /// Reduce Motion: two still pictures, where the move starts and how far it goes.
    private func stillWatch(_ next: Exercise, far: Bool) -> String? {
        if SupportedMove(rawValue:next.id) != nil {
            let start = WindowMotion.pose(next.id, at:0, reduced:false)
            guard far, let segments = WindowMotion.tracks[next.id], let first = segments.firstIndex(where: { $0.from != $0.to }) else { return start }
            return WindowMotion.pose(next.id, at:Double(segments[..<first].reduce(0) { $0 + $1.seconds }), reduced:true)
        }
        guard let dose = next.dose else { return nil }
        if dose.movement == .tandem { return "tandem_right_" + (far ? "8" : "0") }
        var demo = WorkoutTimer(intervals:[Interval(phase:.work(round:1,exercise:next),seconds:dose.seconds)])
        demo.start()
        return demo.pose(reduced:far)
    }
}

private extension Double {
    func clampedBelow(_ end: Double) -> Double { min(self,end-0.001) }
}

struct TrainingGuide: View {
    let timer: WorkoutTimer
    var body: some View {
        let small = UIScreen.main.bounds.height / UIScreen.main.bounds.width < 1.95
        if let tag = timer.guidance {
            // Always the whole name on one line: a second line would cover the head. The icon goes first, then the size gives a little.
            let words = [tag, timer.previewSupport].compactMap { $0 }.joined(separator: "，")
            let tip = timer.previewSupport == nil ? timer.previewTip(muted: WorkoutSpeech.muted) : nil
            Group {
                if let tip {
                    // Stay within the original badge height, clear of the demonstration.
                    VStack(alignment: .leading, spacing: 0) {
                        Text(words).windowText(small ? 21 : 23, bold: true)
                        Text(tip).windowText(small ? 17 : 19)
                    }
                    .lineLimit(1).minimumScaleFactor(0.6)
                    .frame(height: small ? 48 : 54)
                    .padding(.horizontal, 14)
                    .foregroundStyle(.white)
                    .background(Color.enamel, in: RoundedRectangle(cornerRadius: 16))
                    .dynamicTypeSize(...DynamicTypeSize.large)
                } else {
                    ViewThatFits(in: .horizontal) {
                        badge(small, icon: timer.breathTime == nil, words)
                        badge(small, icon: false, words)
                    }
                }
            }
            .frame(width: (small ? 375 : 393) - 32, alignment: .topLeading)
            .accessibilityElement(children: .ignore).accessibilityLabel([words, tip].compactMap { $0 }.joined(separator: "，"))
            .offset(x: 16, y: small ? 26 : 64)
        }
    }

    private func badge(_ small: Bool, icon: Bool, _ words: String) -> some View {
        HStack(spacing: 7) {
            if icon { Image("icon_play").resizable().frame(width: 26, height: 26) }
            Text(words).windowText(small ? 23 : 25, bold: true).lineLimit(1).minimumScaleFactor(0.6)
        }
        .padding(.leading, icon ? 12 : 17).padding(.trailing, 17).padding(.vertical, 3).frame(minHeight: small ? 48 : 54).foregroundStyle(.white)
        .background(Color(hex: 0x1D3F72), in: RoundedRectangle(cornerRadius: small ? 24 : 27))
    }
}
