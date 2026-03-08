import Carbon

final class HotKeyManager {
    private var hotKeyRef: EventHotKeyRef?
    private static var handler: (() -> Void)?
    private var eventHandlerInstalled = false

    init(handler: @escaping () -> Void) {
        Self.handler = handler
    }

    deinit {
        unregister()
    }

    func register(keyCode: UInt32, modifiers: UInt32) {
        unregister()
        installEventHandlerIfNeeded()

        let hotKeyID = EventHotKeyID(signature: 0x48555348, id: 1)
        RegisterEventHotKey(
            keyCode,
            modifiers,
            hotKeyID,
            GetApplicationEventTarget(),
            0,
            &hotKeyRef
        )
    }

    func unregister() {
        if let ref = hotKeyRef {
            UnregisterEventHotKey(ref)
            hotKeyRef = nil
        }
    }

    private func installEventHandlerIfNeeded() {
        guard !eventHandlerInstalled else { return }
        eventHandlerInstalled = true

        var eventType = EventTypeSpec(
            eventClass: OSType(kEventClassKeyboard),
            eventKind: UInt32(kEventHotKeyPressed)
        )

        InstallEventHandler(
            GetApplicationEventTarget(),
            { _, event, _ -> OSStatus in
                guard let event else { return OSStatus(eventNotHandledErr) }
                var hotKeyID = EventHotKeyID()
                let status = GetEventParameter(
                    event,
                    EventParamName(kEventParamDirectObject),
                    EventParamType(typeEventHotKeyID),
                    nil,
                    MemoryLayout<EventHotKeyID>.size,
                    nil,
                    &hotKeyID
                )
                guard status == noErr, hotKeyID.signature == 0x48555348 else {
                    return OSStatus(eventNotHandledErr)
                }
                HotKeyManager.handler?()
                return noErr
            },
            1,
            &eventType,
            nil,
            nil
        )
    }
}
