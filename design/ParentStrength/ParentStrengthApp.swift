import Combine
import CloudKit
import SwiftData
import SwiftUI

@main
struct ParentStrengthApp: App {
    @UIApplicationDelegateAdaptor(SharingAppDelegate.self) private var delegate
    @Environment(\.scenePhase) private var phase
    @State private var feedbackObserver: AnyCancellable?
    @State private var container = Self.openStore()
    private static func openStore() -> ModelContainer? {
        #if DEBUG
        if Demo.isActive { return Demo.container() }
        #endif
        do {
            var directory = URL.applicationSupportDirectory
            try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
            var values = URLResourceValues()
            values.isExcludedFromBackup = true
            try directory.setResourceValues(values)
            return try ModelContainer(for: DeviceIdentity.self, Person.self, WorkoutSession.self, CheckIn.self,
                                      configurations: ModelConfiguration(cloudKitDatabase: .none))
        } catch {
            print("Store initialization failed: \(error)")
            return nil
        }
    }

    @ViewBuilder private var root: some View {
        #if DEBUG
        if Demo.name == "tour" || Demo.touring { DesignTour() } else { PhoneView() }
        #else
        PhoneView()
        #endif
    }

    var body: some Scene {
        WindowGroup {
            if let container {
                root.modelContainer(container)
                    .environmentObject(FamilySharing.shared)
                    .onAppear {
                        #if DEBUG
                        if Demo.isActive { return }
                        #endif
                        guard feedbackObserver == nil else { return }
                        feedbackObserver = FeedbackLifecycle.observe(container)
                        FeedbackLifecycle.reconcile(container)
                    }
                    .onReceive(NotificationCenter.default.publisher(for: .CKAccountChanged)) { _ in
                        FamilySharing.shared.reset()
                        #if !targetEnvironment(simulator)
                        Task { await FamilySharing.shared.refresh() }
                        #endif
                    }
                    .task(id: phase) {
                        #if !targetEnvironment(simulator)
                        while phase == .active && !Task.isCancelled {
                            await FamilySharing.shared.refresh()
                            do { try await Task.sleep(for: .seconds(60)) } catch { return }
                        }
                        #endif
                    }
            } else {
                WindowPage(id:90) { _ in container = Self.openStore() }
            }
        }
    }
}
