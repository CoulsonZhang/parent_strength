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

    private func boards(_ elders: [FamilyMember]? = nil, cache: FamilyCache? = nil, heard: [FamilyProfile: Date]? = nil,
                        now: Date? = nil) -> [MemberBoard] {
        MemberBoard.build(members: elders ?? FamilyFixture.elders, cache: cache ?? FamilyFixture.cache,
                         heard: heard ?? FamilyFixture.heard, now: now ?? FamilyFixture.now, calendar: FamilyFixture.calendar)
    }

    func testWindowShowsLatestDayMinutesAndPreviousWeek() {
        let now = FamilyFixture.date(2026,12,29,10)
        let mom = FamilyFixture.mother, dad = FamilyFixture.father
        let rows = boards(Array(FamilyFixture.elders.prefix(2)), cache:[
            mom: FamilyFixture.rows(mom,[FamilyFixture.date(2026,12,29)]),
            dad: FamilyFixture.rows(dad,[24,27].map { FamilyFixture.date(2026,12,$0) })
        ], heard:[mom:now,dad:now], now:now)
        XCTAssertEqual(MemberBoard.windowHeadline(rows,failed:false),"今天妈妈练过了")
        XCTAssertEqual(rows[0].windowDetail,"今天练过，18 分钟")
        XCTAssertEqual(rows[0].windowMonth(now),"十二月，练了 1 次")
        XCTAssertEqual(rows[1].windowStatus,"周日练过")
        XCTAssertEqual(rows[1].windowCount,"上周 2 次")
        XCTAssertEqual(MemberBoard.windowHeadline(rows,failed:true),MemberBoard.headline(rows,failed:true))
    }

    func testWindowKeepsUnknownDaysDistinct() {
        let row = boards()[2]
        XCTAssertEqual(row.windowDetail,row.status)
        XCTAssertFalse(row.windowDetail.contains("分钟"))
    }

    func testOverviewMatchesMockup() {
        let rows = boards()
        XCTAssertEqual(MemberBoard.headline(rows, failed: false), "今天妈妈练过了")
        XCTAssertEqual(rows.map(\.status), ["今天练过", "周三练过", "周二以后还没收到消息"])
        XCTAssertEqual(rows.map(\.countText), ["这周 2 次", "这周 1 次", "这周 1 次"])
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
        func line(_ elders: [FamilyMember], _ cache: FamilyCache, failed: Bool = false) -> String {
            let heard = Dictionary(uniqueKeysWithValues: cache.keys.map { ($0, FamilyFixture.now) })
            return MemberBoard.headline(boards(elders, cache: cache, heard: heard), failed: failed)
        }
        let old = FamilyFixture.rows(FamilyFixture.father, [FamilyFixture.date(2027, 1, 13)])
        XCTAssertEqual(line([], [:]), "先接上一位家里人的手机")
        XCTAssertEqual(line(all, FamilyFixture.cache, failed: true), "现在读不到消息，稍后再看")
        XCTAssertEqual(line([all[0]], FamilyFixture.cache.filter { $0.key == FamilyFixture.mother }), "今天妈妈练过了")
        XCTAssertEqual(line([all[1]], [FamilyFixture.father: old]), "这周还没有新的练习")
        var some = FamilyFixture.cache
        some[FamilyFixture.father] = old
        XCTAssertEqual(line(all, some), "今天妈妈练过了")
        // Nobody today: the week's answer.
        some[FamilyFixture.mother] = FamilyFixture.rows(FamilyFixture.mother, [FamilyFixture.date(2027, 1, 19)])
        XCTAssertEqual(line(all, some), "这周，妈妈和外婆练过了")
        some[FamilyFixture.father] = FamilyFixture.cache[FamilyFixture.father]
        XCTAssertEqual(line(all, some), "这周，三位长辈都练过了")
        let quiet = boards([all[2]], cache: FamilyFixture.cache.filter { $0.key == FamilyFixture.grandmother },
                           now: FamilyFixture.date(2027, 1, 28))
        XCTAssertEqual(MemberBoard.headline(quiet, failed: false), "外婆那边 9 天没有新消息")
    }

    func testStatesWithoutRecords() {
        var pending = FamilyFixture.elders[0]
        pending.owner = nil
        XCTAssertEqual(boards([pending], cache: [:])[0].status, "没有共享练习")
        pending.joined = false
        XCTAssertEqual(boards([pending], cache: [:])[0].status, "还没接上")
        XCTAssertEqual(boards([FamilyFixture.elders[0]], cache: [:])[0].status, "现在看不到记录")
        let waiting = boards([FamilyFixture.elders[0]], cache: [FamilyFixture.mother: []])[0]
        XCTAssertEqual(waiting.status, "已接上，等第一次练习")
        XCTAssertEqual(waiting.countText, "")
        // A share without a local label still appears.
        let unnamed = boards([], cache: [FamilyFixture.mother: []])
        XCTAssertEqual(unnamed.map(\.member.label), ["家人"])
    }

    func testDirectoryPersistsLabelsInOrder() throws {
        let directory = FamilyDirectory(defaults: defaults)
        FamilyFixture.elders.forEach(directory.save)
        var mother = FamilyFixture.elders[0]
        mother.relation = "岳母"
        mother.phone = MemberDetailView.dialable("138-0000 0000")
        directory.save(mother)
        directory.requester = "张敏"
        let reopened = FamilyDirectory(defaults: defaults)
        XCTAssertEqual(reopened.members.map(\.relation), ["岳母", "爸爸", "外婆"])
        XCTAssertEqual(reopened.members[0].phone, "13800000000")
        XCTAssertEqual(reopened.requester, "张敏")
        XCTAssertFalse(FamilyFixture.elders.map(\.mark).contains(reopened.newMember().mark))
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

    private let min = CircleContact(id: UUID(), name: "张敏", role: .family), qiang = CircleContact(id: UUID(), name: "李强", role: .family)

    func testConsentKeepsHistoryAndLatestDecisionWins() {
        let log = ConsentLog(defaults: defaults), profile = UUID()
        log.record(.granted, for: [min], profile: profile)
        log.record(.declined, for: [qiang], profile: profile)
        XCTAssertEqual(log.granted(profile), [min.id])
        log.record(.withdrawn, for: [min], profile: profile)
        XCTAssertEqual(log.granted(profile), [])
        XCTAssertEqual(log.history(profile).map(\.decision), [.granted, .declined, .withdrawn])
        XCTAssertEqual(Set(log.history(profile).map(\.scope)), [ShareConsent.trainingSummary])
        XCTAssertEqual(log.granted(UUID()), [])
    }

    func testConsentIsPerPersonNotPerNameOrCircle() {
        let log = ConsentLog(defaults: defaults), profile = UUID()
        log.record(.granted, for: [min, qiang], profile: profile)
        XCTAssertEqual(log.granted(profile), [min.id, qiang.id])
        // Someone who joins later, even with the same name, sees nothing until agreed to.
        XCTAssertFalse(log.granted(profile).contains(CircleContact(id: UUID(), name: "张敏", role: .family).id))
        log.record(.withdrawn, for: [qiang], profile: profile)
        XCTAssertEqual(log.granted(profile), [min.id])
    }

    func testOlderConsentDoesNotCoverTheCircle() throws {
        let log = ConsentLog(defaults: defaults), profile = UUID()
        let old = [ShareConsent(requester: "张敏", scope: "trainingDays", decision: .granted, decidedAt: .now),
                   ShareConsent(requester: "张敏", memberID: min.id, scope: "trainingDays", decision: .granted, decidedAt: .now),
                   ShareConsent(requester: "张敏", scope: ShareConsent.trainingSummary, decision: .granted, decidedAt: .now)]
        defaults.set(try JSONEncoder().encode(old), forKey: "shareConsent-" + profile.uuidString)
        XCTAssertEqual(log.history(profile), old)
        XCTAssertEqual(log.granted(profile), [])
        log.record(.granted, for: [min], profile: profile)
        XCTAssertEqual(log.granted(profile), [min.id])
    }

    func testJoiningACircle() async throws {
        let directory = FamilyDirectory(defaults: defaults), request = FamilyFixture.request
        try directory.join(request)
        XCTAssertEqual(directory.members.map(\.label), ["张敏", "张建国", "张伟"])
        XCTAssertEqual(directory.members.map(\.role), [.family, .elder, .family])
        XCTAssertEqual(directory.requester, "王秀兰")
        // Scanning again changes nothing, and the names given here stay.
        var daughter = directory.members[0]
        daughter.relation = "女儿"
        directory.save(daughter)
        try directory.join(request)
        let reopened = FamilyDirectory(defaults: defaults)
        XCTAssertEqual(reopened.members.map(\.label), ["女儿", "张建国", "张伟"])
        XCTAssertEqual(reopened.circleID, request.circleID)
        XCTAssertEqual(reopened.contacts.first?.id, request.memberID)
        // One circle per phone.
        let other = ShareRequest(circleID: UUID(), memberID: UUID(), memberName: "王秀兰", address: "", audience: [min])
        XCTAssertThrowsError(try reopened.join(other))
        XCTAssertEqual(reopened.members.count, 3)
        // Joining alone never records consent.
        XCTAssertEqual(ConsentLog(defaults: defaults).granted(request.memberID), [])
        do { _ = try await FixtureInviteService().redeem(code: "000000"); XCTFail("wrong code") } catch {}
        XCTAssertEqual(request.names, "张敏、张建国和张伟")
    }

    func testCircleIncludesFamilyMembersWhoTrain() throws {
        let rows = boards(FamilyFixture.family, cache: FamilyFixture.cache(shiftedBy: 0))
        XCTAssertTrue(MemberBoard.headline(rows, failed: false).hasPrefix("今天"))
        XCTAssertEqual(RecentSessions.text(try XCTUnwrap(rows[3].recent.first)), "11 分钟，做了一部分")
        XCTAssertEqual(RecentSessions.text(try XCTUnwrap(rows[0].recent.first)), "18 分钟，做完了")
        // A member who only looks is listed, but never counted as someone who did not train.
        XCTAssertEqual(MemberBoard.headline(boards([FamilyFixture.elderView[0]], cache: [:]), failed: false), "家里人练过以后，这里就能看到")
    }

    func testStoppingForDiscomfortLooksLikeAnyOtherShortWorkout() throws {
        func row(_ reason: WorkoutSession.EndReason) throws -> String {
            let session = WorkoutSession(person: Person(), startedAt: FamilyFixture.now)
            session.endedAt = FamilyFixture.now.addingTimeInterval(700)
            session.activeSeconds = 700
            session.endReason = reason
            if reason == .discomfort { session.checkIn = CheckIn(difficulty: .tooHard, discomforts: [.dizziness], completion: .partial) }
            return RecentSessions.text(try XCTUnwrap(SessionSummary(session)))
        }
        XCTAssertEqual(try row(.discomfort), try row(.stopped))
    }

    /// The consent page names every shared field. A new field must fail here until the copy and scope change.
    func testConsentNamesEverythingTheRecordShares() throws {
        let row = try XCTUnwrap(FamilyFixture.rows(FamilyFixture.mother, [FamilyFixture.now]).first)
        let fields = try XCTUnwrap(JSONSerialization.jsonObject(with: JSONEncoder().encode(row)) as? [String: Any])
        XCTAssertEqual(Set(fields.keys), ["version", "id", "profileID", "date", "status", "durationSeconds"])
        for part in ["哪天练", "练了多久", "有没有做完"] { XCTAssertTrue(ShareConsent.summary.contains(part), part) }
    }

    func testEveryCompanionHasArtAndSurvivesReopening() throws {
        let url = URL.temporaryDirectory.appending(path: UUID().uuidString + ".store")
        defer { for end in ["", "-shm", "-wal"] { try? FileManager.default.removeItem(atPath: url.path + end) } }
        func open() throws -> ModelContainer {
            try ModelContainer(for: DeviceIdentity.self, Person.self, WorkoutSession.self, CheckIn.self,
                               configurations: ModelConfiguration(url: url, cloudKitDatabase: .none))
        }
        XCTAssertEqual(Companion.allCases.count, 8)
        XCTAssertEqual(Set(Companion.allCases.map(\.look)).count, 8)
        for companion in Companion.allCases {
            for name in [companion.home, companion.portrait, companion.selectedPortrait] { XCTAssertNotNil(UIImage(named: name), name) }
            let store = try open()
            let context = store.mainContext
            let person = try context.fetch(FetchDescriptor<Person>()).first ?? Person()
            if person.modelContext == nil { context.insert(person) }
            try person.choose(companion, in: context)
            let reopened = try open()
            XCTAssertEqual(try reopened.mainContext.fetch(FetchDescriptor<Person>()).map(\.companion), [companion])
        }
        XCTAssertNotNil(UIImage(named: "v3_mountains"))
        XCTAssertFalse(Person().hasChosenCompanion)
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
