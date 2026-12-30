import Foundation

/// Someone else in the family circle, as listed on this phone. `relation` and `phone` never leave it.
struct FamilyMember: Codable, Equatable, Identifiable {
    /// The member's ID in the circle, the same on every phone.
    var id = UUID()
    var name: String
    var relation: String
    var role = DeviceIdentity.Role.elder
    /// In the circle, whether or not they train or share.
    var joined = false
    var mark: MemberMark = .circle
    /// How the app should address them. Empty means only "您".
    var address = ""
    var phone: String?
    // Set once they have agreed on their own phone.
    var owner: String?
    var profileID: UUID?

    var profile: FamilyProfile? {
        guard let owner, let profileID else { return nil }
        return FamilyProfile(owner: owner, profileID: profileID)
    }
    var surname: String { ChineseName(name).surname }
    /// What this phone's user calls them. Falls back to the name they joined with.
    var label: String { !relation.isEmpty ? relation : !name.isEmpty ? name : "家人" }
}

struct ChineseName {
    let surname: String
    let given: String
    private static let compound = ["欧阳", "司马", "上官", "诸葛", "司徒", "东方", "皇甫", "尉迟", "公孙", "慕容", "令狐", "夏侯"]

    init(_ full: String) {
        let name = full.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let first = name.unicodeScalars.first, (0x4E00...0x9FFF).contains(first.value) else {
            surname = String(name.prefix(1))
            given = ""
            return
        }
        let count = name.count > 2 && Self.compound.contains(String(name.prefix(2))) ? 2 : 1
        surname = String(name.prefix(count))
        given = String(name.dropFirst(count))
    }

    /// Ready-made ways to address someone. Unknown name shapes offer nothing rather than a guess.
    var suggestions: [String] { given.isEmpty ? [] : [surname + "老师", given] }
}

/// One member's row and detail, derived from ProfileStats.dashboard. Day, duration and completion only.
struct MemberBoard: Identifiable {
    enum State { case pending, notSharing, unavailable, waitingFirst, active }
    enum Day { case trained, none, unknown, future }
    struct Week: Equatable {
        let start: Date
        let count: Int
        let unknown: Bool
    }

    let member: FamilyMember
    let state: State
    let weeklyCount: Int
    let days: Set<Date>
    /// Newest first.
    let recent: [SessionSummary]
    /// Last day we can speak for. Later days without a record stay unknown.
    let heardThrough: Date?
    let now: Date
    let calendar: Calendar
    var id: UUID { member.id }

    static func build(members: [FamilyMember], cache: FamilyCache, heard: [FamilyProfile: Date], now: Date,
                      calendar: Calendar) -> [MemberBoard] {
        let stats = ProfileStats.dashboard(cache, now: now, calendar: calendar, recentLimit: .max)
        let known = Set(members.compactMap(\.profile))
        // A share accepted through the system sheet has no local label yet. Show it rather than drop it.
        let unnamed = cache.keys.filter { !known.contains($0) }.sorted { $0.profileID.uuidString < $1.profileID.uuidString }
        var marks = members.map(\.mark)
        let extra = unnamed.map { profile -> FamilyMember in
            let mark = MemberMark.next(after: marks)
            marks.append(mark)
            return FamilyMember(id: profile.profileID, name: "", relation: "", joined: true, mark: mark, owner: profile.owner, profileID: profile.profileID)
        }
        return (members + extra).map { member in
            let row = member.profile.flatMap { stats[$0] }
            let days = Set((row?.recent ?? []).compactMap { $0.day(in: calendar) }.map(calendar.startOfDay))
            let state: State = member.profile == nil ? (member.joined ? .notSharing : .pending) : row == nil ? .unavailable : days.isEmpty ? .waitingFirst : .active
            let message = member.profile.flatMap { heard[$0] }.map(calendar.startOfDay)
            return MemberBoard(member: member, state: state, weeklyCount: row?.weeklyCount ?? 0, days: days, recent: row?.recent ?? [],
                              heardThrough: [message, days.max()].compactMap { $0 }.max(), now: now, calendar: calendar)
        }
    }

    /// This phone's own person. The phone knows every day, so nothing is unknown.
    static func own(_ person: Person, name: String = "", mark: MemberMark = .square, now: Date = .now,
                    calendar: Calendar = TrainingLog.mondayCalendar) -> MemberBoard {
        let log = TrainingLog(person, calendar: calendar)
        let rows = (person.sessions ?? []).compactMap(SessionSummary.init).sorted { $0.date > $1.date }
        return MemberBoard(member: FamilyMember(name: name, relation: "", joined: true, mark: mark), state: .active,
                           weeklyCount: log.count(in: .weekOfYear, of: now), days: log.days, recent: rows,
                           heardThrough: calendar.startOfDay(for: now), now: now, calendar: calendar)
    }

    private var today: Date { calendar.startOfDay(for: now) }

    func day(_ date: Date) -> Day {
        let date = calendar.startOfDay(for: date)
        if days.contains(date) { return .trained }
        if date > today { return .future }
        guard let heardThrough, date <= heardThrough else { return .unknown }
        return .none
    }

    var week: [Day] {
        guard let start = calendar.dateInterval(of: .weekOfYear, for: now)?.start else { return [] }
        return (0..<7).compactMap { calendar.date(byAdding: .day, value: $0, to: start) }.map(day)
    }

    func weeks(_ count: Int = 8) -> [Week] {
        guard let current = calendar.dateInterval(of: .weekOfYear, for: now)?.start else { return [] }
        return (0..<count).reversed().compactMap { back in
            guard let start = calendar.date(byAdding: .weekOfYear, value: -back, to: current),
                  let end = calendar.date(byAdding: .weekOfYear, value: 1, to: start) else { return nil }
            let trained = days.filter { $0 >= start && $0 < end }.count
            return Week(start: start, count: trained, unknown: trained == 0 && (heardThrough.map { $0 < start } ?? true))
        }
    }

    func count(inMonth month: Date) -> Int {
        days.filter { calendar.isDate($0, equalTo: month, toGranularity: .month) }.count
    }

    var silentDays: Int? {
        heardThrough.flatMap { calendar.dateComponents([.day], from: $0, to: today).day }
    }

    /// The line under the elder's name.
    var status: String {
        switch state {
        case .pending: return "还没接上"
        case .notSharing: return "还没给你看"
        case .unavailable: return "现在看不到新记录"
        case .waitingFirst: return "接上了，还没收到练习消息"
        case .active: break
        }
        guard let last = days.max() else { return "还没练过" }
        if last == today { return "今天练过" }
        // Two quiet days after a known message: say what is missing instead of implying a skipped day.
        if let heardThrough, heardThrough > last, let silent = silentDays, silent >= 2 {
            return "\(name(of: heardThrough))以后没有新消息"
        }
        return "\(name(of: last))练过"
    }

    /// The last day we know of, for a page that cannot be refreshed. Nil when nothing was ever received.
    var lastSeen: String? { days.max().map { $0 == today ? "今天练过" : "\(name(of: $0))练过" } }

    /// The same line on an elder's phone, which says 您.
    var elderStatus: String { state == .notSharing ? "还没给您看" : status }

    var countText: String {
        switch state {
        case .active:
            if weeklyCount > 0 { return "这周 \(weeklyCount) 次" }
            let before = weeks(2).first?.count ?? 0
            // No message is not a zero.
            return before > 0 ? "上周 \(before) 次" : ""
        default: return ""
        }
    }

    private func name(of date: Date) -> String {
        // Within the last six days a weekday can only mean one date.
        if let gap = calendar.dateComponents([.day], from: calendar.startOfDay(for: date), to: today).day, (0..<7).contains(gap) {
            return "周" + WeekStrip.names[(calendar.component(.weekday, from: date) + 5) % 7]
        }
        let parts = calendar.dateComponents([.month, .day], from: date)
        return "\(parts.month!) 月 \(parts.day!) 日"
    }

    /// First sentence of the overview: the answer, before any detail.
    static func headline(_ boards: [MemberBoard], failed: Bool) -> String {
        let unreadable = "现在看不到新记录，稍后再试"
        if failed { return unreadable }
        let connected = boards.filter { $0.state == .active || $0.state == .waitingFirst }
        guard !connected.isEmpty else {
            if boards.contains(where: { $0.state == .unavailable }) { return unreadable }
            return boards.isEmpty ? "先接上一位家里人的手机" : "家里人同意以后，这里能看到"
        }
        if let quiet = connected.first(where: { $0.state == .active && ($0.silentDays ?? 0) > 7 }) {
            return "有 \(quiet.silentDays!) 天没收到\(quiet.member.label)的新消息了"
        }
        let today = connected.filter { $0.day($0.now) == .trained }
        if (1...2).contains(today.count) { return "今天\(today.map(\.member.label).joined(separator: "和"))练过了" }
        let trained = connected.filter { $0.weeklyCount > 0 }
        if trained.isEmpty { return "这周还没收到新消息" }
        if connected.count == 1 { return "\(connected[0].member.label)这周练过了" }
        let numbers = ["两", "三", "四", "五", "六", "七", "八", "九", "十"]
        if trained.count == connected.count {
            let number = connected.count - 2 < numbers.count ? numbers[connected.count - 2] : " \(connected.count) "
            return "这周，\(number)位\(connected.allSatisfy { $0.member.role == .elder } ? "长辈" : "家人")都练过了"
        }
        if connected.count >= 4 { return "这周有 \(trained.count) 位练过了" }
        return "这周，\(trained.map(\.member.label).joined(separator: "和"))练过了"
    }
}
