import SwiftUI

@main
struct PianoApp: App {
    @StateObject private var midi = MIDIManager()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(midi)
                .preferredColorScheme(.dark)
        }
    }
}
