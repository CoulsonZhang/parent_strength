import SwiftData
import SwiftUI

@main
struct ParentStrengthApp: App {
    private let container: ModelContainer? = {
        #if targetEnvironment(simulator)
        let database = ModelConfiguration.CloudKitDatabase.none
        #else
        let database = ModelConfiguration.CloudKitDatabase.private("iCloud.com.coulsonz.ParentStrength")
        #endif
        #if DEBUG
        if Demo.isActive { return Demo.container() }
        #endif
        do {
            return try ModelContainer(for: Person.self, WorkoutSession.self, CheckIn.self,
                                      configurations: ModelConfiguration(cloudKitDatabase: database))
        } catch {
            print("Store initialization failed: \(error)")
            return nil
        }
    }()

    var body: some Scene {
        WindowGroup {
            if let container {
                RootView().modelContainer(container)
            } else {
                Text("无法打开训练记录，请稍后重新打开应用。")
            }
        }
    }
}
