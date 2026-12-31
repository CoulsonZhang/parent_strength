import SwiftData
import XCTest
@testable import ParentStrength

/// The owner heard the system voice on the preparation page of build 33. Everything the app says today must be Serena.
/// The lookup is the one WorkoutSpeech uses. Nothing is played.
@MainActor
final class Round84Tests: XCTestCase {
    private func missing(_ lines: [CoachScript.Line]) -> [String] {
        Set(lines.filter { WorkoutSpeech.recording($0.text, id: $0.id) == nil }.map(\.text)).sorted()
    }

    func testThePreparationPageHasItsRecording() {
        XCTAssertEqual(WorkoutSpeech.recording(CoachScript.place.text)?.lastPathComponent, "place.check.m4a")
    }

    func testEverySecondOfEveryWorkoutHasARecording() throws {
        var lines = [CoachScript.Line]()
        for stage in [PracticeStage.introduction, .weekThree, .ongoing] { for alternate in [false, true] {
            let base = try WorkoutPlan.practice(stage, alternate: alternate).compose(stage: stage)
            for plan in [base, base.replacingBalance(.toeTaps), base.replacingBalance(.sideSteps)] {
                var timer = WorkoutTimer(intervals: plan.intervals)
                XCTAssertTrue(timer.modern)
                timer.start()
                for _ in 0..<(stage.minutes * 60) {
                    lines += [VoiceScript.line(timer, timer.elapsed), VoiceScript.restart(timer)].compactMap { $0 }
                    timer.advance(by: .seconds(1))
                }
            }
        } }
        XCTAssertGreaterThan(Set(lines.map(\.text)).count, 90)
        XCTAssertEqual(missing(lines), [])
    }

    func testEveryLineOutsideTheScheduleHasARecording() {
        let tandem = Interval.Phase.work(round: 1, exercise: ExerciseLibrary.practice(.ongoing).first { $0.id == "tandem" }!)
        XCTAssertEqual(CoachScript.undo(tandem).text, "好，咱们再做一次。先练右边。")
        XCTAssertEqual(missing([CoachScript.place, CoachScript.body, CoachScript.pause, CoachScript.backFromUnwell, CoachScript.undone,
            CoachScript.audioLost, CoachScript.resume, CoachScript.restEarly, CoachScript.stopEarly, CoachScript.discomfort,
            CoachScript.finish, CoachScript.finishShort, .init(text: CoachScript.skipped), .init(text: VoiceScript.hello),
            .init(text: VoiceScript.lines["pause.which"]!), CoachScript.undo(.warmup), CoachScript.undo(tandem)]), [])
    }

    /// Every button of a workout, on the real controller.
    func testEveryButtonOfAWorkoutHasARecording() throws {
        let store = try ModelContainer(for: DeviceIdentity.self, Person.self, WorkoutSession.self, CheckIn.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true, cloudKitDatabase: .none))
        let defaults = try XCTUnwrap(UserDefaults(suiteName: "Round84Tests"))
        var lines = [CoachScript.Line]()
        func workout(after seconds: Int) -> WorkoutController {
            defaults.removePersistentDomain(forName: "Round84Tests")
            let person = Person()
            store.mainContext.insert(person)
            person.screening = .under69
            let workout = WorkoutController(person: person, context: store.mainContext, defaults: defaults, say: { lines.append($0) }, hush: {})
            workout.start()
            for _ in 0..<seconds { workout.advance(by: .seconds(1)) }
            return workout
        }
        for seconds in stride(from: 5, to: 1000, by: 37) {
            let one = workout(after: seconds)
            one.restEarly(); one.pause(.audioLost); one.resume()
            for _ in 0..<12 { one.advance(by: .seconds(1)) }
            one.skip(); one.undoSkip(); one.pause(); one.skip(); one.undoSkip()
            one.askToEnd(); one.stopChoice(skip: true); one.askIfUnwell(); one.notUnwell(); one.endEarly()
        }
        XCTAssertTrue(lines.contains(CoachScript.restEarly))
        XCTAssertEqual(missing(lines), [])
    }

    /// An id for other words must not hide the recording of these words, and unknown words have none.
    func testTheLookup() {
        XCTAssertEqual(WorkoutSpeech.recording("三", id: "count.1")?.lastPathComponent, "count.1.m4a")
        XCTAssertEqual(WorkoutSpeech.recording("开始。", id: "count.1")?.lastPathComponent, "go.m4a")
        XCTAssertNil(WorkoutSpeech.recording("王老师，上午好。"))
        XCTAssertTrue(AddressChoice.canBeHeard(""))
        XCTAssertFalse(AddressChoice.canBeHeard("王老师"))
    }

    // MARK: 120

    /// One button on one page. Not in the voice, not in the words of any page.
    func testOnlyOnePageShows120() {
        let words = WindowLayout.all.mapValues { $0.items.compactMap(\.text).filter { $0.contains("120") } }.filter { !$0.value.isEmpty }
        XCTAssertEqual(words, ["32pro": ["拨打 120"], "32se": ["拨打 120"]])
        XCTAssertEqual(VoiceScript.lines.filter { $0.value.contains("120") || $0.value.contains("幺二零") }, [:])
    }

    /// The voice and the page say 红色的按钮, so the call button is red, the only red one, and directly below the words.
    func testTheRedButtonIsTheCallButton() throws {
        for se in [false, true] {
            let items = WindowLayout.of(32, se).items, red = "#9B1C1C"
            XCTAssertEqual(items.filter { $0.button == true && ($0.fill == red || $0.edge == red) }.map(\.key), ["拨打 120"])
            let words = try XCTUnwrap(items.first { $0.text == "胸口痛、喘不上气、快要晕倒\n就按红按钮" })
            XCTAssertEqual(items.filter { $0.button == true && $0.y > words.rect.maxY }.min { $0.y < $1.y }?.key, "拨打 120")
            for item in items where item.text != nil {
                let font = try XCTUnwrap(UIFont(name: "PingFangSC-Semibold", size: item.size!))
                for line in item.lines! {
                    let real = (line.text as NSString).size(withAttributes: [.font: font]).width
                    XCTAssertEqual(real, line.w, accuracy: 4, line.text)
                    XCTAssertTrue(line.x >= 14 && line.x + real <= (se ? 375 : 393) - 14, line.text)
                }
            }
            XCTAssertEqual(WindowLayout.of(33, se).items.filter { $0.button == true }.map(\.key), ["还是不舒服", "好的"])
        }
    }
}
