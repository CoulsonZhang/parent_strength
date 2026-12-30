import Foundation
import SwiftData
import Combine

// A damaged optional key must not silently convert movement feedback to whole-session.
private struct FeedbackKey: CodingKey {
    let stringValue: String
    var intValue: Int? { nil }
    init(stringValue: String) { self.stringValue = stringValue }
    init?(intValue: Int) { return nil }
}

extension LocalFeedback.Entry {
    private enum Fields: String, CodingKey { case session, move, rating, date }
    init(from decoder: Decoder) throws {
        let fields = try decoder.container(keyedBy: FeedbackKey.self)
        guard fields.allKeys.allSatisfy({ Fields(stringValue: $0.stringValue) != nil }) else {
            throw DecodingError.dataCorrupted(.init(codingPath: decoder.codingPath, debugDescription: "Unknown feedback field"))
        }
        let box = try decoder.container(keyedBy: Fields.self)
        self.init(session: try box.decode(UUID.self, forKey: .session),
                  move: box.contains(.move) ? try box.decode(String.self, forKey: .move) : nil,
                  rating: try box.decode(LocalFeedback.Rating.self, forKey: .rating),
                  date: try box.decode(Date.self, forKey: .date))
    }
}

extension LocalFeedback {
    static let capacity = 500

    // set appends the incoming answer. Evict from earlier answers even if the clock moved back.
    func bounded(keepingLast: Bool = false) -> Self {
        guard entries.count > Self.capacity else { return self }
        let reserved = keepingLast ? 1 : 0
        let prior = entries.dropLast(reserved).sorted { $0.date < $1.date }
        return Self(entries: Array(prior.suffix(Self.capacity - reserved)) + entries.suffix(reserved))
    }

    // Keep F's JSON shape. Stable ties evict earlier insertions first.
    private enum Keys: CodingKey { case entries }
    func encode(to encoder: Encoder) throws {
        var box = encoder.container(keyedBy: Keys.self)
        try box.encode(bounded().entries, forKey: .entries)
    }

    // Duplicate scopes cannot be produced by set(). Fail closed on ambiguous history.
    init(from decoder: Decoder) throws {
        let fields = try decoder.container(keyedBy: FeedbackKey.self)
        guard fields.allKeys.map(\.stringValue) == ["entries"] else {
            throw DecodingError.dataCorrupted(.init(codingPath: decoder.codingPath, debugDescription: "Unexpected ledger fields"))
        }
        let box = try decoder.container(keyedBy: Keys.self)
        let rows = try box.decode([Entry].self, forKey: .entries)
        var seen = [UUID: Set<String?>]()
        for row in rows {
            guard seen[row.session, default: []].insert(row.move).inserted else {
                throw DecodingError.dataCorruptedError(forKey: .entries, in: box, debugDescription: "Duplicate scope")
            }
        }
        self.init(entries: rows)
    }
}

@MainActor
enum FeedbackLifecycle {
    // Only the real app store owns this directory. Never attach to demo stores.
    static func observe(_ container: ModelContainer, root: URL = .applicationSupportDirectory) -> AnyCancellable {
        NotificationCenter.default.publisher(for: ModelContext.didSave)
            .sink { note in
                guard let context = note.object as? ModelContext, context.container === container,
                      let deleted = note.userInfo?[ModelContext.NotificationKey.deletedIdentifiers.rawValue] as? [PersistentIdentifier],
                      !deleted.isEmpty else { return }
                Task { @MainActor in reconcile(container, root: root) }
            }
    }

    // Use committed data only. Retry failed file operations on next launch.
    static func reconcile(_ container: ModelContainer, root: URL = .applicationSupportDirectory) {
        let folder = root.appendingPathComponent("LocalFeedback", isDirectory: true)
        let fm = FileManager.default
        let context = ModelContext(container)
        guard let files = try? fm.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil),
              !files.isEmpty, let people = try? context.fetch(FetchDescriptor<Person>()) else { return }
        // A set-aside damaged file still belongs to a person, and goes when that person is deleted.
        for url in files {
            let parts = url.lastPathComponent.components(separatedBy: ".json" + FeedbackFile.damaged)
            guard parts.count == 2, let id = UUID(uuidString: parts[0]), UUID(uuidString: parts[1]) != nil,
                  !people.contains(where: { $0.profileID == id }) else { continue }
            try? fm.removeItem(at: url)
        }
        for url in files where url.pathExtension == "json" {
            guard let id = UUID(uuidString: url.deletingPathExtension().lastPathComponent),
                  url.lastPathComponent == id.uuidString + ".json" else { continue }
            let owners = people.filter { $0.profileID == id }
            do {
                if owners.isEmpty {
                    try fm.removeItem(at: url)
                    continue
                }
                let ledger = try FeedbackFile(profile: id, root: root).read()
                let live = Set(owners.flatMap { ($0.sessions ?? []).compactMap(\.sessionID) })
                let rows = ledger.entries.filter { live.contains($0.session) }
                guard rows.count != ledger.entries.count || rows.count > LocalFeedback.capacity else { continue }
                let data = try JSONEncoder().encode(LocalFeedback(entries: rows))
                try data.write(to: url, options: [.atomic, .completeFileProtection])
            } catch {
                // Keep unreadable bytes in place. The next answer sets them aside.
                continue
            }
        }
    }
}
