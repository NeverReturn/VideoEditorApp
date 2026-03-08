import SwiftUI

@main
struct VideoEditorApp: App {
    @StateObject private var container = DIContainer()

    var body: some Scene {
        WindowGroup {
            MainTabView()
                .environmentObject(container)
                .preferredColorScheme(.dark)
        }
    }
}