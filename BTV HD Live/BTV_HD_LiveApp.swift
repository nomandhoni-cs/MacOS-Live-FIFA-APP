import SwiftUI

@main
struct BTV_HD_LiveApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
                .preferredColorScheme(.dark)
                .background(Color.black)
        }
        .windowStyle(HiddenTitleBarWindowStyle())
        .windowToolbarStyle(.unifiedCompact)
    }
}
