import Foundation

/// Preferences for this phone. Demo launches use a throwaway suite.
enum AppDefaults {
    static var store: UserDefaults {
        #if DEBUG
        if Demo.isActive { return Demo.defaults }
        #endif
        return .standard
    }
}

/// The family circle as this phone knows it: who is in it, and what this phone's user calls them.
/// One circle per phone. Nothing here is uploaded.
@MainActor
final class FamilyDirectory: ObservableObject {
    private static let membersKey = "familyMembers"
    private static let nameKey = "familyRequesterName"
    private static let circleKey = "familyCircle"

    private struct Circle: Codable {
        var id = UUID()
        /// This phone's own place in the circle.
        var me = UUID()
    }

    private let defaults: UserDefaults
    private var circle: Circle?
    @Published private(set) var members: [FamilyMember]
    @Published var requester: String { didSet { defaults.set(requester, forKey: Self.nameKey) } }
    var circleID: UUID? { circle?.id }
    var joined: [FamilyMember] { members.filter(\.joined) }

    init(defaults: UserDefaults = AppDefaults.store) {
        self.defaults = defaults
        func load<T: Decodable>(_ type: T.Type, _ key: String) -> T? {
            defaults.data(forKey: key).flatMap { try? JSONDecoder().decode(type, from: $0) }
        }
        members = load([FamilyMember].self, Self.membersKey) ?? []
        circle = load(Circle.self, Self.circleKey)
        requester = defaults.string(forKey: Self.nameKey) ?? ""
    }

    func newMember(_ role: DeviceIdentity.Role = .elder) -> FamilyMember {
        FamilyMember(name: "", relation: "", role: role, mark: .next(after: members.map(\.mark)))
    }

    /// Order is the order added. It never follows counts, so this cannot become a ranking.
    func save(_ member: FamilyMember) {
        if circle == nil { circle = Circle() }
        if let index = members.firstIndex(where: { $0.id == member.id }) { members[index] = member } else { members.append(member) }
        persist()
    }

    /// Who will see a new member's days once that member agrees.
    var contacts: [CircleContact] {
        (circle.map { [CircleContact(id: $0.me, name: requester, role: .family)] } ?? [])
            + joined.map { CircleContact(id: $0.id, name: $0.name, role: $0.role) }
    }

    /// Takes the place an invitation offered. Seeing the family never shares anything by itself.
    func join(_ request: ShareRequest) throws {
        guard circle == nil || circle?.id == request.circleID || joined.isEmpty else { throw FamilyError.otherCircle }
        if circle?.id != request.circleID { members = [] }
        circle = Circle(id: request.circleID, me: request.memberID)
        if requester.isEmpty { requester = request.memberName }
        for contact in request.audience where contact.id != request.memberID && !members.contains(where: { $0.id == contact.id }) {
            var member = newMember(contact.role)
            member.id = contact.id
            member.name = contact.name
            member.joined = true
            members.append(member)
        }
        persist()
    }

    private func persist() {
        defaults.set(try? JSONEncoder().encode(members), forKey: Self.membersKey)
        defaults.set(try? JSONEncoder().encode(circle), forKey: Self.circleKey)
    }
}

/// Where the family screens get their data. Demo launches swap in samples.
@MainActor
struct FamilySource {
    var invites: InviteService = UnavailableInviteService()
    var fixture: (([FamilyMember]) -> FamilyCache)?
    var heard: [FamilyProfile: Date] = [:]
    var clock: () -> Date = { .now }

    func boards(_ directory: FamilyDirectory, _ sharing: FamilySharing) -> [MemberBoard] {
        let accepted = fixture?(directory.members) ?? sharing.cache
        return MemberBoard.build(members: directory.members, cache: FamilyCircle(local: nil, accepted: accepted).feeds,
                                 heard: heard, now: clock(), calendar: TrainingLog.mondayCalendar)
    }

    func failed(_ sharing: FamilySharing) -> Bool {
        #if DEBUG
        if Demo.name == "familyOffline" { return true }
        #endif
        return fixture == nil && sharing.lastError != nil
    }
}

// MARK: Invitations

struct Invite: Equatable {
    let url: URL
    let code: String
    let expires: Date

    var spacedCode: String { code.prefix(3) + " " + code.dropFirst(3) }
    func minutesLeft(at now: Date) -> Int { max(0, Int((expires.timeIntervalSince(now) / 60).rounded(.up))) }
}

/// Someone who only looks joins without a profile.
enum InviteStatus: Equatable { case waiting, accepted(FamilyProfile?), declined }

/// Exchanges a draft member for a short-lived code. Whoever trains still owns and creates their own share.
@MainActor
protocol InviteService {
    var isAvailable: Bool { get }
    func create(for member: FamilyMember, requester: String) async throws -> Invite
    func status(of invite: Invite) async throws -> InviteStatus
    /// On the invited phone: turns the scanned or typed code into the place it offers.
    func redeem(code: String) async throws -> ShareRequest
}

/// No request service exists yet, so shipping builds say so instead of showing a dead code.
struct UnavailableInviteService: InviteService {
    let isAvailable = false
    func create(for member: FamilyMember, requester: String) async throws -> Invite { throw FamilyError.unavailable }
    func status(of invite: Invite) async throws -> InviteStatus { throw FamilyError.unavailable }
    func redeem(code: String) async throws -> ShareRequest { throw FamilyError.unavailable }
}

// MARK: Consent, on the phone of whoever trains

struct CircleContact: Codable, Equatable {
    let id: UUID
    let name: String
    let role: DeviceIdentity.Role
}

struct ShareRequest: Equatable {
    let circleID: UUID
    /// The place offered to this phone.
    let memberID: UUID
    let memberName: String
    let address: String
    /// Everyone who would see this person's days. Someone who joins later has to be agreed to separately.
    let audience: [CircleContact]

    var names: String { Self.list(audience.map(\.name)) }

    static func list(_ names: [String]) -> String {
        guard names.count > 1, let last = names.last else { return names.first ?? "" }
        return names.dropLast().joined(separator: "、") + "和" + last
    }
}

struct ShareConsent: Codable, Equatable {
    enum Decision: String, Codable { case granted, declined, withdrawn }
    /// Everything SessionSummary carries: day, duration and whether the workout was finished.
    /// Change this value whenever the shared fields change, so earlier answers stop counting.
    static let trainingSummary = "trainingSummary"
    static let summary = "哪天练、练了多久、有没有做完"
    let requester: String
    /// Missing in answers from before round 16, which named nobody in a circle and so cover nobody.
    var memberID: UUID?
    let scope: String
    let decision: Decision
    let decidedAt: Date
}

/// Decisions are kept per profile and per person who may look. Recording one does not publish anything.
struct ConsentLog {
    var defaults: UserDefaults = AppDefaults.store
    private func key(_ profile: UUID) -> String { "shareConsent-" + profile.uuidString }

    func history(_ profile: UUID) -> [ShareConsent] {
        defaults.data(forKey: key(profile)).flatMap { try? JSONDecoder().decode([ShareConsent].self, from: $0) } ?? []
    }

    func record(_ decision: ShareConsent.Decision, for viewers: [CircleContact], profile: UUID, at date: Date = .now) {
        let entries = viewers.map {
            ShareConsent(requester: $0.name, memberID: $0.id, scope: ShareConsent.trainingSummary, decision: decision, decidedAt: date)
        }
        defaults.set(try? JSONEncoder().encode(history(profile) + entries), forKey: key(profile))
    }

    /// Members whose latest decision is still a yes to what is shared today.
    func granted(_ profile: UUID) -> Set<UUID> {
        var latest: [UUID: ShareConsent] = [:]
        for entry in history(profile) { if let id = entry.memberID { latest[id] = entry } }
        return Set(latest.filter { $0.value.decision == .granted && $0.value.scope == ShareConsent.trainingSummary }.keys)
    }
}

#if DEBUG
// MARK: Fixtures

/// Synthetic family. Only reachable through -demo launches and tests.
@MainActor
enum FamilyFixture {
    static let calendar = TrainingLog.mondayCalendar
    static func date(_ year: Int, _ month: Int, _ day: Int, _ hour: Int = 9, _ minute: Int = 0) -> Date {
        calendar.date(from: DateComponents(year: year, month: month, day: day, hour: hour, minute: minute))!
    }
    static let now = date(2027, 1, 22, 10, 8)

    private static func id(_ digit: Int) -> UUID { UUID(uuidString: "AAAA0000-0000-4000-8000-00000000000\(digit)")! }
    private static func profile(_ digit: Int) -> FamilyProfile { FamilyProfile(owner: "fixture-\(digit)", profileID: id(digit)) }
    static let mother = profile(1), father = profile(2), grandmother = profile(3), brother = profile(4)

    private static func member(_ name: String, _ relation: String, _ role: DeviceIdentity.Role, _ mark: MemberMark,
                               _ profile: FamilyProfile?, id: UUID? = nil) -> FamilyMember {
        FamilyMember(id: id ?? profile!.profileID, name: name, relation: relation, role: role, joined: true, mark: mark,
                     owner: profile?.owner, profileID: profile?.profileID)
    }

    /// The circle on the daughter's phone. She only looks. Her brother trains and shares too.
    static let elders = [member("王秀兰", "妈妈", .elder, .circle, mother), member("张建国", "爸爸", .elder, .square, father),
                         member("李玉珍", "外婆", .elder, .begonia, grandmother)]
    static let family = elders + [member("张伟", "哥哥", .family, .diamond, brother)]

    /// The same circle on 王秀兰's own phone.
    static let request = ShareRequest(circleID: id(9), memberID: id(1), memberName: "王秀兰", address: "", audience: [
        CircleContact(id: id(5), name: "张敏", role: .family), CircleContact(id: id(2), name: "张建国", role: .elder),
        CircleContact(id: id(4), name: "张伟", role: .family)
    ])
    static let elderView = [member("张敏", "女儿", .family, .leaf, nil, id: id(5)), member("张建国", "老伴", .elder, .diamond, father),
                            member("张伟", "儿子", .family, .begonia, brother)]

    /// Rows go through the same projection as real sessions, so the fixture cannot drift from the wire format.
    static func rows(_ profile: FamilyProfile, _ dates: [Date], partial: Set<Int> = []) -> [SessionSummary] {
        let person = Person()
        person.profileID = profile.profileID
        return dates.enumerated().compactMap { index, start in
            let session = WorkoutSession(person: person, startedAt: start)
            let half = partial.contains(index)
            session.endedAt = start.addingTimeInterval(1080)
            session.activeSeconds = half ? 660 : 1080
            session.endReason = half ? .stopped : .completed
            session.recordFeedback(.moderate, [.none], completion: half ? .partial : .full)
            return SessionSummary(session)
        }
    }

    /// The three elders only. `cache(shiftedBy:)` adds the brother.
    static let cache = cache().filter { $0.key != brother }
    static let heard = heard()

    /// `days` slides the whole sample so a demo reads as this week.
    static func cache(shiftedBy days: Int = 0) -> FamilyCache {
        func at(_ year: Int, _ month: Int, _ list: [Int]) -> [Date] {
            list.map { calendar.date(byAdding: .day, value: days, to: date(year, month, $0))! }
        }
        return [
            mother: rows(mother, at(2026, 12, [1, 4, 8, 15, 18, 22, 25, 29]) + at(2027, 1, [1, 5, 8, 12, 19, 22]), partial: [11]),
            father: rows(father, at(2026, 12, [2, 9, 16, 23, 30]) + at(2027, 1, [6, 13, 20])),
            grandmother: rows(grandmother, at(2027, 1, [11, 18])),
            brother: rows(brother, at(2027, 1, [3, 10, 17, 21]), partial: [3])
        ]
    }

    static func heard(shiftedBy days: Int = 0) -> [FamilyProfile: Date] {
        [mother: now, father: now, grandmother: date(2027, 1, 19), brother: now]
            .mapValues { calendar.date(byAdding: .day, value: days, to: $0)! }
    }
}

@MainActor
final class FixtureInviteService: InviteService {
    let isAvailable = true
    var answer: InviteStatus = .waiting
    private var checks = 0

    func create(for member: FamilyMember, requester: String) async throws -> Invite {
        // .invalid can never resolve, so scanning a screenshot goes nowhere.
        Invite(url: URL(string: "https://yinglang.invalid/i/482916")!, code: "482916", expires: Date.now.addingTimeInterval(600))
    }

    func status(of invite: Invite) async throws -> InviteStatus {
        checks += 1
        return checks > 1 ? answer : .waiting
    }

    func redeem(code: String) async throws -> ShareRequest {
        guard code == "482916" else { throw FamilyError.invalidShare }
        return FamilyFixture.request
    }
}
#endif
