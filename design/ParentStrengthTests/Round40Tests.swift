import XCTest
@testable import ParentStrength

/// The merged words of COPY40-MERGED.md, checked apart from the keys that decide what a button does.
@MainActor
final class Round40Tests: XCTestCase {
    private func label(_ id: Int, _ key: String, _ se: Bool) -> String? {
        WindowLayout.of(id, se).items.first { $0.key == key && $0.text != nil }?.text
    }

    func testNewLabelsKeepTheirActionKeys() {
        let shown: [(Int, String, String)] = [
            (31, "退回去，还是做吧", "还是做刚才那个"), (42, "其他地方", "别的地方"), (72, "选错了？我是长辈", "我是长辈，自己练"),
            (96, "只是这个动作", "只跳过这个动作"), (96, "今天都不练了", "今天就练到这里"), (30, "不练了", "不练了"), (83, "会做", "会做")]
        for (id, key, words) in shown { for se in [false, true] {
            XCTAssertEqual(label(id, key, se), words, "\(id) \(se)")
            XCTAssertTrue(WindowLayout.of(id, se).items.contains { $0.button == true && $0.key == key }, "\(id) \(key)")
        } }
    }

    func testChangedWordsFitWithoutShrinking() {
        for id in [1, 4, 5, 31, 33, 41, 42, 65, 72, 73, 74, 76, 90, 95, 96] { for se in [false, true] where !se || WindowLayout.hasSmall(id) {
            for item in WindowLayout.of(id, se).items where item.text != nil && item.din != true {
                let parts = item.text!.components(separatedBy: "\n")
                XCTAssertEqual(parts, item.lines?.map(\.text), "\(id) \(se)")
                let font = UIFont(name: "PingFangSC-Semibold", size: item.size!)!
                for (part, line) in zip(parts, item.lines!) {
                    let real = (part as NSString).size(withAttributes: [.font: font]).width
                    XCTAssertEqual(real, line.w, accuracy: 4, part)
                    XCTAssertGreaterThanOrEqual(line.x, 14, part)
                    XCTAssertLessThanOrEqual(line.x + real, (se ? 375 : 393) - 14, part)
                }
            }
        } }
    }

    /// The stretch voice says what to do at once, so the page must not say 别跟.
    func testCoolDownScreenAgreesWithItsVoice() throws {
        for alternate in [false, true] {
            var timer = WorkoutTimer(intervals: try WorkoutPlan.practice(.ongoing, alternate: alternate).compose(stage: .ongoing).intervals)
            timer.start()
            while timer.current?.phase != .cooldown { timer.advance(by: .seconds(1)) }
            for t in 0..<120 {
                XCTAssertFalse(timer.guidance?.contains("别跟") == true, "\(t)")
                if t % 30 < 5 { XCTAssertEqual(timer.guidance, "跟着慢慢摆好") }
                if t % 30 == 0 { XCTAssertNotNil(VoiceScript.line(timer, t)) }
                timer.advance(by: .seconds(1))
            }
        }
    }

    /// Someone may be halfway through a workout when the update with the new words arrives.
    func testAWorkoutSavedWithTheOldWordsCanStillContinue() throws {
        let old = ["手指爬墙": "手指上移", "身子左右移": "左右重心转移", "慢起慢坐": "慢慢坐站", "双手往前推": "坐姿伸上背", "拉大腿后面": "坐姿伸腿后侧",
                   "左手扶稳，头和背成一条线": "左手扶稳，头别低", "平地双手扶稳，抽筋就停下坐稳": "双手扶稳，抽筋就坐下",
                   "双手扶稳桌子，脚尖点一下旁边，再收回": "双手扶稳固定台面，脚尖轻点侧方再收回", "\"推墙\"": "\"推墙俯卧撑\""]
        for alternate in [false, true] { for move in [nil, SupportedMove.toeTaps] {
            let program = try WorkoutPlan.practice(.ongoing, alternate: alternate).compose(stage: .ongoing).replacingBalance(move)
            var text = try XCTUnwrap(String(data: JSONEncoder().encode(program), encoding: .utf8))
            for (new, before) in old { text = text.replacingOccurrences(of: new, with: before) }
            let saved = try JSONDecoder().decode(SessionProgram.self, from: Data(text.utf8))
            XCTAssertNotEqual(saved, program)
            XCTAssertTrue(saved.isPlayable)
        } }
    }

    /// Different movements still make a stored plan invalid. Only the words are forgiven.
    func testAChangedMovementIsStillRefused() throws {
        let program = try WorkoutPlan.a.compose()
        let text = try XCTUnwrap(String(data: JSONEncoder().encode(program), encoding: .utf8)).replacingOccurrences(of: "\"weightShift\"", with: "\"chestOpen\"")
        XCTAssertFalse(try JSONDecoder().decode(SessionProgram.self, from: Data(text.utf8)).isPlayable)
    }

    func testTheElderIsAddressedAsNin() {
        let member = FamilyMember(name: "小敏", relation: "", role: .family, joined: true)
        let board = MemberBoard.build(members: [member], cache: [:], heard: [:], now: FamilyFixture.now, calendar: FamilyFixture.calendar)[0]
        XCTAssertEqual(board.status, "还没给你看")
        XCTAssertEqual(board.elderStatus, "还没给您看")
    }

    /// The invite page sends people to a row in settings. It must have that name.
    func testTheDeclinedPageNamesARealRow() {
        for se in [false, true] { XCTAssertTrue(WindowLayout.of(92, se).items.contains { $0.key == "谁能看我练没练" && $0.button == true }) }
        XCTAssertFalse(WindowLayout.all.values.flatMap(\.items).contains { $0.key == "同意" })
        XCTAssertTrue(InviteView.declinedAdvice("妈妈").contains("“谁能看我练没练”"))
        XCTAssertFalse(InviteView.declinedAdvice("妈妈").contains("“同意”"))
    }
}
