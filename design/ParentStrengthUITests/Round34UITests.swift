import XCTest

/// DESIGN33 tasks 1 to 3, with real taps. Every launch is a muted demo, and no test presses 拨打 120.
final class Round34UITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUp() { continueAfterFailure = false }
    override func tearDown() {
        app?.terminate()
        ReduceMotion.set(false)
    }

    private func open(_ options: String...) {
        app = XCUIApplication()
        app.launchArguments = ["-mute", "YES", "-reminderAsked", "NO", "-demo"] + options
        app.launch()
    }

    private func button(_ name: String) -> XCUIElement { app.buttons[name].firstMatch }

    private func press(_ name: String, file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertTrue(button(name).waitForExistence(timeout: 10), name, file: file, line: line)
        Thread.sleep(forTimeInterval: 1.3) // the page's own guard
        button(name).tap()
    }

    private func see(_ names: String..., file: StaticString = #filePath, line: UInt = #line) {
        for name in names { XCTAssertTrue(button(name).waitForExistence(timeout: 5), name, file: file, line: line) }
    }

    private func toDiscomfort(_ place: String) {
        open("checkin")
        for name in ["正好", "下一步", "有", place, "下一步"] { press(name) }
    }

    func testChestPainAfterTraining() {
        toDiscomfort("胸口痛\n喘不上气")
        see("拨打 120", "知道了", "点错了，回去")
        press("点错了，回去")
        XCTAssertTrue(button("胸口痛\n喘不上气").waitForExistence(timeout: 5))
        XCTAssertTrue(button("胸口痛\n喘不上气").isSelected)
        press("下一步")
        press("知道了")
        see("全都做了", "做了大半", "做了一点")
    }

    func testStillDizzy() {
        toDiscomfort("头晕")
        see("还是不舒服", "知道了")
        XCTAssertFalse(button("拨打 120").exists)
        press("还是不舒服")
        see("拨打 120", "知道了", "点错了，回去")
        press("点错了，回去")
        see("还是不舒服", "知道了")
        press("知道了")
        see("全都做了")
    }

    func testChestPainLastTimeGetsAdvice() {
        open("previousStop")
        press("胸口痛过，或者头晕过")
        see("还是不舒服", "好的")
        XCTAssertFalse(button("拨打 120").exists)
        press("还是不舒服")
        see("拨打 120", "知道了", "点错了，回去")
        press("点错了，回去")
        see("还是不舒服", "好的")
        press("好的")
        see("start")
    }

    func testStillUnwellLastTimeGoesHome() {
        open("previousStop")
        press("还不舒服，今天歇着")
        see("start")
        XCTAssertFalse(button("拨打 120").exists)
    }

    /// A shaky second tap on 还是不舒服 lands where nothing happens for the first second.
    func testStillUnwellIsNotPressedThrough() throws {
        toDiscomfort("头晕")
        see("还是不舒服")
        Thread.sleep(forTimeInterval: 1.3)
        let frame = button("还是不舒服").frame
        try TwoTaps.tap(at: CGPoint(x: frame.midX, y: frame.midY), again: 0.8)
        Thread.sleep(forTimeInterval: 2.3)
        see("拨打 120", "点错了，回去")
        XCTAssertFalse(app.alerts.firstMatch.exists, "the call button was pressed")
    }

    // MARK: Reduce Motion

    /// Pairs of screenshots 0.3 seconds apart, both inside one beat of the wall push and after its crossfade. True if the figure moved.
    private func movedInsideABeat(pairs: Int) -> [Bool] {
        var result: [Bool] = [], cue = "", since = Date()
        let end = Date().addingTimeInterval(60)
        func shown() -> String { ["慢慢靠近", "慢慢推开"].first { app.staticTexts[$0].exists } ?? "" }
        while result.count < pairs, Date() < end {
            let now = shown()
            if now != cue { (cue, since) = (now, Date()); continue }
            guard cue == "慢慢靠近", Date().timeIntervalSince(since) > 0.5 else { continue }
            let first = figure()
            Thread.sleep(forTimeInterval: 0.3)
            let second = figure()
            guard shown() == cue, Date().timeIntervalSince(since) < 3.6 else { continue }
            result.append(first != second)
        }
        return result
    }

    /// The pixels of the person and the wall, without the sky, the numbers and the status bar.
    private func figure() -> Data {
        let image = XCUIScreen.main.screenshot().image.cgImage!
        let w = CGFloat(image.width), h = CGFloat(image.height)
        let part = image.cropping(to: CGRect(x: 0, y: h * 0.45, width: w, height: h * 0.22))!
        var bytes = [UInt8](repeating: 0, count: part.width * part.height * 4)
        let space = CGColorSpace(name: CGColorSpace.sRGB)!
        CGContext(data: &bytes, width: part.width, height: part.height, bitsPerComponent: 8, bytesPerRow: part.width * 4, space: space,
                  bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!.draw(part, in: CGRect(x: 0, y: 0, width: part.width, height: part.height))
        return Data(bytes)
    }

    func testReduceMotionReachesThePlayer() {
        ReduceMotion.set(true)
        XCTAssertTrue(UIAccessibility.isReduceMotionEnabled)
        open("workout", "-demoAt", "300")
        let moved = movedInsideABeat(pairs: 3)
        XCTAssertEqual(moved, [false, false, false])
    }

    /// The same pictures with the setting off do move. Without this, the test above could pass on a frozen screen.
    func testFullMotionStillMoves() {
        ReduceMotion.set(false)
        XCTAssertFalse(UIAccessibility.isReduceMotionEnabled)
        open("workout", "-demoAt", "300")
        let moved = movedInsideABeat(pairs: 3)
        XCTAssertEqual(moved.count, 3)
        XCTAssertTrue(moved.contains(true))
    }
}

/// The simulator's own Reduce Motion switch. Only the test runner touches it, never the app.
private enum ReduceMotion {
    static func set(_ on: Bool) {
        typealias Setter = @convention(c) (Bool) -> Void
        guard let library = dlopen("/usr/lib/libAccessibility.dylib", RTLD_NOW), let symbol = dlsym(library, "_AXSSetReduceMotionEnabled") else {
            return XCTFail("no Reduce Motion switch in this simulator")
        }
        unsafeBitCast(symbol, to: Setter.self)(on)
        Thread.sleep(forTimeInterval: 0.5)
    }
}
