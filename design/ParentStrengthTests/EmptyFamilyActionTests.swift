import XCTest
@testable import ParentStrength

final class EmptyFamilyActionTests: XCTestCase {
    func testLibraryOnlyOpensGuides() {
        XCTAssertEqual(EmptyFamilyAction(rawValue: "动作库"), .guides)
    }

    func testExistingFrameKeys() {
        XCTAssertEqual(EmptyFamilyAction(rawValue: "添加家里人"), .add)
        XCTAssertEqual(EmptyFamilyAction(rawValue: "家里人给了我数字"), .join)
        XCTAssertEqual(EmptyFamilyAction(rawValue: "选错了？我是长辈"), .elder)
    }

    func testUnknownKeysNeverSwitchRole() {
        for key in ["", "添加", "家里人", "我是长辈，自己练", "动作库 ", "本机反馈"] {
            XCTAssertNil(EmptyFamilyAction(rawValue: key))
        }
    }
}
