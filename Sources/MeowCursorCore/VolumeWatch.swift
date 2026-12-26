import Foundation
import CoreAudio
import AudioToolbox

/// Notices when somebody turns the macOS output volume up, down, or mutes it.
public final class VolumeWatch {
    private let lock = NSLock()
    private var changed = false
    private var running = false
    private var thread: Thread?

    public init() {}

    public func takeChange() -> Bool {
        lock.lock()
        let v = changed
        changed = false
        lock.unlock()
        return v
    }

    public func start() {
        lock.lock()
        guard !running else { lock.unlock(); return }
        running = true
        lock.unlock()

        let t = Thread { [weak self] in self?.run() }
        t.name = "meow-volume"
        t.start()
        thread = t
    }

    public func stop() {
        lock.lock()
        running = false
        lock.unlock()
    }

    private func isRunning() -> Bool {
        lock.lock()
        let r = running
        lock.unlock()
        return r
    }

    private func run() {
        var lastVol: Float = -1
        var lastMute: UInt32 = 0
        var initialized = false

        while isRunning() {
            if let (vol, mute) = readDefaultOutputVolume() {
                if initialized && (abs(vol - lastVol) > 0.001 || mute != lastMute) {
                    lock.lock()
                    changed = true
                    lock.unlock()
                }
                lastVol = vol
                lastMute = mute
                initialized = true
            }
            Thread.sleep(forTimeInterval: 0.15)
        }
    }

    private func readDefaultOutputVolume() -> (Float, UInt32)? {
        var deviceID = AudioDeviceID(0)
        var size = UInt32(MemoryLayout<AudioDeviceID>.size)
        var addr = AudioObjectPropertyAddress(
            mSelector: kAudioHardwarePropertyDefaultOutputDevice,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain
        )
        let status = AudioObjectGetPropertyData(AudioObjectID(kAudioObjectSystemObject), &addr, 0, nil, &size, &deviceID)
        guard status == noErr, deviceID != 0 else { return nil }

        var volume: Float32 = 0
        var volSize = UInt32(MemoryLayout<Float32>.size)
        var volAddr = AudioObjectPropertyAddress(
            mSelector: kAudioHardwareServiceDeviceProperty_VirtualMainVolume,
            mScope: kAudioDevicePropertyScopeOutput,
            mElement: kAudioObjectPropertyElementMain
        )
        let hasVol = AudioObjectHasProperty(deviceID, &volAddr)
        if hasVol {
            _ = AudioObjectGetPropertyData(deviceID, &volAddr, 0, nil, &volSize, &volume)
        }

        var mute: UInt32 = 0
        var muteSize = UInt32(MemoryLayout<UInt32>.size)
        var muteAddr = AudioObjectPropertyAddress(
            mSelector: kAudioDevicePropertyMute,
            mScope: kAudioDevicePropertyScopeOutput,
            mElement: kAudioObjectPropertyElementMain
        )
        if AudioObjectHasProperty(deviceID, &muteAddr) {
            _ = AudioObjectGetPropertyData(deviceID, &muteAddr, 0, nil, &muteSize, &mute)
        }

        return (volume, mute)
    }
}
