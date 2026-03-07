import CoreAudio
import Foundation

final class AudioManager: ObservableObject {
    @Published private(set) var isMuted: Bool = false

    private var defaultOutputDeviceID: AudioDeviceID = kAudioObjectUnknown
    private var muteListenerBlock: AudioObjectPropertyListenerBlock?
    private var deviceListenerBlock: AudioObjectPropertyListenerBlock?
    private var hotKeyManager: HotKeyManager?

    init() {
        defaultOutputDeviceID = Self.getDefaultOutputDeviceID()
        isMuted = Self.getMuteState(for: defaultOutputDeviceID)
        addMuteListener()
        addDefaultDeviceChangeListener()
        hotKeyManager = HotKeyManager { [weak self] in
            self?.toggleMute()
        }
    }

    deinit {
        removeMuteListener()
        removeDefaultDeviceChangeListener()
    }

    func toggleMute() {
        setMute(!isMuted)
    }

    // MARK: - CoreAudio helpers

    private static func getDefaultOutputDeviceID() -> AudioDeviceID {
        var deviceID = kAudioObjectUnknown
        var size = UInt32(MemoryLayout<AudioDeviceID>.size)
        var address = AudioObjectPropertyAddress(
            mSelector: kAudioHardwarePropertyDefaultOutputDevice,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain
        )
        AudioObjectGetPropertyData(
            AudioObjectID(kAudioObjectSystemObject), &address, 0, nil, &size, &deviceID
        )
        return deviceID
    }

    private static func getMuteState(for deviceID: AudioDeviceID) -> Bool {
        guard deviceID != kAudioObjectUnknown else { return false }
        var muted: UInt32 = 0
        var size = UInt32(MemoryLayout<UInt32>.size)
        var address = AudioObjectPropertyAddress(
            mSelector: kAudioDevicePropertyMute,
            mScope: kAudioDevicePropertyScopeOutput,
            mElement: kAudioObjectPropertyElementMain
        )
        let status = AudioObjectGetPropertyData(deviceID, &address, 0, nil, &size, &muted)
        guard status == noErr else { return false }
        return muted != 0
    }

    private func setMute(_ mute: Bool) {
        guard defaultOutputDeviceID != kAudioObjectUnknown else { return }
        var muted: UInt32 = mute ? 1 : 0
        var size = UInt32(MemoryLayout<UInt32>.size)
        var address = AudioObjectPropertyAddress(
            mSelector: kAudioDevicePropertyMute,
            mScope: kAudioDevicePropertyScopeOutput,
            mElement: kAudioObjectPropertyElementMain
        )
        AudioObjectSetPropertyData(defaultOutputDeviceID, &address, 0, nil, size, &muted)
    }

    // MARK: - Listeners

    private func addMuteListener() {
        guard defaultOutputDeviceID != kAudioObjectUnknown else { return }
        var address = AudioObjectPropertyAddress(
            mSelector: kAudioDevicePropertyMute,
            mScope: kAudioDevicePropertyScopeOutput,
            mElement: kAudioObjectPropertyElementMain
        )
        let block: AudioObjectPropertyListenerBlock = { [weak self] _, _ in
            guard let self else { return }
            let muted = Self.getMuteState(for: self.defaultOutputDeviceID)
            DispatchQueue.main.async {
                self.isMuted = muted
            }
        }
        muteListenerBlock = block
        AudioObjectAddPropertyListenerBlock(defaultOutputDeviceID, &address, .main, block)
    }

    private func removeMuteListener() {
        guard defaultOutputDeviceID != kAudioObjectUnknown, let block = muteListenerBlock else {
            return
        }
        var address = AudioObjectPropertyAddress(
            mSelector: kAudioDevicePropertyMute,
            mScope: kAudioDevicePropertyScopeOutput,
            mElement: kAudioObjectPropertyElementMain
        )
        AudioObjectRemovePropertyListenerBlock(defaultOutputDeviceID, &address, .main, block)
        muteListenerBlock = nil
    }

    private func addDefaultDeviceChangeListener() {
        var address = AudioObjectPropertyAddress(
            mSelector: kAudioHardwarePropertyDefaultOutputDevice,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain
        )
        let block: AudioObjectPropertyListenerBlock = { [weak self] _, _ in
            guard let self else { return }
            self.removeMuteListener()
            self.defaultOutputDeviceID = Self.getDefaultOutputDeviceID()
            let muted = Self.getMuteState(for: self.defaultOutputDeviceID)
            DispatchQueue.main.async {
                self.isMuted = muted
            }
            self.addMuteListener()
        }
        deviceListenerBlock = block
        AudioObjectAddPropertyListenerBlock(
            AudioObjectID(kAudioObjectSystemObject), &address, .main, block
        )
    }

    private func removeDefaultDeviceChangeListener() {
        guard let block = deviceListenerBlock else { return }
        var address = AudioObjectPropertyAddress(
            mSelector: kAudioHardwarePropertyDefaultOutputDevice,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain
        )
        AudioObjectRemovePropertyListenerBlock(
            AudioObjectID(kAudioObjectSystemObject), &address, .main, block
        )
        deviceListenerBlock = nil
    }
}
