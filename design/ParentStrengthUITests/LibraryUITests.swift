import XCTest

final class LibraryUITests: XCTestCase {
    func testBrowse() {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["-mute","YES","-reminderAsked","NO","-demo","family"]
        app.launch()
        defer { app.terminate() }
        func capture(_ name: String) {
            let shot = XCTAttachment(screenshot: app.screenshot())
            shot.name = "Library41-" + name
            shot.lifetime = .keepAlways
            add(shot)
        }
        // First way in: the menu, on screen at once on every phone.
        let menu = app.buttons["设置"].firstMatch
        XCTAssertTrue(menu.waitForExistence(timeout: 10))
        XCTAssertTrue(menu.isHittable)
        Thread.sleep(forTimeInterval: 1.4)
        menu.tap()
        let item = app.collectionViews.buttons["动作库"].firstMatch
        XCTAssertTrue(item.waitForExistence(timeout: 5))
        Thread.sleep(forTimeInterval: 0.6)
        capture("entry-menu")
        item.tap()
        XCTAssertTrue(app.buttons["关闭"].waitForExistence(timeout: 5))
        app.buttons["关闭"].tap()
        XCTAssertTrue(menu.waitForExistence(timeout: 5))
        Thread.sleep(forTimeInterval: 0.8)
        // Second way in: the button below the family.
        let entry = app.buttons["动作库"].firstMatch
        for _ in 0..<4 where !entry.isHittable { app.swipeUp() }
        XCTAssertTrue(entry.isHittable)
        app.swipeUp()
        XCTAssertTrue(entry.isHittable)
        capture("entry-list")
        entry.tap()
        let chair = app.buttons.matching(NSPredicate(format: "label CONTAINS %@", "椅子起立")).firstMatch
        XCTAssertTrue(chair.waitForExistence(timeout: 5))
        capture("list")
        let search = app.searchFields.firstMatch
        search.tap()
        search.typeText("游泳")
        let clear = app.buttons["没找到，清空搜索并看全部"]
        XCTAssertTrue(clear.waitForExistence(timeout: 5))
        capture("no-result")
        clear.tap()
        XCTAssertTrue(chair.waitForExistence(timeout: 5))
        // A name without a guide is only text.
        search.tap()
        search.typeText("坐姿转体")
        XCTAssertTrue(app.staticTexts["坐姿转体"].waitForExistence(timeout: 5))
        XCTAssertEqual(app.cells.buttons.matching(NSPredicate(format: "label CONTAINS '坐姿转体'")).count, 0)
        capture("name-only")
        search.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: 4))
        XCTAssertTrue(chair.waitForExistence(timeout: 5))
        chair.tap()
        XCTAssertTrue(app.staticTexts["讲解还没有请专业人员看过。仅供了解，请按原计划练。"].waitForExistence(timeout: 5))
        capture("detail")
        app.swipeUp()
        XCTAssertTrue(app.staticTexts["想加难"].exists)
        capture("steps")
        app.navigationBars.buttons.firstMatch.tap()
        app.buttons["关闭"].tap()
        XCTAssertTrue(entry.waitForExistence(timeout: 5))
    }
}
