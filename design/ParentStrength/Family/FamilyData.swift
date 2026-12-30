import Foundation

struct SessionSummary: Codable, Equatable, Identifiable {
    enum Status: String, Codable { case completed, partial }
    let version: Int
    let id: UUID
    let profileID: UUID
    let date: String
    let status: Status
    let durationSeconds: Int

    // Reject mixed payloads too. Codable normally ignores unknown keys.
    static func decodeV2(_ data: Data) -> Self? {
        guard let fields = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              Set(fields.keys) == ["version", "id", "profileID", "date", "status", "durationSeconds"],
              let row = try? JSONDecoder().decode(Self.self, from: data), row.isValid else { return nil }
        return row
    }

    private static func day(in zone: TimeZone) -> Date.ISO8601FormatStyle {
        Date.ISO8601FormatStyle(timeZone: zone).year().month().day()
    }

    var isValid: Bool {
        let format = Self.day(in: .gmt)
        guard version == 2, durationSeconds > 0, let day = try? format.parse(date) else { return false }
        return format.format(day) == date
    }

    init?(_ session: WorkoutSession) {
        guard let profile = session.person?.profileID, let id = session.sessionID,
              let zone = session.startTimeZoneID.flatMap(TimeZone.init(identifier:)),
              let seconds = session.activeSeconds, seconds > 0,
              let end = session.endedAt, end >= session.startedAt,
              let reason = session.endReason, [.completed, .stopped, .discomfort].contains(reason)
        else { return nil }
        // The wire format has no pending status. Wait for the third answer.
        if let feedback = session.checkIn, feedback.completion == nil { return nil }
        version = 2
        self.id = id
        profileID = profile
        date = Self.day(in: zone).format(session.startedAt)
        durationSeconds = seconds
        let full = session.checkIn?.completion == .full && session.skippedExercises.isEmpty && !session.restedEarly
        status = reason == .completed && full ? .completed : .partial
    }

    func day(in calendar: Calendar) -> Date? {
        try? Self.day(in: calendar.timeZone).parse(date)
    }
}

struct FamilyProfile: Hashable {
    let owner: String
    let profileID: UUID
}

typealias FamilyCache = [FamilyProfile: [SessionSummary]]

struct ProfileStats {
    let weeklyCount: Int
    let streakWeeks: Int
    let recent: [SessionSummary]

    static func dashboard(_ cache: FamilyCache, now: Date, calendar: Calendar,
                          recentLimit: Int = 5) -> [FamilyProfile: ProfileStats] {
        cache.mapValues { rows in
            var seen = Set<UUID>()
            let history = rows.sorted {
                if $0.date == $1.date { return $0.id.uuidString < $1.id.uuidString }
                return $0.date > $1.date
            }.filter {
                guard $0.isValid, let day = $0.day(in: calendar), day <= now else { return false }
                return seen.insert($0.id).inserted
            }
            func week(_ date: Date) -> Date? {
                calendar.dateInterval(of: .weekOfYear, for: date)?.start
            }
            let days = Set(history.compactMap { $0.day(in: calendar) })
            let counts = Dictionary(grouping: days.compactMap(week), by: { $0 })
            var cursor = week(now)
            let count = cursor.flatMap { counts[$0]?.count } ?? 0
            var streak = 0
            if count == 0, let start = cursor {
                cursor = calendar.date(byAdding: .weekOfYear, value: -1, to: start)
            }
            while let start = cursor, counts[start] != nil {
                streak += 1
                cursor = calendar.date(byAdding: .weekOfYear, value: -1, to: start)
            }
            return ProfileStats(weeklyCount: count, streakWeeks: streak,
                                recent: Array(history.prefix(max(0, recentLimit))))
        }
    }
}

/// Membership is the live set of accepted private shares. Each participant
/// grants access independently, so accepting a share never publishes a row.
struct FamilyCircle {
    enum MemberRole: Equatable {
        case participant(UUID)
        case viewer
    }

    let localRole: MemberRole
    let feeds: FamilyCache

    init(local: Person?, accepted: FamilyCache) {
        localRole = local?.profileID.map(MemberRole.participant) ?? .viewer
        feeds = accepted.reduce(into: FamilyCache()) { result, entry in
            result[entry.key] = entry.value.filter { $0.profileID == entry.key.profileID && $0.isValid }
        }
    }

    func canPublish(_ session: WorkoutSession) -> Bool {
        guard case let .participant(id) = localRole else { return false }
        return session.person?.profileID == id && SessionSummary(session) != nil
    }
}
