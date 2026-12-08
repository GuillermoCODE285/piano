import SwiftUI

@main
struct PianoApp: App {
    @StateObject private var midi = MIDIManager()
    @StateObject private var progreso = Progreso()

    var body: some Scene {
        WindowGroup {
            InicioView()
                .environmentObject(midi)
                .environmentObject(progreso)
                .preferredColorScheme(.dark)
        }
    }
}
