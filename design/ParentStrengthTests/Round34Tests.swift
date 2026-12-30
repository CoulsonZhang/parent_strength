import SwiftData
import SwiftUI
import XCTest
@testable import ParentStrength

/// The fixes specified in DESIGN33.md: what follows chest pain and dizziness, Reduce Motion, the voice, and three small ones.
@MainActor
final class Round34Tests: XCTestCase {
    private struct Case { let program: SessionProgram; let supported: SupportedMove? }

    private func plans() throws -> [Case] {
        try [PracticeStage.introduction, .weekThree, .ongoing].flatMap { stage in
            try [false, true].flatMap { alternate in
                let base = try WorkoutPlan.practice(stage, alternate: alternate).compose(stage: stage)
                return [nil, SupportedMove.toeTaps, .sideSteps].map { Case(program: base.replacingBalance($0), supported: $0) }
            }
        }
    }

    private func timer(_ program: SessionProgram) -> WorkoutTimer {
        var timer = WorkoutTimer(intervals: program.intervals)
        timer.start()
        return timer
    }

    // MARK: Reduce Motion

    /// Which stretch of the workout has one spoken instruction. The pose may only change between two of them.
    private func beat(_ timer: WorkoutTimer) -> String {
        let t = timer.elapsed
        var key = "\(timer.index)"
        if let change = timer.change { return key + " \(change)" + (change == .watch ? " \(timer.countdown > 9)" : "") }
        switch timer.current?.phase {
        case .preparation: return key + " \(timer.countdown <= 6)"
        case let .work(_, exercise):
            if exercise.id == "toeTaps" || exercise.id == "sideSteps" {
                // A new beat starts with each cue. The last words of a side step hold the pose, so they can share it.
                let start = (0...t).last { SupportedMove(rawValue: exercise.id)?.moment($0)?.cue != nil } ?? 0
                return key + " cue \(start)"
            }
            if let pace = timer.pace, let rep = pace.rep { return key + " \(pace.side?.rawValue ?? "") \(rep) \(pace.action ?? "")" }
            if timer.pace?.side == .switching { return key + " switch \(part("tandem", Double(t) + (timer.current?.seconds == 35 ? 5 : 0)))" }
            return key + " hold \(timer.pace?.side?.rawValue ?? "")"
        case .warmup, .cooldown:
            guard let step = timer.smallMoveIndex, let move = timer.current?.moves?[step] else { return key }
            key += " \(step)"
            let second = Int(timer.smallMoveTime(move, at: Double(t % SmallMove.seconds)))
            // These have no words per beat, so each part of the movement is one.
            guard move.motion != nil else { return key + " \(part([0: "marchStep", 3: "tableHinge.follow", 4: "stand.follow"][step]!, Double(second)))" }
            if move.motion == "fingerMarch" { return key + " \(part("fingerMarch.follow", Double(second)))" }
            var from = second
            while from > 0, move.instruction(from - 1) == move.instruction(second) { from -= 1 }
            return key + " \(move.instruction(second)) \(from)"
        default: return key
        }
    }

    private func part(_ track: String, _ time: Double) -> Int {
        var left = time
        for (i, segment) in WindowMotion.tracks[track]!.enumerated() {
            if left < Double(segment.seconds) { return i }
            left -= Double(segment.seconds)
        }
        return -1
    }

    func testReducedPosesHoldStillWithinABeat() throws {
        for item in try plans() {
            var timer = timer(item.program), held: [String: String] = [:], watched: [Int: [String]] = [:]
            while timer.state == .running {
                let key = beat(timer), pose = timer.pose(reduced: true) ?? "none"
                XCTAssertEqual(held[key] ?? pose, pose, key)
                held[key] = pose
                if timer.change == .watch, watched[timer.index]?.last != pose { watched[timer.index, default: []].append(pose) }
                timer.advance(by: .milliseconds(100))
            }
            XCTAssertEqual(watched.count, 12)
            for (index, poses) in watched {
                XCTAssertEqual(poses.count, 2, "\(index) \(poses)")
                XCTAssertTrue(poses[0].hasSuffix("_0"), poses[0])
                XCTAssertTrue(poses[1].hasSuffix(poses[1].hasPrefix("sideSteps") ? "_4" : "_8"), poses[1])
            }
        }
    }

    func testReduceMotionChangesNothingTheVoiceOrTheCountUses() throws {
        for item in try plans() {
            func run(_ reduced: Bool) -> (heard: [String], seconds: Int, poses: Set<String>) {
                var timer = timer(item.program), heard: [String] = [], tenths = 0, poses: Set<String> = [], before = -1.0, index = 0
                while timer.state == .running {
                    if timer.index != index { (index, before) = (timer.index, -1) }
                    if let line = VoiceScript.latest(timer, after: before, from: 0) { heard.append("\(tenths) \(line.id ?? line.text)") }
                    if tenths % 10 == 0 { heard.append("\(tenths) \(timer.visibleCountdown) \(timer.pace?.rep ?? 0) \(timer.holdSeconds ?? 0)") }
                    if let pose = timer.pose(reduced: reduced) { poses.insert(pose) }
                    before = timer.preciseTime
                    timer.advance(by: .milliseconds(100))
                    tenths += 1
                }
                return (heard, tenths / 10, poses)
            }
            let full = run(false), still = run(true)
            XCTAssertEqual(full.heard, still.heard)
            XCTAssertEqual(full.seconds, item.program.intervals.reduce(0) { $0 + $1.seconds })
            XCTAssertTrue([1080, 1380].contains(full.seconds))
            XCTAssertEqual(still.seconds, full.seconds)
            XCTAssertGreaterThan(full.poses.count, still.poses.count, "the reduced run really used other poses")
        }
    }

    // MARK: New pictures

    func testRowingBeginsAndEndsAtTheTable() throws {
        for item in try plans() {
            var timer = timer(item.program), fetched = 0, put = 0
            while timer.state == .running {
                for reduced in [false, true] {
                    let pose = timer.pose(reduced: reduced)
                    let after = timer.change == .finish && timer.previousWasWeighted, before = timer.change == .breathe && timer.upcoming?.id == "row"
                    XCTAssertEqual(pose == "putdown", after)
                    XCTAssertEqual(pose == "fetch", before)
                    if case let .work(_, exercise) = timer.index > 0 ? timer.intervals[timer.index - 1].phase : .cooldown, after { XCTAssertEqual(exercise.id, "row") }
                    if after { put += 1 }
                    if before { fetched += 1 }
                }
                timer.advance(by: .milliseconds(500))
            }
            XCTAssertEqual(put, 2 * 2 * 6) // two rounds, both settings, three seconds
            XCTAssertGreaterThan(fetched, 0)
        }
        for who in Companion.allCases { for pose in ["fetch", "putdown", "calm"] {
            let path = Bundle.main.path(forResource: "window_\(who.rawValue)_\(pose)", ofType: "png")
            XCTAssertEqual(UIImage(contentsOfFile: try XCTUnwrap(path))?.cgImage?.width, 1179)
        } }
    }

    /// The voice says 空手站稳, so nobody may be drawn with dumbbells.
    func testFreeHingeIsDrawnWithEmptyHands() throws {
        var seen: Set<String> = []
        for item in try plans() {
            var timer = timer(item.program)
            while timer.state == .running {
                if let pose = timer.pose(reduced: false), pose.hasPrefix("freeHinge") { seen.insert(pose) }
                timer.advance(by: .milliseconds(100))
            }
        }
        XCTAssertEqual(seen, Set((0...8).map { "freeHingeEmpty_\($0)" }))
        for who in Companion.allCases { for pose in seen { XCTAssertNotNil(UIImage(named: "window_\(who.rawValue)_\(pose)")) } }
    }

    func testGettingUpBeforeTheWarmUp() throws {
        var timer = timer(try WorkoutPlan.practice(.introduction, alternate: false).compose()), poses: [String] = []
        while timer.current?.phase == .preparation {
            let pose = try XCTUnwrap(timer.pose(reduced: false))
            if poses.last != pose { poses.append(pose) }
            XCTAssertEqual(timer.pose(reduced: true), timer.countdown > 6 ? "sit" : "stand_8")
            if timer.countdown <= 3 { XCTAssertEqual(pose, "stand_8") }
            timer.advance(by: .milliseconds(50))
        }
        XCTAssertEqual(poses, ["sit"] + (0...8).map { "stand_\($0)" })
    }

    func testWindowLedgesOnTheFamilyPages() {
        let expected: [(Int, Bool, [CGRect])] = [
            (94, false, [CGRect(x: 15, y: 431, width: 355, height: 10), CGRect(x: 17, y: 441, width: 351, height: 4)]),
            (94, true, [CGRect(x: 15, y: 395, width: 337, height: 10), CGRect(x: 17, y: 405, width: 333, height: 4)]),
            (95, false, [CGRect(x: 15, y: 314, width: 355, height: 10), CGRect(x: 17, y: 324, width: 351, height: 4),
                         CGRect(x: 15, y: 516, width: 355, height: 10), CGRect(x: 17, y: 526, width: 351, height: 4)]),
            (95, true, [CGRect(x: 15, y: 271, width: 337, height: 10), CGRect(x: 17, y: 281, width: 333, height: 4),
                        CGRect(x: 15, y: 473, width: 337, height: 10), CGRect(x: 17, y: 483, width: 333, height: 4)])]
        for (id, se, frames) in expected {
            let ledges = WindowLayout.of(id, se).items.filter { $0.button != true && $0.name == nil && $0.text == nil }
            XCTAssertEqual(ledges.map(\.rect), frames, "\(id)")
        }
    }

    // MARK: Voice

    func testLastRepetitionIsAnnouncedEarlyForEveryMove() throws {
        for item in try plans() {
            var timer = timer(item.program), announced: [String: Int] = [:]
            while timer.state == .running {
                if case let .work(_, exercise) = timer.current?.phase, let dose = exercise.dose, let reps = dose.reps {
                    if let line = VoiceScript.line(timer, timer.elapsed), line.id == "rep.last" {
                        XCTAssertEqual(timer.pace?.rep, reps - 1, exercise.id)
                        XCTAssertEqual(VoiceScript.offset(line, in: timer), 0.8)
                        announced[exercise.id, default: 0] += 1
                    }
                }
                timer.advance(by: .seconds(1))
            }
            XCTAssertEqual(announced["wallPush"], 2)
            XCTAssertEqual(announced["wallHinge"] ?? announced["hinge"], 2)
            XCTAssertEqual(announced["row"], 4)
        }
    }

    func testShortenedSetUpsAreSpokenButTheScreenKeepsItsWords() {
        XCTAssertEqual(VoiceScript.lines["toeTaps.tip"], "脚尖点一下旁边，再收回。")
        XCTAssertEqual(VoiceScript.lines["sideSteps.tip"], "小步往旁边走，脚别交叉。")
        XCTAssertEqual(SupportedMove.toeTaps.exercise.guide.setup, "双手扶稳桌子，脚尖点一下旁边，再收回")
        XCTAssertEqual(SupportedMove.sideSteps.exercise.guide.setup, "双手扶着桌边，小步走过去再走回来，脚别交叉")
        XCTAssertNil(VoiceScript.lines["change.watch"])
        // The verb still lands on the movement, one second after the count.
        XCTAssertEqual(VoiceScript.lines["rep.1"], "第一次")
    }

    // MARK: Pages

    func testDizzyPageHasASecondWayOut() {
        for (se, frame) in [(false, CGRect(x: 20, y: 632, width: 353, height: 68)), (true, CGRect(x: 20, y: 499, width: 335, height: 60))] {
            let items = WindowLayout.of(86, se).items
            let buttons = items.filter { $0.button == true }.sorted { $0.y < $1.y }
            XCTAssertEqual(buttons.map(\.key), ["还是不舒服", "知道了"])
            XCTAssertEqual(buttons[0].rect, frame)
            XCTAssertEqual(buttons[0].edge, "#9B1C1C")
            XCTAssertEqual(buttons[0].fill, "#FFFEFA")
            XCTAssertEqual(buttons[1].rect, se ? CGRect(x: 20, y: 569, width: 335, height: 84) : CGRect(x: 20, y: 714, width: 353, height: 100))
            XCTAssertTrue(items.contains { $0.key == "还是不舒服" && $0.name == "icon_sad" })
        }
    }

    func testThingsAreNumberedFromTopToBottomAndSpokenInThatOrder() throws {
        for se in [false, true] {
            let items = WindowLayout.of(11, se).items
            let numbers = items.filter { $0.text.map { Int($0) != nil } == true }
            XCTAssertEqual(numbers.sorted { $0.y < $1.y }.compactMap(\.text), ["1", "2", "3"])
            XCTAssertEqual(numbers.compactMap(\.text), ["1", "2", "3"]) // the order VoiceOver gets
            let labels = items.filter { ["椅子靠墙", "稳桌子、哑铃、水", "穿防滑的鞋"].contains($0.text) }
            XCTAssertEqual(labels.sorted { $0.y < $1.y }.compactMap(\.text), ["椅子靠墙", "稳桌子、哑铃、水", "穿防滑的鞋"])
        }
        let spoken = CoachScript.place.text
        let places = try ["椅子", "台面", "哑铃", "鞋"].map { try XCTUnwrap(spoken.range(of: $0)).lowerBound }
        XCTAssertEqual(places, places.sorted())
    }

    // MARK: What follows chest pain and dizziness

    private func walk(_ taps: [String], mountain: Double? = nil) async throws -> (buttons: String, lines: [CoachScript.Line], session: WorkoutSession, finished: Bool, hushes: Int) {
        let store = try ModelContainer(for: DeviceIdentity.self, Person.self, WorkoutSession.self, CheckIn.self,
                                       configurations: ModelConfiguration(isStoredInMemoryOnly: true, cloudKitDatabase: .none))
        let person = Person(), session = WorkoutSession(person: person)
        store.mainContext.insert(session)
        // The tour's hook hands over the handler of the page on screen, so these are the real buttons.
        Demo.step = .init(file: "test", demo: "checkin")
        defer { Demo.step = nil }
        var lines: [CoachScript.Line] = [], finished = false, hushes = 0
        let view = CheckInView(session: session, mountain: mountain, say: { lines.append($0) }, hush: { hushes += 1 }) { finished = true }
        let scene = try XCTUnwrap(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
        let window = UIWindow(windowScene: scene)
        window.rootViewController = UIHostingController(rootView: view.modelContainer(store))
        window.makeKeyAndVisible()
        defer { window.isHidden = true }
        for tap in taps {
            try await Task.sleep(for: .milliseconds(250))
            try XCTUnwrap(Demo.press)(tap)
        }
        try await Task.sleep(for: .milliseconds(250))
        return (taps.last ?? "", lines, session, finished, hushes)
    }

    private let toWhere = ["正好", "下一步", "有"], chest = "胸口痛\n喘不上气"

    func testChestPainSpeaksOnceAndGoesOnToQuestionThree() async throws {
        let end = try await walk(toWhere + [chest, "下一步", "不练了，歇着", "全都做了", "好了"])
        XCTAssertEqual(end.lines, [CoachScript.discomfort])
        XCTAssertEqual(end.hushes, 1)
        XCTAssertTrue(end.finished)
        XCTAssertEqual(end.session.checkIn?.discomforts, [.chest])
        XCTAssertEqual(end.session.checkIn?.completion, .full)
    }

    func testAWrongTapGoesBackToQuestionTwoWithItsAnswers() async throws {
        // Back on question 2, chest pain is taken off again. The knee must still be chosen.
        let end = try await walk(toWhere + ["膝盖", chest, "下一步", "点错了，回去", chest, "下一步", "做了大半", "好了"])
        XCTAssertEqual(end.session.checkIn?.discomforts, [.knee])
        XCTAssertEqual(end.lines.count, 1)
        XCTAssertTrue(end.finished)
    }

    func testStillUnwellOpensTheEmergencyPageAndComesBack() async throws {
        let once = try await walk(toWhere + ["头晕", "下一步", "知道了", "全都做了", "好了"])
        XCTAssertEqual(once.lines, [])
        XCTAssertTrue(once.finished)
        // Back lands on the dizziness page: its own button works there, and nowhere else.
        let end = try await walk(toWhere + ["头晕", "下一步", "还是不舒服", "点错了，回去", "还是不舒服", "不练了，歇着", "全都做了", "好了"])
        XCTAssertEqual(end.lines, [CoachScript.discomfort, CoachScript.discomfort])
        XCTAssertTrue(end.finished)
        XCTAssertEqual(end.session.checkIn?.discomforts, [.dizziness])
    }
}
