import SwiftUI
import SwiftData

@main
struct RecordCollectorApp: App {
    init() {
        // Uncomment once, run, read the console, then comment out again:
        // AppFont.printInstalled()
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
        }
        .modelContainer(for: [Album.self, Track.self])
    }
}
