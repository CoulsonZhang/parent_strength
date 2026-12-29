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

/// The child's own list of elders. Labels stay on this phone.
@MainActor
final class FamilyDirectory: ObservableObject {
    private static let eldersKey = "familyElders"
    private static let nameKey = "familyRequesterName"
    private let defaults: UserDefaults
    @Published private(set) var elders: [Elder]
    @Published var requester: String { didSet { defaults.set(requester, forKey: Self.nameKey) } }

    init(defaults: UserDefaults = AppDefaults.store) {
        self.defaults = defaults
        elders = defaults.data(forKey: Self.eldersKey).flatMap { try? JSONDecoder().decode([Elder].self, from: $0) } ?? []
        requester = defaults.string(forKey: Self.nameKey) ?? ""
    }

    func newElder() -> Elder { Elder(name: "", relation: "", mark: .next(after: elders.map(\.mark))) }

    /// Order is the order added. It never follows counts, so this cannot become a ranking.
    func save(_ elder: Elder) {
        if let index = elders.firstIndex(where: { $0.id == elder.id }) { elders[index] = elder } else { elders.append(elder) }
        defaults.set(try? JSONEncoder().encode(elders), forKey: Self.eldersKey)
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

enum InviteStatus: Equatable { case waiting, accepted(FamilyProfile), declined }

/// Exchanges a child's draft for a short-lived code. The elder's phone still owns and creates the share.
@MainActor
protocol InviteService {
    var isAvailable: Bool { get }
    func create(for elder: Elder, requester: String) async throws -> Invite
    func status(of invite: Invite) async throws -> InviteStatus
}

/// No request service exists yet, so shipping builds say so instead of showing a dead code.
struct UnavailableInviteService: InviteService {
    let isAvailable = false
    func create(for elder: Elder, requester: String) async throws -> Invite { throw FamilyError.unavailable }
    func status(of invite: Invite) async throws -> InviteStatus { throw FamilyError.unavailable }
}

// MARK: Consent, on the elder's phone

struct ShareRequest: Equatable {
    let requester: String
    let elderName: String
    let address: String
}

struct ShareConsent: Codable, Equatable {
    enum Decision: String, Codable { case granted, declined, withdrawn }
    /// The only scope the consent screen describes.
    static let trainingDays = "trainingDays"
    let requester: String
    let scope: String
    let decision: Decision
    let decidedAt: Date
}

/// Decisions are kept per profile. Recording one does not publish anything.
struct ConsentLog {
    var defaults: UserDefaults = AppDefaults.store
    private func key(_ profile: UUID) -> String { "shareConsent-" + profile.uuidString }

    func history(_ profile: UUID) -> [ShareConsent] {
        defaults.data(forKey: key(profile)).flatMap { try? JSONDecoder().decode([ShareConsent].self, from: $0) } ?? []
    }

    func record(_ decision: ShareConsent.Decision, requester: String, profile: UUID, at date: Date = .now) {
        let entry = ShareConsent(requester: requester, scope: ShareConsent.trainingDays, decision: decision, decidedAt: date)
        defaults.set(try? JSONEncoder().encode(history(profile) + [entry]), forKey: key(profile))
    }

    /// People whose latest decision is still a yes.
    func granted(_ profile: UUID) -> [String] {
        var latest: [String: ShareConsent.Decision] = [:]
        var order: [String] = []
        for entry in history(profile) {
            if latest.updateValue(entry.decision, forKey: entry.requester) == nil { order.append(entry.requester) }
        }
        return order.filter { latest[$0] == .granted }
    }
}

#if DEBUG
// MARK: Fixtures

/// Synthetic family from the round 8 mockups. Only reachable through -demo launches and tests.
@MainActor
enum FamilyFixture {
    static let calendar = TrainingLog.mondayCalendar
    static func date(_ year: Int, _ month: Int, _ day: Int, _ hour: Int = 9, _ minute: Int = 0) -> Date {
        calendar.date(from: DateComponents(year: year, month: month, day: day, hour: hour, minute: minute))!
    }
    static let now = date(2027, 1, 22, 10, 8)
    static let request = ShareRequest(requester: "张敏", elderName: "王秀兰", address: "")

    private static func profile(_ digit: Int) -> FamilyProfile {
        FamilyProfile(owner: "fixture-\(digit)", profileID: UUID(uuidString: "AAAA0000-0000-4000-8000-00000000000\(digit)")!)
    }
    static let mother = profile(1), father = profile(2), grandmother = profile(3)

    static let elders: [Elder] = [("王秀兰", "妈妈", ElderMark.circle, mother), ("张建国", "爸爸", .square, father),
                                  ("李玉珍", "外婆", .begonia, grandmother)].map {
        Elder(id: $0.3.profileID, name: $0.0, relation: $0.1, mark: $0.2, owner: $0.3.owner, profileID: $0.3.profileID)
    }

    /// Rows go through the same projection as real sessions, so the fixture cannot drift from the wire format.
    static func rows(_ profile: FamilyProfile, _ dates: [Date]) -> [SessionSummary] {
        let person = Person()
        person.profileID = profile.profileID
        return dates.compactMap { start in
            let session = WorkoutSession(person: person, startedAt: start)
            session.endedAt = start.addingTimeInterval(1080)
            session.activeSeconds = 1080
            session.endReason = .completed
            return SessionSummary(session)
        }
    }

    static let cache: FamilyCache = [
        mother: rows(mother, [1, 4, 8, 15, 18, 22, 25, 29].map { date(2026, 12, $0) } + [1, 5, 8, 12, 19, 22].map { date(2027, 1, $0) }),
        father: rows(father, [2, 9, 16, 23, 30].map { date(2026, 12, $0) } + [6, 13, 20].map { date(2027, 1, $0) }),
        grandmother: rows(grandmother, [date(2027, 1, 11), date(2027, 1, 18)])
    ]
    static let heard: [FamilyProfile: Date] = [mother: now, father: now, grandmother: date(2027, 1, 19)]
}

@MainActor
final class FixtureInviteService: InviteService {
    let isAvailable = true
    var answer: InviteStatus = .waiting
    private var checks = 0

    func create(for elder: Elder, requester: String) async throws -> Invite {
        // .invalid can never resolve, so scanning a screenshot goes nowhere.
        Invite(url: URL(string: "https://yinglang.invalid/i/482916")!, code: "482916", expires: Date.now.addingTimeInterval(600))
    }

    func status(of invite: Invite) async throws -> InviteStatus {
        checks += 1
        return checks > 1 ? answer : .waiting
    }
}
#endif
