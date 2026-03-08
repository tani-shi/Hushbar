import CoreAudio
import Foundation

final class AudioManager: ObservableObject {
    @Published private(set) var isMuted: Bool = false

    private var defaultInputDeviceID: AudioDeviceID = kAudioObjectUnknown
    private var savedVolume: Float32 = 1.0
    private var volumeListenerBlock: AudioObjectPropertyListenerBlock?
    private var deviceListenerBlock: AudioObjectPropertyListenerBlock?

    init() {
        defaultInputDeviceID = Self.getDefaultInputDeviceID()
        let volume = Self.getInputVolume(for: defaultInputDeviceID)
        isMuted = volume == 0
        if !isMuted {
            savedVolume = volume
        }
        addVolumeListener()
        addDefaultDeviceChangeListener()
    }

    deinit {
        removeVolumeListener()
        removeDefaultDeviceChangeListener()
    }

    func toggleMute() {
        guard defaultInputDeviceID != kAudioObjectUnknown else { return }
        if isMuted {
            setInputVolume(savedVolume)
        } else {
            let current = Self.getInputVolume(for: defaultInputDeviceID)
            if current > 0 {
                savedVolume = current
            }
            setInputVolume(0)
        }
    }

    // MARK: - CoreAudio helpers

    private static func getDefaultInputDeviceID() -> AudioDeviceID {
        var deviceID = kAudioObjectUnknown
        var size = UInt32(MemoryLayout<AudioDeviceID>.size)
        var address = AudioObjectPropertyAddress(
            mSelector: kAudioHardwarePropertyDefaultInputDevice,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain
        )
        AudioObjectGetPropertyData(
            AudioObjectID(kAudioObjectSystemObject), &address, 0, nil, &size, &deviceID
        )
        return deviceID
    }

    private static func getInputVolume(for deviceID: AudioDeviceID) -> Float32 {
        guard deviceID != kAudioObjectUnknown else { return 0 }
        var volume: Float32 = 0
        var size = UInt32(MemoryLayout<Float32>.size)
        var address = AudioObjectPropertyAddress(
            mSelector: kAudioDevicePropertyVolumeScalar,
            mScope: kAudioDevicePropertyScopeInput,
            mElement: kAudioObjectPropertyElementMain
        )
        // Try master element first, then channel 1
        var status = AudioObjectGetPropertyData(deviceID, &address, 0, nil, &size, &volume)
        if status != noErr {
            address.mElement = 1
            status = AudioObjectGetPropertyData(deviceID, &address, 0, nil, &size, &volume)
        }
        guard status == noErr else { return 0 }
        return volume
    }

    private func setInputVolume(_ volume: Float32) {
        guard defaultInputDeviceID != kAudioObjectUnknown else { return }
        var vol = volume
        let size = UInt32(MemoryLayout<Float32>.size)
        var address = AudioObjectPropertyAddress(
            mSelector: kAudioDevicePropertyVolumeScalar,
            mScope: kAudioDevicePropertyScopeInput,
            mElement: kAudioObjectPropertyElementMain
        )
        var status = AudioObjectSetPropertyData(defaultInputDeviceID, &address, 0, nil, size, &vol)
        if status != noErr {
            address.mElement = 1
            status = AudioObjectSetPropertyData(defaultInputDeviceID, &address, 0, nil, size, &vol)
        }
    }

    // MARK: - Listeners

    private func addVolumeListener() {
        guard defaultInputDeviceID != kAudioObjectUnknown else { return }
        var address = AudioObjectPropertyAddress(
            mSelector: kAudioDevicePropertyVolumeScalar,
            mScope: kAudioDevicePropertyScopeInput,
            mElement: kAudioObjectPropertyElementMain
        )
        let block: AudioObjectPropertyListenerBlock = { [weak self] _, _ in
            guard let self else { return }
            let volume = Self.getInputVolume(for: self.defaultInputDeviceID)
            DispatchQueue.main.async {
                self.isMuted = volume == 0
                if volume > 0 {
                    self.savedVolume = volume
                }
            }
        }
        volumeListenerBlock = block
        AudioObjectAddPropertyListenerBlock(defaultInputDeviceID, &address, .main, block)
    }

    private func removeVolumeListener() {
        guard defaultInputDeviceID != kAudioObjectUnknown, let block = volumeListenerBlock else {
            return
        }
        var address = AudioObjectPropertyAddress(
            mSelector: kAudioDevicePropertyVolumeScalar,
            mScope: kAudioDevicePropertyScopeInput,
            mElement: kAudioObjectPropertyElementMain
        )
        AudioObjectRemovePropertyListenerBlock(defaultInputDeviceID, &address, .main, block)
        volumeListenerBlock = nil
    }

    private func addDefaultDeviceChangeListener() {
        var address = AudioObjectPropertyAddress(
            mSelector: kAudioHardwarePropertyDefaultInputDevice,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain
        )
        let block: AudioObjectPropertyListenerBlock = { [weak self] _, _ in
            guard let self else { return }
            self.removeVolumeListener()
            self.defaultInputDeviceID = Self.getDefaultInputDeviceID()
            let volume = Self.getInputVolume(for: self.defaultInputDeviceID)
            DispatchQueue.main.async {
                self.isMuted = volume == 0
                if volume > 0 {
                    self.savedVolume = volume
                }
            }
            self.addVolumeListener()
        }
        deviceListenerBlock = block
        AudioObjectAddPropertyListenerBlock(
            AudioObjectID(kAudioObjectSystemObject), &address, .main, block
        )
    }

    private func removeDefaultDeviceChangeListener() {
        guard let block = deviceListenerBlock else { return }
        var address = AudioObjectPropertyAddress(
            mSelector: kAudioHardwarePropertyDefaultInputDevice,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain
        )
        AudioObjectRemovePropertyListenerBlock(
            AudioObjectID(kAudioObjectSystemObject), &address, .main, block
        )
        deviceListenerBlock = nil
    }
}
