import Foundation

struct LocalFeedback: Codable, Equatable {
    enum Rating: String, Codable, CaseIterable {
        case hard = "太难了", easy = "太轻松", pain = "疼了", like = "喜欢"
    }
    struct Entry: Codable, Equatable {
        let session: UUID
        let move: String? // nil means the whole session
        let rating: Rating
        let date: Date
    }
    private(set) var entries: [Entry] = []

    // One answer per session and scope. A correction replaces only that answer.
    mutating func set(_ rating: Rating?, session: UUID, move: String?, now: Date = .now) {
        entries.removeAll { $0.session == session && $0.move == move }
        if let rating { entries.append(Entry(session: session, move: move, rating: rating, date: now)) }
    }

    func history(for sessions: Set<UUID>) -> [Entry] {
        entries.filter { sessions.contains($0.session) }.sorted { $0.date > $1.date }
    }

    static func counts(_ rows: [Entry]) -> [Rating: Int] {
        Dictionary(grouping: rows, by: \.rating).mapValues(\.count)
    }
}

// Main-thread UI only. Keep writes independent of the workout store and family payloads.
struct FeedbackFile {
    let profile: UUID
    var root = URL.applicationSupportDirectory
    /// Set-aside files are named <profile>.json.damaged-<UUID>.
    static let damaged = ".damaged-"
    private var folder: URL { root.appendingPathComponent("LocalFeedback", isDirectory: true) }
    private var url: URL { folder.appendingPathComponent(profile.uuidString + ".json") }

    func read() throws -> LocalFeedback {
        do { return try JSONDecoder().decode(LocalFeedback.self, from: Data(contentsOf: url)) }
        catch CocoaError.fileReadNoSuchFile { return LocalFeedback() }
    }

    func update(_ rating: LocalFeedback.Rating?, session: UUID, move: String?) throws -> LocalFeedback {
        var ledger: LocalFeedback
        do { ledger = try read() }
        catch is DecodingError {
            // The bytes were read but are not a ledger. Set them aside unchanged and start again.
            // Any other error, such as a locked phone, may hide a healthy file: leave it and fail.
            try FileManager.default.moveItem(at: url, to: folder.appendingPathComponent(url.lastPathComponent + Self.damaged + UUID().uuidString))
            ledger = LocalFeedback()
        }
        ledger.set(rating, session: session, move: move)
        ledger = ledger.bounded(keepingLast: rating != nil)
        var dir = folder
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        var flags = URLResourceValues()
        flags.isExcludedFromBackup = true
        try dir.setResourceValues(flags)
        try JSONEncoder().encode(ledger).write(to: url, options: [.atomic, .completeFileProtection])
        return ledger
    }
}
