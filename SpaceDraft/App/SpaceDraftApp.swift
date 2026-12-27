import SwiftUI

@main
struct SpaceDraftApp: App {
    @StateObject private var projectStore = ProjectStore()

    var body: some Scene {
        WindowGroup {
            ProjectListView()
                .environmentObject(projectStore)
                .tint(AppTheme.accent)
        }
    }
}
