import SwiftUI
import XCTest
@testable import ParentStrength

/// The feedback sheet at the size of the smallest phone.
@MainActor
final class Round55Tests: XCTestCase {
    /// 375x667: 20 for the clock, about 10 above the sheet, 56 for its title bar and 16 of padding at each end.
    func testTheWholeSheetFitsTheSmallestPhone() {
        let room: CGFloat = 667 - 20 - 10 - 56 - 32
        let sheet = FeedbackSheet(session: WorkoutSession(person: Person(), startedAt: .now))
        let host = UIHostingController(rootView: sheet.questions.frame(width: 343).environment(\.dynamicTypeSize, .large))
        let height = host.sizeThatFits(in: CGSize(width: 343, height: 5000)).height
        print("ROUND55 sheet height \(height) of \(room)")
        XCTAssertGreaterThan(height, 300)
        XCTAssertLessThanOrEqual(height, room)
    }
}
