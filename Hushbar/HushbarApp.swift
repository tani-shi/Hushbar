import SwiftUI

@main
struct HushbarApp: App {
    @StateObject private var audioManager = AudioManager()
    @StateObject private var launchAtLoginManager = LaunchAtLoginManager()

    var body: some Scene {
        MenuBarExtra {
            Button(audioManager.isMuted ? "Unmute" : "Mute") {
                audioManager.toggleMute()
            }
            .keyboardShortcut("m")

            Toggle("Launch at Login", isOn: $launchAtLoginManager.isEnabled)

            Divider()

            Button("Quit") {
                NSApplication.shared.terminate(nil)
            }
            .keyboardShortcut("q")
        } label: {
            Image(systemName: audioManager.isMuted ? "speaker.slash.fill" : "speaker.wave.2.fill")
        }
    }
}
