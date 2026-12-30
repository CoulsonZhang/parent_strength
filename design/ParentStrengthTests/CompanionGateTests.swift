import XCTest
@testable import ParentStrength

final class CompanionGateTests: XCTestCase {
    func testSupportOnlyChangesSecondRound() throws {
        let short = try WorkoutPlan.a.compose()
        XCTAssertEqual(short.replacingBalance(.toeTaps),short)
        for alternate in [false,true] {
            let base = try WorkoutPlan.practice(.weekThree,alternate:alternate).compose(stage:.weekThree)
            for move in [SupportedMove.toeTaps,.sideSteps] {
                let trial = base.replacingBalance(move)
                XCTAssertTrue(trial.isPlayable)
                XCTAssertEqual(trial.exercises.first?.id,"tandem")
                XCTAssertEqual(trial.supported,alternate || move == .toeTaps ? move : nil)
                XCTAssertEqual(trial.intervals.reduce(0) { $0+$1.seconds },1380)
                XCTAssertFalse(trial.intervals.contains { if case let .work(_,e) = $0.phase { e.id == "seatedTurn" } else { false } })
                for t in 0..<45 {
                    XCTAssertNotNil(move.moment(t))
                    XCTAssertNotNil(WindowMotion.pose(move.rawValue,at:Double(t),reduced:false))
                }
            }
        }
    }

    @MainActor func testGateDatesSkipsRevocationAndIsolation() throws {
        let person = Person()
        let suite = UUID().uuidString
        let store = UserDefaults(suiteName:suite)!
        defer { store.removePersistentDomain(forName:suite) }
        let program = try WorkoutPlan.practice(.weekThree,alternate:true).compose(stage:.weekThree)
        var gate = CompanionGate.read(person,defaults:store)
        let now = Date.now
        XCTAssertFalse(gate.allows(.toeTaps))
        gate.answer(.toeTaps,stable:false,now:now)
        XCTAssertNil(gate.candidate(for:person,program:program,now:now))
        XCTAssertEqual(gate.candidate(for:person,program:program,now:now.addingTimeInterval(8*86400)),.toeTaps)
        gate.answer(.toeTaps,stable:true,now:now.addingTimeInterval(-86400*5))
        gate.save(person,defaults:store)
        XCTAssertEqual(CompanionGate.read(person,defaults:store),gate)
        XCTAssertFalse(CompanionGate.read(Person(),defaults:store).allows(.toeTaps))
        let sessions = [3,1].map { i in
            let s = WorkoutSession(person:person,startedAt:now.addingTimeInterval(-86400*Double(i)),program:program.replacingBalance(.toeTaps))
            s.endReason = .completed
            s.endedAt = s.startedAt.addingTimeInterval(1380)
            s.checkIn = CheckIn(difficulty:.moderate,discomforts:[.none],completion:.full)
            return s
        }
        person.sessions = sessions
        sessions[0].skippedCount = 1
        XCTAssertEqual(gate.candidate(for:person,program:program),.toeTaps)
        sessions[0].skippedCount = 0
        XCTAssertEqual(gate.candidate(for:person,program:program),.sideSteps)
        gate.answer(.sideSteps,stable:true)
        gate.save(person,defaults:store)
        sessions[1].endReason = .discomfort
        XCTAssertFalse(CompanionGate.read(person,defaults:store).allows(.toeTaps))
        gate.revoke(.toeTaps)
        XCTAssertFalse(gate.allows(.sideSteps))
        store.set(Data([1,2]),forKey:"support."+person.profileID!.uuidString)
        XCTAssertEqual(CompanionGate.read(person,defaults:store),CompanionGate())
    }
}
