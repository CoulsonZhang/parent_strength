import XCTest
@testable import ParentStrength

final class Round28Tests:XCTestCase {
    func testV5BudgetsAndRestoreAcrossVersions() throws {
        for stage in [PracticeStage.introduction,.weekThree,.ongoing] {
            for alternate in [false,true] {
                for version in [4,5] {
                    let plan = WorkoutPlan.practice(stage,alternate:alternate,version:version)
                    let p = try plan.compose(stage:stage)
                    let decoded = try JSONDecoder().decode(SessionProgram.self,from:JSONEncoder().encode(p))
                    XCTAssertTrue(decoded.isPlayable)
                    XCTAssertEqual(decoded.format,2)
                    XCTAssertEqual(p.intervals.reduce(0){$0+$1.seconds},stage == .introduction ? 1080 : 1380)
                    XCTAssertEqual(p.intervals.first?.seconds,version == 5 ? 20 : 60)
                    XCTAssertEqual(p.balanceIndex,version == 5 ? 16 : 14)
                    if version == 4 { continue }
                    let short = stage == .introduction
                    XCTAssertEqual(p.intervals[14].seconds,short ? 35 : 45)
                    XCTAssertEqual(p.intervals[1].seconds,150)
                    XCTAssertEqual(p.intervals[27].seconds,15)
                    let work = p.intervals.enumerated().filter { if case .work = $0.element.phase { true } else { false } }
                    XCTAssertEqual(work.count,12)
                    for (i,interval) in work {
                        guard case let .work(round,e) = interval.phase else { return XCTFail() }
                        XCTAssertEqual(p.intervals[i-1].phase,.transition(round:round))
                        XCTAssertEqual(p.intervals[i-1].seconds,(short ? 20 : 22)+(e.id == "row" ? 10 : 0))
                        XCTAssertEqual(interval.seconds,e.dose?.seconds)
                    }
                }
            }
        }
    }

    func testChangeBoundariesAndScript() throws {
        var timer = WorkoutTimer(intervals:try WorkoutPlan.a.compose().intervals)
        timer.start()
        timer.advance(by:.seconds(280))
        for t in 0..<20 {
            XCTAssertEqual(timer.change,t < 3 ? .finish : t < 7 ? .breathe : t < 15 ? .watch : .ready)
            XCTAssertNotNil(timer.pose(reduced:false))
            if t >= 17 { XCTAssertEqual(VoiceScript.line(timer,t)?.id,"count.\(t-16)") }
            timer.advance(by:.seconds(1))
        }
        XCTAssertEqual(timer.pace?.rep,1)
        XCTAssertEqual(VoiceScript.lines.count,95)
        XCTAssertFalse(MVP.healthScreening)
    }

    func testAllRegularV5CuesUseCatalogAndRestartAtEachSide() throws {
        for stage in [PracticeStage.introduction,.weekThree,.ongoing] {
            for alternate in [false,true] {
                let p = try WorkoutPlan.practice(stage,alternate:alternate).compose(stage:stage)
                var timer = WorkoutTimer(intervals:p.intervals)
                timer.start()
                var ids = [String]()
                while timer.state == .running {
                    if let line = VoiceScript.line(timer,timer.elapsed) {
                        let id = try XCTUnwrap(line.id)
                        XCTAssertEqual(line.text,VoiceScript.lines[id])
                        ids.append(id)
                    }
                    timer.advance(by:.seconds(1))
                }
                for id in ["rep.1","rep.2","rep.last","count.1","count.2","count.3","change.watch"] {
                    XCTAssertEqual(ids.filter { $0 == id }.count,12,id)
                }
                for id in ["row.switch","change.putdown","tandem.switch","tandem.left"] {
                    XCTAssertEqual(ids.filter { $0 == id }.count,2,id)
                }
                XCTAssertEqual(ids.first,"ready.1")
                XCTAssertEqual(ids.last,"ease")
            }
        }
    }

    func testPauseActionsAndRecoveryButtonsOnBothSizes() {
        for se in [false,true] {
            func keys(_ id:Int) -> [String] {
                WindowLayout.of(id,se).items.filter { $0.button == true }.sorted { $0.y < $1.y }.compactMap(\.key)
            }
            XCTAssertEqual(keys(30),["接着练","不练了","身体不舒服"])
            XCTAssertEqual(keys(96),["返回","只是这个动作","今天都不练了","身体不舒服"])
            XCTAssertEqual(keys(31),["接着练","退回去，还是做吧","身体不舒服"])
            XCTAssertEqual(keys(97),["再点一次","先回首页"])
        }
    }

    func testSilentVoiceBudgets() throws {
        // Estimate 4.5 Mandarin syllables/s (one per Han character), plus 150 ms
        // for each internal punctuation pause. No synthesis or playback.
        func duration(_ text:String) -> Double {
            Double(text.filter { !$0.isPunctuation }.count) / 4.5
                + Double(text.dropLast().filter { $0.isPunctuation }.count) * 0.15
        }
        XCTAssertLessThanOrEqual(duration(CoachScript.resume.text),7) // before 3, 2, 1 in a ten second count-in
        for stage in [PracticeStage.introduction,.weekThree,.ongoing] {
            for alternate in [false,true] {
                let base = try WorkoutPlan.practice(stage,alternate:alternate).compose(stage:stage)
                for plan in [base,base.replacingBalance(.toeTaps),base.replacingBalance(.sideSteps)] {
                    var timer = WorkoutTimer(intervals:plan.intervals)
                    timer.start()
                    var end = 0.0, previous = ""
                    for second in 0..<(stage.minutes * 60) {
                        let t = timer.elapsed
                        let line = VoiceScript.line(timer,t)
                        if timer.change != nil {
                            switch timer.countdown {
                            case 13: XCTAssertTrue(line?.text.hasPrefix("下一个") == true)
                            case 11: XCTAssertEqual(line?.id,"change.watch")
                            case 9: XCTAssertNotNil(line)
                            case 5: XCTAssertTrue(line?.id?.hasSuffix(".set") == true)
                            case 1...3: XCTAssertEqual(line?.id,"count.\(4-timer.countdown)")
                            default: if t == 3 { XCTAssertTrue(line?.id?.hasSuffix(".walk") == true) }
                            }
                        }
                        if let line {
                            let delay = VoiceScript.offset(line,in:timer)
                            let start = Double(second) + delay
                            XCTAssertLessThanOrEqual(end,start,"\(previous) overlaps \(line.text)")
                            previous = line.text
                            end = start + duration(previous)
                            let slot = timer.change == .finish ? 3-t : timer.change == .breathe ? timer.countdown-13 : timer.countdown
                            XCTAssertLessThanOrEqual(end,Double(second+slot),previous)
                        }
                        timer.advance(by:.seconds(1))
                    }
                }
            }
        }
    }
}
