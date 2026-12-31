import AVFoundation
import SwiftData
import XCTest
@testable import ParentStrength

/// Serena's recordings. Files are read and measured, never played.
@MainActor
final class Round59Tests: XCTestCase {
    private func seconds(_ key: String) throws -> Double {
        let url = try XCTUnwrap(Bundle.main.url(forResource: key, withExtension: "m4a"), "no recording for \(key)")
        let file = try AVAudioFile(forReading: url)
        return Double(file.length) / file.fileFormat.sampleRate
    }

    /// Same lookup as WorkoutSpeech.
    private func key(_ line: CoachScript.Line) -> String? {
        line.id ?? VoiceScript.lines.first { $0.value == line.text }?.key
    }

    func testEveryLineHasOneRecordingAndNothingElseIsPackaged() throws {
        var packaged = [String]()
        for type in ["m4a", "wav", "mp3", "caf", "aiff"] {
            packaged += Bundle.main.paths(forResourcesOfType: type, inDirectory: nil).map { ($0 as NSString).lastPathComponent }
        }
        XCTAssertEqual(packaged.sorted(), VoiceScript.lines.keys.map { $0 + ".m4a" }.sorted())
        for key in VoiceScript.lines.keys.sorted() {
            let url = try XCTUnwrap(Bundle.main.url(forResource: key, withExtension: "m4a"), key)
            XCTAssertGreaterThan(try AVAudioPlayer(contentsOf: url).duration, 0.25, key)
        }
    }

    /// A line that is still playing is cut off by the next one, so each must end before the next is due.
    func testRecordingsEndBeforeTheNextLine() throws {
        var room = [String: Double](), spokenBySystem = Set<String>()
        for stage in [PracticeStage.introduction, .weekThree, .ongoing] { for alternate in [false, true] {
            let base = try WorkoutPlan.practice(stage, alternate: alternate).compose(stage: stage)
            for plan in [base, base.replacingBalance(.toeTaps), base.replacingBalance(.sideSteps)] {
                var timer = WorkoutTimer(intervals: plan.intervals)
                timer.start()
                var previous: (key: String, start: Double)?
                for second in 0..<(stage.minutes * 60) {
                    if let line = VoiceScript.line(timer, timer.elapsed) {
                        let start = Double(second) + VoiceScript.offset(line, in: timer)
                        if let previous { room[previous.key] = min(room[previous.key] ?? .infinity, start - previous.start) }
                        previous = key(line).map { ($0, start) }
                        if previous == nil { spokenBySystem.insert(line.text) }
                    }
                    timer.advance(by: .seconds(1))
                }
            }
        } }
        // The count-in after a pause: 接着练 and then 3, 2, 1.
        room["pause.resume"] = min(room["pause.resume"] ?? .infinity, 7)
        for id in ["count.1", "count.2", "count.3"] { room[id] = min(room[id] ?? .infinity, 1) }
        for (id, limit) in room.sorted(by: { ($0.value, $0.key) < ($1.value, $1.key) }) { print("ROOM", String(format: "%.2f", limit), id) }
        print("SYSTEM", spokenBySystem.sorted())
        for (id, limit) in room { XCTAssertLessThanOrEqual(try seconds(id), limit - 0.1, id) }
    }

    /// 三 is count.1 and rep.3. The count-in after a pause must use its own recordings.
    func testTheCountInNamesItsRecordings() throws {
        let store = try ModelContainer(for: DeviceIdentity.self, Person.self, WorkoutSession.self, CheckIn.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true, cloudKitDatabase: .none))
        let defaults = try XCTUnwrap(UserDefaults(suiteName: "Round59Tests"))
        defaults.removePersistentDomain(forName: "Round59Tests")
        let person = Person()
        store.mainContext.insert(person)
        person.screening = .under69
        var ids = [String?]()
        let workout = WorkoutController(person: person, context: store.mainContext, defaults: defaults,
                                        say: { ids.append($0.id) }, hush: {})
        workout.start()
        for _ in 0..<(196 * 5) { workout.advance(by: .milliseconds(200)) }
        workout.pause()
        workout.resume()
        ids = []
        for _ in 0..<99 { workout.advance(by: .milliseconds(100)) }
        XCTAssertEqual(ids, ["count.1", "count.2", "count.3"])
    }
}
