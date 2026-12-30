import SwiftData
import XCTest
@testable import ParentStrength

final class ProgramTests: XCTestCase {
    func testLibraryAndTemplates() throws {
        XCTAssertEqual(ExerciseLibrary.current.count, 6)
        XCTAssertFalse(ExerciseLibrary.catalog.filter { $0.status == .pending }.contains { $0.id == "suitcaseWalk" })
        XCTAssertEqual(Set(ExerciseLibrary.catalog.map(\.id)).count, 38)
        XCTAssertThrowsError(try WorkoutPlan.pendingB.compose())
        for stage in [PracticeStage.introduction, .weekThree, .ongoing] {
            for alternate in [false, true] {
                let plan = WorkoutPlan.practice(stage, alternate: alternate)
                let program = try plan.compose(stage: stage, library: ExerciseLibrary.practice(stage).reversed())
                XCTAssertTrue(program.isPlayable)
                XCTAssertEqual(program.exercises.map(\.pattern), plan.slots.map(\.pattern))
                XCTAssertEqual(program.intervals.reduce(0) { $0 + $1.seconds }, stage == .introduction ? 1080 : 1380)
                XCTAssertEqual(program.exercises.filter(\.guide.bothSides).map(\.id), ["tandem", "row"])
                for item in program.exercises {
                    let dose = try XCTUnwrap(item.dose)
                    if item.pattern == .hinge {
                        XCTAssertFalse(item.equipment.contains(.dumbbell))
                        XCTAssertEqual(item.id, stage == .ongoing ? "hinge" : "wallHinge")
                    }
                    if item.id != "tandem" { XCTAssertNotNil(item.guide.image) }
                    if item.id != "tandem" { XCTAssertEqual(dose.reps, stage == .introduction ? 5 : 8) }
                    XCTAssertFalse(item.guide.spokenSetup.isEmpty)
                    XCTAssertFalse(item.guide.spokenHint.isEmpty)
                }
                var timer = WorkoutTimer(intervals: program.intervals)
                timer.start()
                while timer.state == .running {
                    XCTAssertGreaterThan(timer.visibleCountdown, 0)
                    XCTAssertFalse(PlayerScene(timer).mirrored && timer.pace?.side != .left)
                    timer.advance(by: .seconds(1))
                }
            }
        }
    }

    func testRejectsMismatchedDosesAndUnknownFormats() throws {
        let saved = try WorkoutPlan.a.compose()
        func playable(_ format: Int, _ intervals: [Interval]) -> Bool {
            SessionProgram(format: format, plan: saved.plan, intervals: intervals,
                           states: saved.states, loads: saved.loads).isPlayable
        }
        XCTAssertFalse(playable(99, saved.intervals))
        var broken = saved.intervals
        broken[8] = Interval(phase: broken[8].phase, seconds: 45)
        XCTAssertFalse(playable(2, broken))
        XCTAssertTrue(BeginnerV1.program.isPlayable)
        var mixed = ExerciseLibrary.current
        mixed[2].dose = Dose(.row, stage: .weekThree)
        XCTAssertThrowsError(try WorkoutPlan.a.compose(library: mixed))
    }

    func testUnilateralDoseAndSwitch() throws {
        for stage in [PracticeStage.introduction, .weekThree] {
            let program = try WorkoutPlan.a.compose(stage: stage)
            let exercise = try XCTUnwrap(program.exercises.first { $0.id == "row" })
            let dose = try XCTUnwrap(exercise.dose)
            XCTAssertEqual(dose.secondsPerRep, 6)
            XCTAssertEqual(dose.sideSeconds, stage == .introduction ? 30 : 48)
            let phase = Interval.Phase.work(round: 1, exercise: exercise)
            func cue(_ second: Int) -> String? {
                CoachScript.line(for: phase, second: second, next: nil, addressPrefix: "")?.text
            }
            XCTAssertEqual(cue(0), "1，拉")
            XCTAssertEqual(cue(2), "慢放")
            XCTAssertEqual(cue(6), "2，拉")
            XCTAssertEqual(dose.moment(at: 20)?.side, .right)
            XCTAssertEqual(cue(dose.sideSeconds), "放稳哑铃，再换左边。")
            XCTAssertEqual(cue(dose.sideSeconds + dose.switchSeconds), "1，拉")
            XCTAssertNil(cue(dose.seconds))
        }
        let old = ExerciseGuide.of(BeginnerV1.exercises[2])
        XCTAssertFalse(old.amount.contains("8"))
        XCTAssertFalse(old.spokenAmount.contains("八"))
    }

    func testOnlyExplicitCompatibleSwaps() throws {
        let current = ExerciseLibrary.current
        let sample = current[0]
        let replacement = Exercise(id: "fixture", version: 1, name: "fixture", target: sample.target,
                                   pattern: .squat, equipment: [.chair], contraindications: [.lowerBack],
                                   easier: "easy", harder: "hard", guide: sample.guide, dose: sample.dose)
        let library = current + [replacement]
        var slots = WorkoutPlan.a.slots
        slots[1] = .init(.squat, "chairStand", "wallPush", "fixture")
        let plan = WorkoutPlan(id: "test", version: 1, slots: slots)
        XCTAssertThrowsError(try WorkoutPlan.a.compose(library: library, pain: [.knee]))
        XCTAssertEqual(try plan.compose(library: library, pain: [.knee]).exercises[1].id, "fixture")
        XCTAssertThrowsError(try plan.compose(library: library, pain: [.knee, .lowerBack]))
        XCTAssertThrowsError(try plan.compose(library: library, pain: [.dizziness]))
        XCTAssertThrowsError(try plan.compose(library: library, equipment: [.table, .dumbbell, .wall]))
        XCTAssertThrowsError(try plan.compose(library: library + [sample]))
    }

    @MainActor
    func testHistoryAndIndependentProgression() throws {
        let db = try ModelContainer(for: DeviceIdentity.self, Person.self, WorkoutSession.self, CheckIn.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true, cloudKitDatabase: .none))
        let first = Person()
        let second = Person()
        [first, second].forEach(db.mainContext.insert)
        let original = try first.nextProgram()
        let calendar = Calendar.current
        func date(_ day: Int) -> Date { calendar.date(byAdding: .day, value: day, to: Date(timeIntervalSince1970: 0))! }
        for day in [0, 3, 7, 10, 14, 17] {
            let program = try first.nextProgram(now: date(day))
            XCTAssertEqual(program.plan.id, day == 14 ? "B" : "A")
            XCTAssertEqual(program.exercises.first { $0.id == "row" }?.dose?.reps, day < 14 ? 5 : 8)
            let session = WorkoutSession(person: first, startedAt: date(day), program: program)
            db.mainContext.insert(session)
            session.endedAt = date(day).addingTimeInterval(1400)
            session.endReason = .completed
            session.checkIn = CheckIn(difficulty: .easy, discomforts: [.none], completion: .full)
            try db.mainContext.save()
            if day == 7 { XCTAssertEqual(first.practiceStage(now: date(40)), .introduction) }
            if day == 10 { XCTAssertEqual(first.practiceStage(now: date(13)), .introduction) }
        }
        XCTAssertEqual(first.practiceStage(now: date(21)), .ongoing)
        let next = try first.nextProgram()
        XCTAssertEqual(next.states["chairStand"]?.level, 0)
        XCTAssertEqual(next.states["row"]?.level, 0)
        XCTAssertEqual(next.loads["row"], .light)
        XCTAssertEqual(try second.nextProgram(), original)
        let reader = ModelContext(db)
        let records = try reader.fetch(FetchDescriptor<WorkoutSession>(sortBy: [SortDescriptor(\.startedAt)]))
        XCTAssertEqual(records.first?.program, original)
        let last = try XCTUnwrap(first.sessions?.max { $0.startedAt < $1.startedAt })
        last.checkIn?.difficulty = .tooHard
        XCTAssertEqual(try first.nextProgram().states["row"]?.level, 0)
        last.checkIn?.discomforts = [.shoulder]
        XCTAssertThrowsError(try first.nextProgram())
        XCTAssertEqual(try first.nextProgram(symptomsResolved: true).states["row"]?.level, 0)
    }

    @MainActor
    func testResumeUsesFrozenCopyAndLegacyFallback() throws {
        let db = try ModelContainer(for: DeviceIdentity.self, Person.self, WorkoutSession.self, CheckIn.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true, cloudKitDatabase: .none))
        let person = Person(legacyKey: "father")
        db.mainContext.insert(person)
        func controller() -> WorkoutController {
            WorkoutController(person: person, context: db.mainContext, say: { _ in }, hush: {})
        }
        var library = ExerciseLibrary.current
        library[0].guide.amount = "historical"
        let saved = try WorkoutPlan.b.compose(library: library)
        var progress = WorkoutProgress(role: "father", timer: WorkoutTimer(intervals: saved.intervals).snapshot,
                                       startedAt: .now, savedAt: .now, program: saved)
        let resumed = controller()
        XCTAssertTrue(resumed.restore(try JSONDecoder().decode(WorkoutProgress.self, from: JSONEncoder().encode(progress))))
        XCTAssertEqual(resumed.timer.intervals, saved.intervals)
        progress.program = nil
        let legacy = controller()
        XCTAssertTrue(legacy.restore(progress))
        XCTAssertEqual(legacy.program, BeginnerV1.program)
        progress.profileID = UUID()
        XCTAssertFalse(controller().restore(progress))
    }
}
