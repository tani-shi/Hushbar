import Carbon
import SwiftUI

struct ShortcutSettingsView: View {
    @State private var isRecording = false
    @State private var keyCode: Int = UserDefaults.standard.integer(forKey: "shortcutKeyCode")
    @State private var modifiers: Int = UserDefaults.standard.integer(forKey: "shortcutModifiers")
    @State private var hasShortcut: Bool = UserDefaults.standard.bool(forKey: "shortcutSet")
    @State private var eventMonitor: Any?

    var onShortcutChanged: ((UInt32, UInt32)?) -> Void = { _ in }

    var body: some View {
        VStack(spacing: 16) {
            Text("Global Shortcut")
                .font(.headline)

            HStack {
                Text("Toggle Mute:")
                Spacer()

                Button(action: {
                    if isRecording {
                        stopRecording()
                    } else {
                        startRecording()
                    }
                }) {
                    Text(isRecording
                         ? "Press a key combination..."
                         : (hasShortcut ? shortcutDisplayString : "Not Set"))
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                }

                if hasShortcut {
                    Button("Clear") {
                        stopRecording()
                        hasShortcut = false
                        keyCode = 0
                        modifiers = 0
                        save()
                        onShortcutChanged(nil)
                    }
                }
            }
        }
        .padding(20)
        .frame(width: 350)
        .onDisappear {
            stopRecording()
        }
    }

    private var shortcutDisplayString: String {
        var parts: [String] = []
        let mods = modifiers
        if mods & controlKey != 0 { parts.append("\u{2303}") }
        if mods & optionKey != 0 { parts.append("\u{2325}") }
        if mods & shiftKey != 0 { parts.append("\u{21E7}") }
        if mods & cmdKey != 0 { parts.append("\u{2318}") }
        parts.append(keyCodeToString(UInt32(keyCode)))
        return parts.joined()
    }

    private func startRecording() {
        isRecording = true
        eventMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { event in
            let flags = event.modifierFlags.intersection(.deviceIndependentFlagsMask)
            var carbonMods: Int = 0
            if flags.contains(.command) { carbonMods |= cmdKey }
            if flags.contains(.shift) { carbonMods |= shiftKey }
            if flags.contains(.option) { carbonMods |= optionKey }
            if flags.contains(.control) { carbonMods |= controlKey }

            guard carbonMods != 0 else { return event }

            keyCode = Int(event.keyCode)
            modifiers = carbonMods
            hasShortcut = true
            stopRecording()
            save()
            onShortcutChanged((UInt32(event.keyCode), UInt32(carbonMods)))
            return nil // consume the event
        }
    }

    private func stopRecording() {
        isRecording = false
        if let monitor = eventMonitor {
            NSEvent.removeMonitor(monitor)
            eventMonitor = nil
        }
    }

    private func save() {
        UserDefaults.standard.set(hasShortcut, forKey: "shortcutSet")
        UserDefaults.standard.set(keyCode, forKey: "shortcutKeyCode")
        UserDefaults.standard.set(modifiers, forKey: "shortcutModifiers")
    }
}

private func keyCodeToString(_ keyCode: UInt32) -> String {
    let mapping: [UInt32: String] = [
        UInt32(kVK_ANSI_A): "A", UInt32(kVK_ANSI_B): "B", UInt32(kVK_ANSI_C): "C",
        UInt32(kVK_ANSI_D): "D", UInt32(kVK_ANSI_E): "E", UInt32(kVK_ANSI_F): "F",
        UInt32(kVK_ANSI_G): "G", UInt32(kVK_ANSI_H): "H", UInt32(kVK_ANSI_I): "I",
        UInt32(kVK_ANSI_J): "J", UInt32(kVK_ANSI_K): "K", UInt32(kVK_ANSI_L): "L",
        UInt32(kVK_ANSI_M): "M", UInt32(kVK_ANSI_N): "N", UInt32(kVK_ANSI_O): "O",
        UInt32(kVK_ANSI_P): "P", UInt32(kVK_ANSI_Q): "Q", UInt32(kVK_ANSI_R): "R",
        UInt32(kVK_ANSI_S): "S", UInt32(kVK_ANSI_T): "T", UInt32(kVK_ANSI_U): "U",
        UInt32(kVK_ANSI_V): "V", UInt32(kVK_ANSI_W): "W", UInt32(kVK_ANSI_X): "X",
        UInt32(kVK_ANSI_Y): "Y", UInt32(kVK_ANSI_Z): "Z",
        UInt32(kVK_ANSI_0): "0", UInt32(kVK_ANSI_1): "1", UInt32(kVK_ANSI_2): "2",
        UInt32(kVK_ANSI_3): "3", UInt32(kVK_ANSI_4): "4", UInt32(kVK_ANSI_5): "5",
        UInt32(kVK_ANSI_6): "6", UInt32(kVK_ANSI_7): "7", UInt32(kVK_ANSI_8): "8",
        UInt32(kVK_ANSI_9): "9",
        UInt32(kVK_F1): "F1", UInt32(kVK_F2): "F2", UInt32(kVK_F3): "F3",
        UInt32(kVK_F4): "F4", UInt32(kVK_F5): "F5", UInt32(kVK_F6): "F6",
        UInt32(kVK_F7): "F7", UInt32(kVK_F8): "F8", UInt32(kVK_F9): "F9",
        UInt32(kVK_F10): "F10", UInt32(kVK_F11): "F11", UInt32(kVK_F12): "F12",
        UInt32(kVK_Space): "Space", UInt32(kVK_Return): "Return",
        UInt32(kVK_Tab): "Tab", UInt32(kVK_Escape): "Esc",
        UInt32(kVK_Delete): "Delete", UInt32(kVK_ForwardDelete): "Fwd Del",
        UInt32(kVK_LeftArrow): "\u{2190}", UInt32(kVK_RightArrow): "\u{2192}",
        UInt32(kVK_UpArrow): "\u{2191}", UInt32(kVK_DownArrow): "\u{2193}",
        UInt32(kVK_ANSI_Minus): "-", UInt32(kVK_ANSI_Equal): "=",
        UInt32(kVK_ANSI_LeftBracket): "[", UInt32(kVK_ANSI_RightBracket): "]",
        UInt32(kVK_ANSI_Semicolon): ";", UInt32(kVK_ANSI_Quote): "'",
        UInt32(kVK_ANSI_Comma): ",", UInt32(kVK_ANSI_Period): ".",
        UInt32(kVK_ANSI_Slash): "/", UInt32(kVK_ANSI_Backslash): "\\",
        UInt32(kVK_ANSI_Grave): "`",
    ]
    return mapping[keyCode] ?? "Key(\(keyCode))"
}
