import SwiftUI

@main
struct stickyApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate

    var body: some Scene {
        // By creating an empty Settings scene, we ensure the app lifecycle is properly managed
        // for a background utility, without showing a main window.
        Settings {
            EmptyView()
        }
    }
}
