import Foundation

/// What this child calls an elder. Kept on the child's phone and never shared.
struct Elder: Codable, Equatable, Identifiable {
    var id = UUID()
    var name: String
    var relation: String
    var mark: ElderMark = .circle
    /// How the app addresses the elder. Empty means only "您".
    var address = ""
    var phone: String?
    // Set once the elder has agreed on their own phone.
    var owner: String?
    var profileID: UUID?

    var profile: FamilyProfile? {
        guard let owner, let profileID else { return nil }
        return FamilyProfile(owner: owner, profileID: profileID)
    }
    var surname: String { ChineseName(name).surname }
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

/// One elder's row and detail, derived from ProfileStats.dashboard. Training days only.
struct ElderBoard: Identifiable {
    enum State { case pending, unavailable, waitingFirst, active }
    enum Day { case trained, none, unknown, future }
    struct Week: Equatable {
        let start: Date
        let count: Int
        let unknown: Bool
    }

    let elder: Elder
    let state: State
    let weeklyCount: Int
    let days: Set<Date>
    /// Last day we can speak for. Later days without a record stay unknown.
    let heardThrough: Date?
    let now: Date
    let calendar: Calendar
    var id: UUID { elder.id }

    static func build(elders: [Elder], cache: FamilyCache, heard: [FamilyProfile: Date], now: Date,
                      calendar: Calendar) -> [ElderBoard] {
        let stats = ProfileStats.dashboard(cache, now: now, calendar: calendar, recentLimit: .max)
        let known = Set(elders.compactMap(\.profile))
        // A share accepted through the system sheet has no local label yet. Show it rather than drop it.
        let unnamed = cache.keys.filter { !known.contains($0) }.sorted { $0.profileID.uuidString < $1.profileID.uuidString }
        var marks = elders.map(\.mark)
        let extra = unnamed.map { profile -> Elder in
            let mark = ElderMark.next(after: marks)
            marks.append(mark)
            return Elder(id: profile.profileID, name: "", relation: "长辈", mark: mark, owner: profile.owner, profileID: profile.profileID)
        }
        return (elders + extra).map { elder in
            let row = elder.profile.flatMap { stats[$0] }
            let days = Set((row?.recent ?? []).compactMap { $0.day(in: calendar) }.map(calendar.startOfDay))
            let state: State = elder.profile == nil ? .pending : row == nil ? .unavailable : days.isEmpty ? .waitingFirst : .active
            let message = elder.profile.flatMap { heard[$0] }.map(calendar.startOfDay)
            return ElderBoard(elder: elder, state: state, weeklyCount: row?.weeklyCount ?? 0, days: days,
                              heardThrough: [message, days.max()].compactMap { $0 }.max(), now: now, calendar: calendar)
        }
    }

    /// The elder's own week, for the consent preview. Their phone knows every day, so nothing is unknown.
    static func own(name: String, role: Person.Role, sessions: [WorkoutSession], now: Date = .now,
                    calendar: Calendar = TrainingLog.mondayCalendar) -> ElderBoard {
        let log = TrainingLog(sessions, calendar: calendar)
        return ElderBoard(elder: Elder(name: name, relation: "", mark: role == .father ? .square : .circle), state: .active,
                          weeklyCount: log.count(role, in: .weekOfYear, of: now), days: log.days[role] ?? [],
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
        case .pending: return "等TA点“同意”"
        case .unavailable: return "现在看不到记录"
        case .waitingFirst: return "已接上，等第一次练习"
        case .active: break
        }
        guard let last = days.max() else { return "" }
        if last == today { return "今天练过" }
        // Two quiet days after a known message: say what is missing instead of implying a skipped day.
        if let heardThrough, heardThrough > last, let silent = silentDays, silent >= 2 {
            return "\(name(of: heardThrough))以后还没收到消息"
        }
        return "\(name(of: last))练过"
    }

    var countText: String {
        switch state {
        case .active: weeklyCount == 0 ? "还没有" : "\(weeklyCount) 次"
        default: ""
        }
    }

    private func name(of date: Date) -> String {
        if calendar.isDate(date, equalTo: now, toGranularity: .weekOfYear) {
            return "周" + WeekStrip.names[(calendar.component(.weekday, from: date) + 5) % 7]
        }
        let parts = calendar.dateComponents([.month, .day], from: date)
        return "\(parts.month!) 月 \(parts.day!) 日"
    }

    /// First sentence of the overview: the answer, before any detail.
    static func headline(_ boards: [ElderBoard], failed: Bool) -> String {
        if failed { return "现在读不到消息，稍后再看" }
        let connected = boards.filter { $0.state == .active || $0.state == .waitingFirst }
        guard !connected.isEmpty else { return "先接上一位长辈的手机" }
        if let quiet = connected.first(where: { $0.state == .active && ($0.silentDays ?? 0) > 7 }) {
            return "\(quiet.elder.relation)那边 \(quiet.silentDays!) 天没有新消息"
        }
        let trained = connected.filter { $0.weeklyCount > 0 }
        if trained.isEmpty { return "这周还没有新的练习" }
        if connected.count == 1 { return "\(connected[0].elder.relation)这周练过了" }
        let numbers = ["两", "三", "四", "五", "六", "七", "八", "九", "十"]
        if trained.count == connected.count {
            let number = connected.count - 2 < numbers.count ? numbers[connected.count - 2] : " \(connected.count) "
            return "这周，\(number)位长辈都练过了"
        }
        if connected.count >= 4 { return "这周，\(connected.count) 位里有 \(trained.count) 位练过了" }
        return "这周，\(trained.map(\.elder.relation).joined(separator: "和"))练过了"
    }
}
