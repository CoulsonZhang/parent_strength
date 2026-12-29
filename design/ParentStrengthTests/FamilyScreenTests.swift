import SwiftData
import SwiftUI
import XCTest
@testable import ParentStrength

@MainActor
final class FamilyScreenTests: XCTestCase {
    private var defaults: UserDefaults!
    private let suite = "FamilyScreenTests"

    override func setUp() async throws {
        defaults = UserDefaults(suiteName: suite)
        defaults.removePersistentDomain(forName: suite)
    }

    private func boards(_ elders: [Elder]? = nil, cache: FamilyCache? = nil, heard: [FamilyProfile: Date]? = nil,
                        now: Date? = nil) -> [ElderBoard] {
        ElderBoard.build(elders: elders ?? FamilyFixture.elders, cache: cache ?? FamilyFixture.cache,
                         heard: heard ?? FamilyFixture.heard, now: now ?? FamilyFixture.now, calendar: FamilyFixture.calendar)
    }

    func testOverviewMatchesMockup() {
        let rows = boards()
        XCTAssertEqual(ElderBoard.headline(rows, failed: false), "这周，三位长辈都练过了")
        XCTAssertEqual(rows.map(\.status), ["今天练过", "周三练过", "周二以后还没收到消息"])
        XCTAssertEqual(rows.map(\.countText), ["2 次", "1 次", "1 次"])
        XCTAssertEqual(rows[0].week, [.none, .trained, .none, .none, .trained, .future, .future])
        XCTAssertEqual(rows[2].week, [.trained, .none, .unknown, .unknown, .unknown, .future, .future])
        XCTAssertEqual(FamilyOverview.stamp(FamilyFixture.now), "1 月 22 日，周五，10:08 更新")
    }

    func testDetailUsesFullHistoryAndAgreesWithDashboard() throws {
        let mother = boards()[0]
        XCTAssertEqual(mother.weeks().map(\.count), [2, 1, 2, 2, 2, 2, 1, 2])
        XCTAssertEqual(mother.count(inMonth: FamilyFixture.now), 6)
        let stats = ProfileStats.dashboard(FamilyFixture.cache, now: FamilyFixture.now, calendar: FamilyFixture.calendar)
        XCTAssertEqual(mother.weeklyCount, stats[FamilyFixture.mother]?.weeklyCount)
        XCTAssertEqual(mother.weeks().last?.count, mother.weeklyCount)
    }

    func testDuplicateDaysAndFutureRowsDoNotCount() {
        let days = [FamilyFixture.date(2027, 1, 19), FamilyFixture.date(2027, 1, 19, 18), FamilyFixture.date(2027, 1, 23)]
        let row = boards(cache: [FamilyFixture.mother: FamilyFixture.rows(FamilyFixture.mother, days)])[0]
        XCTAssertEqual(row.weeklyCount, 1)
        XCTAssertEqual(row.days.count, 1)
    }

    func testMissingMessagesAreNeverShownAsSkippedDays() {
        // Live data has no receipt time, so nothing after the last session can be claimed.
        let rows = boards(heard: [:])
        XCTAssertEqual(rows[1].week, [.none, .none, .trained, .unknown, .unknown, .future, .future])
        XCTAssertEqual(rows[1].status, "周三练过")
        let later = boards(heard: [:], now: FamilyFixture.date(2027, 2, 5))[1]
        XCTAssertEqual(later.week.prefix(5), [.unknown, .unknown, .unknown, .unknown, .unknown])
        XCTAssertEqual(later.weeks().suffix(2).map(\.unknown), [true, true])
        XCTAssertEqual(later.countText, "还没有")
    }

    func testHeadlines() {
        let all = FamilyFixture.elders
        func line(_ elders: [Elder], _ cache: FamilyCache, failed: Bool = false) -> String {
            let heard = Dictionary(uniqueKeysWithValues: cache.keys.map { ($0, FamilyFixture.now) })
            return ElderBoard.headline(boards(elders, cache: cache, heard: heard), failed: failed)
        }
        let old = FamilyFixture.rows(FamilyFixture.father, [FamilyFixture.date(2027, 1, 13)])
        XCTAssertEqual(line([], [:]), "先接上一位长辈的手机")
        XCTAssertEqual(line(all, FamilyFixture.cache, failed: true), "现在读不到消息，稍后再看")
        XCTAssertEqual(line([all[0]], FamilyFixture.cache.filter { $0.key == FamilyFixture.mother }), "妈妈这周练过了")
        XCTAssertEqual(line([all[1]], [FamilyFixture.father: old]), "这周还没有新的练习")
        var some = FamilyFixture.cache
        some[FamilyFixture.father] = old
        XCTAssertEqual(line(all, some), "这周，妈妈和外婆练过了")
        let quiet = boards([all[2]], cache: FamilyFixture.cache.filter { $0.key == FamilyFixture.grandmother },
                           now: FamilyFixture.date(2027, 1, 28))
        XCTAssertEqual(ElderBoard.headline(quiet, failed: false), "外婆那边 9 天没有新消息")
    }

    func testStatesWithoutRecords() {
        var pending = FamilyFixture.elders[0]
        pending.owner = nil
        XCTAssertEqual(boards([pending], cache: [:])[0].status, "等TA点“同意”")
        XCTAssertEqual(boards([FamilyFixture.elders[0]], cache: [:])[0].status, "现在看不到记录")
        let waiting = boards([FamilyFixture.elders[0]], cache: [FamilyFixture.mother: []])[0]
        XCTAssertEqual(waiting.status, "已接上，等第一次练习")
        XCTAssertEqual(waiting.countText, "")
        // A share without a local label still appears.
        let unnamed = boards([], cache: [FamilyFixture.mother: []])
        XCTAssertEqual(unnamed.map(\.elder.relation), ["长辈"])
    }

    func testDirectoryPersistsLabelsInOrder() throws {
        let directory = FamilyDirectory(defaults: defaults)
        FamilyFixture.elders.forEach(directory.save)
        var mother = FamilyFixture.elders[0]
        mother.relation = "岳母"
        mother.phone = ElderDetailView.dialable("138-0000 0000")
        directory.save(mother)
        directory.requester = "张敏"
        let reopened = FamilyDirectory(defaults: defaults)
        XCTAssertEqual(reopened.elders.map(\.relation), ["岳母", "爸爸", "外婆"])
        XCTAssertEqual(reopened.elders[0].phone, "13800000000")
        XCTAssertEqual(reopened.requester, "张敏")
        XCTAssertFalse(FamilyFixture.elders.map(\.mark).contains(reopened.newElder().mark))
    }

    func testAddressSuggestions() {
        XCTAssertEqual(ChineseName("王秀兰").suggestions, ["王老师", "秀兰"])
        XCTAssertEqual(ChineseName("欧阳明").suggestions, ["欧阳老师", "明"])
        XCTAssertEqual(ChineseName("Mary").suggestions, [])
        XCTAssertEqual(ChineseName("").suggestions, [])
        XCTAssertEqual(AddressChoice(address: "", name: "王秀兰"), .you)
        XCTAssertEqual(AddressChoice(address: "王老师", name: "王秀兰"), .suggested("王老师"))
        XCTAssertEqual(AddressChoice(address: "兰姐", name: "王秀兰"), .custom)
        XCTAssertEqual(AddressChoice.custom.address(custom: "  一二三四五六七 "), "一二三四五六")
    }

    func testInviteExpiryCodeAndQR() async throws {
        let service = FixtureInviteService()
        service.answer = .accepted(FamilyFixture.mother)
        let invite = try await service.create(for: FamilyFixture.elders[0], requester: "张敏")
        XCTAssertEqual(invite.spacedCode, "482 916")
        XCTAssertEqual(invite.minutesLeft(at: invite.expires.addingTimeInterval(-600)), 10)
        XCTAssertEqual(invite.minutesLeft(at: invite.expires.addingTimeInterval(-1)), 1)
        XCTAssertEqual(invite.minutesLeft(at: invite.expires), 0)
        let first = try await service.status(of: invite), second = try await service.status(of: invite)
        XCTAssertEqual([first, second], [.waiting, .accepted(FamilyFixture.mother)])
        // The drawn code must read back as the link.
        let image = try XCTUnwrap(InviteView.qr(invite.url.absoluteString)?.cgImage)
        let large = CIImage(cgImage: image).transformed(by: .init(scaleX: 8, y: 8))
        let detector = CIDetector(ofType: CIDetectorTypeQRCode, context: nil, options: nil)
        XCTAssertEqual((detector?.features(in: large).first as? CIQRCodeFeature)?.messageString, invite.url.absoluteString)
        do {
            _ = try await UnavailableInviteService().create(for: FamilyFixture.elders[0], requester: "张敏")
            XCTFail("No service should mean no code")
        } catch {}
    }

    func testConsentKeepsHistoryAndLatestDecisionWins() {
        let log = ConsentLog(defaults: defaults), profile = UUID()
        log.record(.granted, requester: "张敏", profile: profile)
        log.record(.declined, requester: "李强", profile: profile)
        XCTAssertEqual(log.granted(profile), ["张敏"])
        log.record(.withdrawn, requester: "张敏", profile: profile)
        XCTAssertEqual(log.granted(profile), [])
        XCTAssertEqual(log.history(profile).map(\.decision), [.granted, .declined, .withdrawn])
        XCTAssertEqual(Set(log.history(profile).map(\.scope)), [ShareConsent.trainingDays])
        XCTAssertEqual(log.granted(UUID()), [])
    }

    func testEveryCompanionHasArtAndSurvivesReopening() throws {
        let url = URL.temporaryDirectory.appending(path: UUID().uuidString + ".store")
        defer { for end in ["", "-shm", "-wal"] { try? FileManager.default.removeItem(atPath: url.path + end) } }
        func open() throws -> ModelContainer {
            try ModelContainer(for: Person.self, WorkoutSession.self, CheckIn.self,
                               configurations: ModelConfiguration(url: url, cloudKitDatabase: .none))
        }
        XCTAssertEqual(Companion.allCases.count, 8)
        XCTAssertEqual(Set(Companion.allCases.map(\.look)).count, 8)
        for companion in Companion.allCases {
            for name in [companion.home, companion.portrait, companion.selectedPortrait] { XCTAssertNotNil(UIImage(named: name), name) }
            let store = try open()
            try Person.find(.mother, in: store.mainContext).choose(companion, in: store.mainContext)
            let reopened = try open()
            XCTAssertEqual(Person.find(.mother, in: reopened.mainContext).companion, companion)
            XCTAssertFalse(Person.find(.father, in: reopened.mainContext).hasChosenCompanion)
        }
        XCTAssertNotNil(UIImage(named: "v3_mountains"))
        XCTAssertEqual(Companion(id: "default"), .min)
        XCTAssertEqual(Companion(id: "oak"), .min)
    }

    func testGreetingsAndDates() {
        let hours = [6: "上午好", 11: "中午好", 15: "下午好", 20: "晚上好", 2: "晚上好"]
        for (hour, text) in hours {
            XCTAssertEqual(HomeView.greeting(FamilyFixture.date(2027, 1, 22, hour), calendar: FamilyFixture.calendar), text)
        }
        XCTAssertEqual(HomeView.date(FamilyFixture.now, calendar: FamilyFixture.calendar), "1 月 22 日，星期五")
    }
}
