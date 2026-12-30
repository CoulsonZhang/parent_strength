import XCTest
import UIKit
@testable import ParentStrength

final class LibraryCatalogTests: XCTestCase {
    @MainActor func testCoverage() {
        XCTAssertTrue(WorkoutSpeech.muted)
        let items = LibraryCatalog.items
        XCTAssertEqual(items.count, 38)
        XCTAssertEqual(items.compactMap(\.guide).count, 15)
        XCTAssertEqual(items.filter(\.supervised).map(\.id), ["toeTaps","sideSteps"])
        for item in items {
            guard let guide = item.guide else {
                XCTAssertFalse([.regular, .supervised, .supplemental].contains(item.entry.status))
                continue
            }
            XCTAssertTrue(LibraryCatalog.areas.contains(guide.area))
            XCTAssertFalse(guide.track.isEmpty || guide.steps.isEmpty || guide.care.isEmpty)
            XCTAssertFalse(guide.skip.isEmpty || guide.easy.isEmpty || guide.hard.isEmpty)
            for beat in guide.track {
                for n in 0...8 { XCTAssertNotNil(UIImage(named: beat.image(n)), beat.image(n)) }
            }
        }
    }
    func testSearch() {
        func hits(_ q: String, _ area: String = "全部") -> [String] {
            LibraryCatalog.items.filter { $0.matches(q, area: area) }.map(\.id)
        }
        XCTAssertEqual(hits(" 提 菜 "), ["row"])
        XCTAssertEqual(hits("提菜","腿"), [])
        XCTAssertEqual(hits("提踵"), ["heelRaise"])
        XCTAssertEqual(hits("弯髋"), ["hinge","wallHinge"])
        XCTAssertEqual(hits("坐姿转体"), ["seatedTurn"])
        XCTAssertNil(LibraryCatalog.guides["seatedTurn"])
    }
    /// The words changed in Rounds 39 and 40. Whoever remembers an older name still finds the exercise.
    func testOldAndNewNamesFindTheSameExercise() {
        let names = ["手指上移": "fingerMarch", "手指爬墙": "fingerMarch", "左右重心转移": "weightShift", "左右挪重心": "weightShift",
                     "身子左右移": "weightShift", "慢慢坐站": "chairStand", "慢起慢坐": "chairStand", "小腿拉伸": "calfStretch", "拉拉小腿": "calfStretch",
                     "坐姿伸腿后侧": "seatedHamstring", "拉拉大腿后面": "seatedHamstring", "拉大腿后面": "seatedHamstring",
                     "坐姿伸上背": "neckBackStretch", "双手往前推": "neckBackStretch", "坐姿开胸": "chestOpen", "打开胸口": "chestOpen",
                     "推墙俯卧撑": "wallPush", "推墙": "wallPush", "空手弯髋": "hinge", "屁股向后推": "hinge", "碰墙弯髋": "wallHinge", "屁股碰墙": "wallHinge"]
        for (name, id) in names {
            XCTAssertEqual(LibraryCatalog.items.filter { $0.matches(name, area: "全部") }.map(\.id), [id], name)
        }
        for entry in ExerciseLibrary.catalog {
            XCTAssertTrue(LibraryCatalog.items.contains { $0.id == entry.id && $0.matches(entry.name, area: "全部") }, entry.name)
        }
        XCTAssertTrue(LibraryCatalog.items.filter { $0.matches("游泳", area: "全部") }.isEmpty)
    }
    /// One movement has one name: the library says what the workout says.
    func testTitlesAreTheNamesUsedInTheWorkout() throws {
        var used = [String: String]()
        for alternate in [false, true] { for stage in [PracticeStage.introduction, .ongoing] {
            for interval in try WorkoutPlan.practice(stage, alternate: alternate).compose(stage: stage).intervals {
                if case let .work(_, exercise) = interval.phase { used[exercise.id] = ExerciseGuide.of(exercise).name }
                for move in interval.moves ?? [] { if let motion = move.motion { used[String(motion.split(separator: ".")[0])] = move.name } }
            }
        } }
        for (id, name) in used where LibraryCatalog.guides[id] != nil { XCTAssertEqual(LibraryCatalog.guides[id]?.title, name, id) }
        XCTAssertGreaterThanOrEqual(Set(used.keys).intersection(LibraryCatalog.guides.keys).count, 13)
    }
}
