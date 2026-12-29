import CloudKit
import SwiftData
import UIKit

@MainActor
final class FamilySharing: ObservableObject {
    static let shared = FamilySharing(store: CloudFamilyStore())
    @Published private(set) var cache = FamilyCache()
    @Published private(set) var lastError: Error?
    private let store: FamilyStore
    private var account: String?
    private var generation = 0
    private var queue: Outbox?

    init(store: FamilyStore, queue: Outbox? = nil) {
        self.store = store
        self.queue = queue
    }

    private func outbox() throws -> Outbox {
        if let queue { return queue }
        let url = URL.applicationSupportDirectory.appending(path: "Family/outbox.json")
        let box = try Outbox(url: url)
        queue = box
        return box
    }

    func reset() {
        generation += 1
        cache = [:]
        account = nil
        lastError = nil
    }

    func refresh() async {
        generation += 1
        let current = generation
        do {
            let owner = try await store.account()
            guard current == generation else { return }
            if account != owner { cache = [:] }
            account = owner
            lastError = nil
            do {
                let rows = try await store.snapshot()
                guard current == generation else { return }
                cache = rows
            } catch {
                guard current == generation else { return }
                cache = [:]
                lastError = error
            }
            do { try await outbox().flush(to: store, account: owner) }
            catch { if current == generation { lastError = error } }
        } catch {
            guard current == generation else { return }
            cache = [:]
            lastError = error
        }
    }

    private func identity() async throws -> String {
        if let account { return account }
        let current = generation
        let owner = try await store.account()
        guard current == generation else { throw FamilyError.unavailable }
        account = owner
        return owner
    }

    private func submit(_ change: Publication) async throws {
        let owner = try await identity()
        let box = try outbox()
        try box.enqueue(change, account: owner)
        // Once persisted, connectivity failures leave the operation queued.
        do { try await box.flush(to: store, account: owner) }
        catch { lastError = error }
    }

    func approve(_ session: WorkoutSession, for recipient: Recipient) async throws {
        guard let context = session.modelContext, let person = session.person else {
            throw FamilyError.invalidSession
        }
        if person.profileID == nil { person.profileID = UUID() }
        if session.sessionID == nil { session.sessionID = UUID() }
        guard let row = SessionSummary(session) else {
            throw FamilyError.invalidSession
        }
        try context.save()
        try await submit(Publication(profileID: row.profileID, sessionID: row.id, summary: row, recipient: recipient))
    }

    func withdraw(profileID: UUID, sessionID: UUID, for recipient: Recipient) async throws {
        try await submit(Publication(profileID: profileID, sessionID: sessionID, summary: nil, recipient: recipient))
    }

    func invitation(profile: UUID, email: String) async throws -> (Recipient, CKShare) {
        guard let cloud = store as? CloudFamilyStore else { throw FamilyError.unavailable }
        return try await cloud.invitation(profile: profile, email: email)
    }

    func revoke(profile: UUID, recipient: Recipient) async throws {
        guard let cloud = store as? CloudFamilyStore else { throw FamilyError.unavailable }
        // Never recreate a missing zone on retry. A new invitation gets a new grant.
        try outbox().cancel(recipient)
        try await cloud.revoke(profile: profile, recipient: recipient)
    }

    func accept(_ metadata: CKShare.Metadata) async {
        guard let cloud = store as? CloudFamilyStore else { return }
        do {
            try await cloud.accept(metadata)
            await refresh()
        } catch { lastError = error }
    }
}

final class SharingAppDelegate: NSObject, UIApplicationDelegate {
    func application(_ application: UIApplication, configurationForConnecting session: UISceneSession,
                     options: UIScene.ConnectionOptions) -> UISceneConfiguration {
        let config = UISceneConfiguration(name: nil, sessionRole: session.role)
        config.delegateClass = SharingSceneDelegate.self
        return config
    }
}

final class SharingSceneDelegate: NSObject, UIWindowSceneDelegate {
    func scene(_ scene: UIScene, willConnectTo session: UISceneSession,
               options connectionOptions: UIScene.ConnectionOptions) {
        if let metadata = connectionOptions.cloudKitShareMetadata {
            Task { await FamilySharing.shared.accept(metadata) }
        }
    }

    func windowScene(_ windowScene: UIWindowScene, userDidAcceptCloudKitShareWith metadata: CKShare.Metadata) {
        Task { await FamilySharing.shared.accept(metadata) }
    }
}
