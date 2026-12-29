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
        version = 2
        self.id = id
        profileID = profile
        date = Self.day(in: zone).format(session.startedAt)
        durationSeconds = seconds
        let full = session.checkIn?.completion.map { $0 == .full } ?? session.skippedExercises.isEmpty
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
