import SwiftUI

@main
struct HushbarApp: App {
    @StateObject private var audioManager = AudioManager()
    @StateObject private var launchAtLoginManager = LaunchAtLoginManager()
    @Environment(\.openWindow) private var openWindow
    private let hotKeyManager: HotKeyManager

    init() {
        let manager = AudioManager()
        let hotKey = HotKeyManager { [weak manager] in
            manager?.toggleMute()
        }
        // Restore persisted shortcut
        if UserDefaults.standard.bool(forKey: "shortcutSet") {
            let keyCode = UInt32(UserDefaults.standard.integer(forKey: "shortcutKeyCode"))
            let modifiers = UInt32(UserDefaults.standard.integer(forKey: "shortcutModifiers"))
            hotKey.register(keyCode: keyCode, modifiers: modifiers)
        }
        _audioManager = StateObject(wrappedValue: manager)
        hotKeyManager = hotKey
    }

    var body: some Scene {
        MenuBarExtra {
            Button(audioManager.isMuted ? "Unmute" : "Mute") {
                audioManager.toggleMute()
            }

            Toggle("Launch at Login", isOn: $launchAtLoginManager.isEnabled)

            Divider()

            Button("Settings...") {
                openWindow(id: "settings")
                NSApp.activate()
            }
            .keyboardShortcut(",")

            Button("Quit") {
                NSApplication.shared.terminate(nil)
            }
            .keyboardShortcut("q")
        } label: {
            Image(systemName: audioManager.isMuted ? "mic.slash.fill" : "mic.fill")
                .symbolRenderingMode(audioManager.isMuted ? .multicolor : .monochrome)
        }

        Window("Settings", id: "settings") {
            ShortcutSettingsView { shortcut in
                if let (keyCode, modifiers) = shortcut {
                    hotKeyManager.register(keyCode: keyCode, modifiers: modifiers)
                } else {
                    hotKeyManager.unregister()
                }
            }
        }
        .windowResizability(.contentSize)
    }
}
