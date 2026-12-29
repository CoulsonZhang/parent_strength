#if DEBUG && !targetEnvironment(simulator)
import CloudKit
import SwiftData
import SwiftUI

// Dedicated development accounts only. Reuse synthetic IDs across relaunches.
@MainActor
struct FamilyLab: View {
    let back: () -> Void
    @EnvironmentObject private var service: FamilySharing
    @StateObject private var delegate = ShareDelegate()
    @State private var message = ""
    @State private var busy = false
    @State private var sheet = false
    private let profile = UUID(uuidString: "AAAA0001-0000-4000-8000-000000000001")!
    private let session = UUID(uuidString: "BBBB0001-0000-4000-8000-000000000001")!

    var body: some View {
        Form {
            Button("Back", action: back)
            Section("Development only - synthetic data for test accounts") {
                Button("Publish") { run { try await publish(false) } }
                Button("Replace with partial") { run { try await publish(true) } }
                Button("Withdraw") { run { try await service.withdraw(profileID: profile, sessionID: session) } }
                Button("Manage invite") {
                    run {
                        let db = try fixture()
                        defer { withExtendedLifetime(db.container) {} }
                        delegate.controller = try await service.invitation(for: db.person, delegate: delegate)
                        sheet = true
                    }
                }
                Button("Check permission") {
                    run {
                        delegate.error = ""
                        let db = CKContainer(identifier: CloudFamilyStore.identifier).sharedCloudDatabase
                        let zones = try await db.allRecordZones().filter { CloudFamilyStore.profile(in: $0.zoneID) == profile }
                        guard zones.count == 1, let zone = zones.first else { throw FamilyError.invalidShare }
                        let id = CKRecord.ID(recordName: CKRecordNameZoneWideShare, zoneID: zone.zoneID)
                        guard let share = try await db.record(for: id) as? CKShare,
                              share.currentUserParticipant?.permission == .readOnly,
                              share.publicPermission == .none else { throw FamilyError.invalidShare }
                        delegate.error = "Verified private and read-only at last check"
                    }
                }
                Button("Refresh") { run { await service.refresh() } }
            }.disabled(busy)
            Text(message)
            Text(delegate.error)
            Text(service.lastError?.localizedDescription ?? "No service error")
            Text("Shared zones: \(service.cache.count)")
            ForEach(Array(service.cache.keys), id: \.self) { key in
                let rows = service.cache[key] ?? []
                Text("\(key.profileID.uuidString.prefix(8)): \(rows.count) rows")
                ForEach(rows) { row in
                    Text("\(row.date) \(row.status.rawValue) \(row.durationSeconds)s")
                }
            }
        }.sheet(isPresented: $sheet, onDismiss: { delegate.controller = nil }) {
            if let controller = delegate.controller { ShareSheet(controller: controller) }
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

    private func publish(_ partial: Bool) async throws {
        let db = try fixture()
        defer { withExtendedLifetime(db.container) {} }
        let row = WorkoutSession(person: db.person)
        db.container.mainContext.insert(row)
        row.sessionID = session
        row.endedAt = .now
        row.endReason = partial ? .stopped : .completed
        row.activeSeconds = partial ? 360 : 1080
        try await service.approve(row)
    }
}

private final class ShareDelegate: NSObject, ObservableObject, UICloudSharingControllerDelegate {
    @Published var error = ""
    var controller: UICloudSharingController?
    func itemTitle(for csc: UICloudSharingController) -> String? { "Synthetic exercise" }
    func cloudSharingController(_ csc: UICloudSharingController, failedToSaveShareWithError error: Error) {
        self.error = error.localizedDescription
    }
}

private struct ShareSheet: UIViewControllerRepresentable {
    let controller: UICloudSharingController
    func makeUIViewController(context: Context) -> UICloudSharingController { controller }
    func updateUIViewController(_ controller: UICloudSharingController, context: Context) {}
}
#endif
