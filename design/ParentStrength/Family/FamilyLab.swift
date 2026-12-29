#if DEBUG && !targetEnvironment(simulator)
import CloudKit
import SwiftData
import SwiftUI

// Dedicated development accounts only. Reuse synthetic IDs across relaunches.
@MainActor
struct FamilyLab: View {
    let back: () -> Void
    @EnvironmentObject private var service: FamilySharing
    @State private var email = ""
    @State private var target: Recipient?
    @State private var link: URL?
    @State private var message = ""
    @State private var busy = false
    private let profile = UUID(uuidString: "AAAA0001-0000-4000-8000-000000000001")!
    private let session = UUID(uuidString: "BBBB0001-0000-4000-8000-000000000001")!

    var body: some View {
        Form {
            Button("Back", action: back)
            Section("Development only - synthetic data for test accounts") {
                TextField("Viewer iCloud email", text: $email)
                    .textInputAutocapitalization(.never)
                    .onChange(of: email) { _, _ in target = nil; link = nil }
                Button("Invite or select viewer") {
                    run {
                        let (recipient, share) = try await service.invitation(profile: profile, email: email)
                        target = recipient
                        link = share.url
                    }
                }.disabled(email.isEmpty)
                if let link { ShareLink(item: link) }
                if let target {
                    Text("Only for \(email)")
                    Button("Revoke viewer", role: .destructive) {
                        run {
                            try await service.revoke(profile: profile, recipient: target)
                            self.target = nil
                            link = nil
                        }
                    }
                    Button("Publish") { run { try await publish(false, target) } }
                    Button("Replace with partial") { run { try await publish(true, target) } }
                    Button("Withdraw") { run { try await service.withdraw(profileID: profile, sessionID: session, for: target) } }
                }
                Button("Refresh") { run { await service.refresh() } }
            }.disabled(busy)
            Text(message)
            Text(service.lastError?.localizedDescription ?? "No service error")
            Text("Shared zones: \(service.cache.count)")
            ForEach(Array(service.cache.keys), id: \.self) { key in
                let rows = service.cache[key] ?? []
                Text("\(key.profileID.uuidString.prefix(8)): \(rows.count) rows")
                ForEach(rows) { row in
                    Text("\(row.date) \(row.status.rawValue) \(row.durationSeconds)s")
                }
            }
        }
    }

    private func run(_ action: @escaping @MainActor () async throws -> Void) {
        busy = true
        message = "Working"
        Task {
            defer { busy = false }
            do { try await action(); message = "Returned - verify on other phone" }
            catch { message = error.localizedDescription }
        }
    }

    private func fixture() throws -> (container: ModelContainer, person: Person) {
        let db = try ModelContainer(for: Person.self, WorkoutSession.self, CheckIn.self,
                                    configurations: ModelConfiguration(isStoredInMemoryOnly: true, cloudKitDatabase: .none))
        let person = Person()
        person.profileID = profile
        db.mainContext.insert(person)
        return (db, person)
    }

    private func publish(_ partial: Bool, _ target: Recipient) async throws {
        let db = try fixture()
        defer { withExtendedLifetime(db.container) {} }
        let row = WorkoutSession(person: db.person)
        db.container.mainContext.insert(row)
        row.sessionID = session
        row.endedAt = .now
        row.endReason = partial ? .stopped : .completed
        row.activeSeconds = partial ? 360 : 1080
        try await service.approve(row, for: target)
    }
}

#endif
