import CloudKit
import Foundation

// A new invitation gets a fresh zone even if the same account rejoins.
struct Recipient: Codable, Equatable {
    let owner: String
    let viewer: String
    let grant: UUID
}

struct Publication: Codable, Equatable {
    let profileID: UUID
    let sessionID: UUID
    // A nil payload withdraws an earlier approval.
    let summary: SessionSummary?
    var recipient: Recipient? = nil // nil only for legacy deletions
}

extension Publication {
    // Old approvals lack measured duration. Convert them to deletions, retaining
    // the account and session binding and any already queued withdrawals.
    init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        profileID = try values.decode(UUID.self, forKey: .profileID)
        sessionID = try values.decode(UUID.self, forKey: .sessionID)
        recipient = try values.decodeIfPresent(Recipient.self, forKey: .recipient)
        let row = try? values.decode(SessionSummary.self, forKey: .summary)
        summary = recipient != nil && row?.isValid == true && row?.id == sessionID && row?.profileID == profileID ? row : nil
    }
}

@MainActor
protocol FamilyStore {
    func account() async throws -> String
    func write(_ publication: Publication) async throws
    func snapshot() async throws -> FamilyCache
}

@MainActor
final class Outbox {
    private struct Entry: Codable {
        let change: Publication
        let account: String
        let token: UUID
        var failures = 0
        var due = Date.distantPast
    }

    private let url: URL
    private var entries: [Entry]
    private var flushing = false
    var count: Int { entries.count }

    init(url: URL) throws {
        self.url = url
        entries = FileManager.default.fileExists(atPath: url.path)
            ? try JSONDecoder().decode([Entry].self, from: Data(contentsOf: url)) : []
        if !entries.isEmpty { try persist(entries) }
    }

    private func persist(_ next: [Entry]) throws {
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(),
                                                withIntermediateDirectories: true)
        try JSONEncoder().encode(next).write(to: url, options: [.atomic, .completeFileProtection])
        entries = next
    }

    func enqueue(_ change: Publication, account: String) throws {
        guard change.recipient?.owner == account || (change.recipient == nil && change.summary == nil)
        else { throw FamilyError.invalidShare }
        var next = entries.filter {
            $0.account != account || $0.change.recipient != change.recipient || $0.change.profileID != change.profileID ||
            $0.change.sessionID != change.sessionID
        }
        next.append(Entry(change: change, account: account, token: UUID()))
        try persist(next)
    }

    func cancel(_ recipient: Recipient) throws {
        try persist(entries.filter { $0.change.recipient != recipient })
    }

    func flush(to store: FamilyStore, account: String, now: Date = .now) async throws {
        guard !flushing else { return }
        flushing = true
        defer { flushing = false }
        var writeError: Error?
        let ready = entries.filter { $0.account == account && $0.due <= now }
        for item in ready {
            guard !Task.isCancelled, try await store.account() == account else { return }
            guard entries.contains(where: { $0.token == item.token }) else { continue }
            do {
                try await store.write(item.change)
            } catch {
                guard let index = entries.firstIndex(where: { $0.token == item.token }) else { continue }
                writeError = error
                var next = entries
                next[index].failures += 1
                let delay = min(3600, 5 * pow(2.0, Double(min(item.failures, 10))))
                let hint = (error as? CKError)?.retryAfterSeconds ?? 0
                next[index].due = max(Date(), now).addingTimeInterval(max(delay, hint))
                try persist(next)
                continue
            }
            // A newer approval may have arrived during the network call.
            try persist(entries.filter { $0.token != item.token })
        }
        if let writeError { throw writeError }
    }
}
