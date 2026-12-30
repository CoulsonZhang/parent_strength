import UIKit
import XCTest
@testable import ParentStrength

/// The pages are drawn from Windows.json, so a missing picture would only show up as a hole on somebody's screen.
@MainActor
final class WindowTests: XCTestCase {
    private func missing(_ names: Set<String>) -> [String] { names.filter { UIImage(named: $0) == nil }.sorted() }

    func testEveryPictureExistsForEveryTermMonthCountAndCompanion() {
        var names: Set<String> = []
        for item in WindowLayout.all.values.flatMap(\.items) {
            guard let name = item.name, name != "pose" else { continue }
            var options = [name]
            func each(_ key: String, _ values: [String]) {
                options = options.flatMap { text in text.contains(key) ? values.map { text.replacingOccurrences(of: key, with: $0) } : [text] }
            }
            let terms = (0..<24).map { String(format: "%02d", $0) }
            each("<TT>", terms)
            if name.contains("seal_term_23") { each("seal_term_23", terms.map { "seal_term_" + $0 }) }
            each("<n>", (1...12).map(String.init))
            each("<who>", Companion.allCases.map(\.rawValue)); each("<helper>", ["yue", "qiang"])
            if name.hasPrefix("prop_sit_min") { each("prop_sit_min", Companion.allCases.map { "prop_sit_" + $0.rawValue }) }
            if name.contains("face_min_row") { each("face_min_row", Companion.allCases.map { "face_\($0.rawValue)_row" }) }
            if name.hasPrefix("word_month") || name.hasPrefix("word_slip") { each("12", (1...12).map { String(format: "%02d", $0) }) }
            if name.hasPrefix("word_morning") { each("morning", ["morning", "noon", "afternoon", "evening"]) }
            names.formUnion(options)
        }
        for month in WindowLayout.all.values.compactMap(\.cal) {
            guard let name = month.name else { continue }
            for day in 1...31 { for state in ["past", "today"] {
                names.insert(name.replacingOccurrences(of: "<d>", with: "\(day)").replacingOccurrences(of: "<s>", with: state))
            } }
        }
        XCTAssertGreaterThan(names.count, 1000)
        XCTAssertEqual(missing(names), [])
    }

    func testEveryPageIsCompleteAndItsButtonsFitTheScreen() {
        let ranges: [ClosedRange<Int>] = [1...4, 10...13, 20...33, 40...46, 50...51, 60...65, 70...77, 80...83]
        let pages: [Int] = ranges.flatMap { Array($0) }
        for id in pages {
            for se in [false, true] where !se || WindowLayout.hasSmall(id) {
                let layout = WindowLayout.of(id, se), screen = se ? CGRect(x: 0, y: 0, width: 375, height: 667) : CGRect(x: 0, y: 0, width: 393, height: 852)
                let buttons = layout.items.filter { $0.button == true }
                XCTAssertFalse(buttons.isEmpty, "\(id)")
                for button in buttons {
                    XCTAssertTrue(screen.contains(button.rect), "\(id) \(button.key ?? "")")
                    // Family pages are for the younger generation; everybody else gets at least 48 pt.
                    XCTAssertGreaterThanOrEqual(min(button.w, button.h), 48, "\(id) \(button.key ?? "")")
                }
            }
        }
    }

    /// A six-week month must stay on the page.
    func testSixWeekMonthFits() {
        for (key, layout) in WindowLayout.all { if let month = layout.cal { XCTAssertLessThan(month.base + 5 * month.dy + 10, key.hasSuffix("se") ? 667 : 852, key) } }
    }

    func testFamilyWordsFollowTheDesign() {
        func board(_ days: [Int], now: Int = 29) -> MemberBoard {
            let days = days.map { FamilyFixture.date(2026, 12, $0) }, today = FamilyFixture.date(2026, 12, now)
            return MemberBoard.build(members: [FamilyFixture.elders[0]], cache: [FamilyFixture.mother: FamilyFixture.rows(FamilyFixture.mother, days)],
                                     heard: [:], now: today, calendar: FamilyFixture.calendar)[0]
        }
        XCTAssertEqual(board([22, 29]).countText, "这周 1 次")
        XCTAssertEqual(board([23, 27]).countText, "上周 2 次")
        XCTAssertEqual(board([23, 27]).status, "周日练过")
        XCTAssertEqual(board([13]).countText, "还没有")
        XCTAssertEqual(board([22]).status, "12 月 22 日练过")
    }
}
