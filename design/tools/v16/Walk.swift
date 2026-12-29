import XCTest

class Base: XCTestCase {
    let app = XCUIApplication()
    var n = 0
    var dir: String { ProcessInfo.processInfo.environment["SHOTS"]! }
    override func setUp() { continueAfterFailure = false }
    func shot(_ name: String) {
        n += 1
        try! XCUIScreen.main.screenshot().pngRepresentation.write(to: URL(fileURLWithPath: dir + "/" + name + ".png"))
    }
    override func record(_ issue: XCTIssue) { shot("FAIL_" + name.filter(\.isLetter)); super.record(issue) }
    func pause(_ s: Double = 0.8) { Thread.sleep(forTimeInterval: s) }
    func see(_ text: String, _ t: Double = 8, line: UInt = #line) {
        let q = app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS %@", text)).firstMatch
        XCTAssertTrue(q.waitForExistence(timeout: t), "missing: " + text, line: line)
        pause()
    }
    func tap(_ label: String, line: UInt = #line) {
        let b = app.buttons.matching(NSPredicate(format: "label CONTAINS %@", label)).firstMatch
        XCTAssertTrue(b.waitForExistence(timeout: 8), "no button: " + label, line: line)
        pause()
        b.tap()
    }
    func has(_ label: String) -> Bool { app.buttons[label].exists }
    func demo(_ name: String, _ extra: [String] = []) {
        app.terminate()
        let big = ProcessInfo.processInfo.environment["BIG"] == "1" ? ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"] : []
        app.launchArguments = ["-demo", name] + extra + big
        app.launch()
        pause(1.2)
    }
}

/// Real store on a fresh install. Muted, nothing else changed.
final class RealFlow: Base {
    func open() { app.launchArguments = ["-mute", "YES"]; app.launch() }
    func gone(_ text: String, line: UInt = #line) {
        XCTAssertFalse(app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS %@", text)).firstMatch.exists, "should not show: " + text, line: line)
    }
    func testElder() {
        open()
        see("您是哪一位"); gone("爸爸"); gone("妈妈"); shot("01_who")
        tap("我是长辈"); see("选一个您喜欢的"); shot("02_character")
        tap("返回"); see("您是哪一位"); tap("我是长辈")
        pause(); app.buttons["发髻，藕紫夹背心"].tap(); tap("就选这位")
        see("怎么叫您"); tap("自己写一个")
        let field = app.textFields.firstMatch; pause(); field.tap(); field.typeText("Lin"); shot("03_address")
        tap("就这样叫")
        see("Lin，"); see("今天练第一次"); see("开始练"); shot("04_home")
        // Bound for good: a relaunch goes straight home.
        app.terminate(); open(); see("开始练"); gone("您是哪一位")
        tap("家里人"); see("您自己"); see("扫码接上家里人的功能还在做"); shot("05_family_not_available"); tap("返回")
        tap("设置"); see("谁能看我练没练"); gone("换人练"); shot("06_settings"); tap("谁能看我练没练"); see("现在没有人在看"); tap("返回"); tap("返回")
        // Age once.
        tap("开始练"); see("您满 69 岁了吗"); shot("07_age"); tap("还没满 69 岁"); see("先准备好这几样"); tap("返回")
        tap("开始练"); see("先准备好这几样"); gone("69")
        tap("都准备好了"); see("今天身体有没有不舒服"); shot("08_body"); tap("没有，开始训练")
        XCTAssertTrue(app.buttons["跳过"].waitForExistence(timeout: 75)); pause()
        var skips = 0, killed = false
        while !app.staticTexts["今天练得累不累？"].exists && skips < 60 {
            if !killed && app.staticTexts["第 1 轮"].exists {
                killed = true; shot("09_workout")
                app.terminate(); open(); see("接着练吗"); gone("69"); shot("10_continue"); tap("接着练")
                XCTAssertTrue(app.buttons["跳过"].waitForExistence(timeout: 75)); pause()
            }
            if app.buttons["跳过"].exists { app.buttons["跳过"].tap(); skips += 1 }
            pause(0.65)
        }
        XCTAssertTrue(killed)
        see("今天练得累不累"); gone("的训练"); tap("适中"); tap("下一步"); see("有没有哪里不舒服"); tap("没有"); tap("下一步"); see("今天做了多少"); tap("完成")
        see("Lin，今天辛苦了"); gone("记错了"); gone("练完了"); shot("11_completed")
        tap("好的"); see("要不要提醒您"); tap("不用了"); see("今天练过了")
        tap("练习日历"); see("这个月练了 1 次"); shot("12_calendar"); tap("返回")
        // Settings can correct the age, and then the reminder shows.
        tap("设置"); tap("年龄"); tap("已满 69 岁"); see("设置"); tap("返回")
        tap("开始练"); see("温馨提醒"); tap("继续"); see("今天已经练过了"); tap("好，今天休息")
        tap("开始练"); see("今天已经练过了"); tap("还想再练一次"); tap("都准备好了"); see("满 69 岁，建议先问过医生"); shot("13_body_over69")
    }
    func testFamily() {
        open(); see("您是哪一位"); tap("我是家人")
        see("先接上一位家里人的手机"); see("扫码连接还在做"); shot("20_family_first")
        app.terminate(); open(); see("先接上一位家里人的手机")
        tap("我也一起练"); see("选一个您喜欢的"); app.buttons["黑短发，橄榄绿衫"].tap(); tap("就选这位"); tap("就这样叫")
        see("我自己"); shot("21_family_trains")
        app.terminate(); open(); see("我自己"); tap("去练"); see("开始练"); tap("家里人"); see("我自己")
    }
}

/// Pairing end to end with sample data.
final class Pairing: Base {
    func testElderJoins() {
        demo("setup"); see("您是哪一位"); shot("30_who"); tap("我是长辈")
        pause(); app.buttons["银色卷发，豆绿开衫"].tap(); pause(); shot("31_character"); tap("就选这位"); see("怎么叫您"); shot("32_address"); tap("就这样叫")
        see("接上家里人"); shot("33_join")
        let field = app.textFields.firstMatch
        field.tap(); field.typeText("111111"); tap("接上"); see("这个数字不对")
        field.tap(); field.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: 6) + "482916"); tap("接上")
        see("家里 3 个人"); see("张敏、张建国和张伟"); see("您随时可以停"); shot("34_consent")
        tap("同意"); see("开始练"); shot("35_home")
        tap("家里人"); see("张敏"); see("没有共享练习"); shot("36_elder_family"); tap("谁能看我练没练"); see("打开以后")
        let first = app.switches.firstMatch; XCTAssertEqual(first.value as? String, "1"); first.switches.firstMatch.tap(); pause()
        XCTAssertEqual(first.value as? String, "0"); shot("37_sharing"); tap("返回"); see("2 位家里人能看")
    }
    func testElderDeclines() {
        demo("consent"); see("家里 3 个人"); tap("先不用"); see("开始练"); tap("设置"); see("没有人在看")
    }
    func testFamilyAddsMember() {
        demo("familyEmpty"); see("先接上一位家里人的手机"); shot("40_family_empty")
        demo("familySetup"); see("我叫TA"); shot("41_add_member"); tap("下一步"); see("正在等"); shot("42_invite")
        demo("familyInvite", ["-demoAnswer", "accepted"]); see("妈妈接上了"); tap("好的"); see("妈妈这周"); pause(); shot("43_after_accept")
        demo("family"); see("这周"); shot("44_family"); tap("妈妈"); see("最近几次"); shot("45_detail"); app.swipeUp(); pause(); shot("46_detail_recent")
        demo("familyTrains"); see("我自己"); shot("47_family_trains"); tap("还看不到您"); see("打开以后"); shot("48_family_sharing")
    }
}

final class Samples: Base {
    func testScreens() {
        for name in ["setup", "pick", "address", "join", "consent", "home", "elderFamily", "sharing", "settings", "age", "doctor", "place", "body", "calendar",
                     "checkin", "completed", "family", "familyTrains", "familyEmpty", "familySetup", "familyInvite", "familyDetail"] {
            demo(name, ["-demoAddress", "王老师"]); shot(name)
            XCTAssertEqual(app.state, .runningForeground, name)
        }
        demo("workout", ["-demoAt", "330"]); shot("workout")
    }
}
