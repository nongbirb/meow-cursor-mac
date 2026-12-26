import Foundation
import AVFoundation

/// Plays character sounds from assets/voice.bin on a dedicated serial queue.
public final class Voice {
    private var sounds: [String: [Data]] = [:]
    private var lastPick: [String: Int] = [:]
    private let queue = DispatchQueue(label: "com.meowcursor.voice", qos: .userInitiated)
    private var player: AVAudioPlayer?
    private var purrPlayer: AVAudioPlayer?

    private var _level: Int = 60
    private var _character: String = "cat"
    private var _purring: Bool = false

    public var names: [String] { Array(sounds.keys) }

    public init() throws {
        guard let url = ResourceLoader.url(forResource: "voice.bin") else {
            throw Body.BodyError.resourceNotFound("voice.bin")
        }
        let raw = try Data(contentsOf: url)
        var cursor = BinaryCursor(data: raw)
        let count = Int(try cursor.readUInt16())
        for _ in 0..<count {
            let name = try cursor.readDotNetString()
            let len = Int(try cursor.readInt32())
            let wav = Data(try cursor.readBytes(len))
            sounds[name, default: []].append(wav)
        }
    }

    public var level: Int {
        get { queue.sync { _level } }
        set {
            queue.async { [weak self] in
                guard let self = self else { return }
                self._level = max(0, min(100, newValue))
                self.updatePurr()
            }
        }
    }

    public var character: String {
        get { queue.sync { _character } }
        set {
            queue.async { [weak self] in
                guard let self = self else { return }
                self._character = newValue
                self.updatePurr()
            }
        }
    }

    public func play(_ name: String) {
        queue.async { [weak self] in
            guard let self = self, self._level > 0 else { return }
            let key = self._character == "cat" ? name : "\(self._character):\(name)"
            guard let wav = self.pick(key) else { return }
            self.purrPlayer?.stop()
            self.player?.stop()
            if let p = try? AVAudioPlayer(data: wav) {
                p.volume = Float(pow(Double(self._level) / 100.0, 1.6))
                p.prepareToPlay()
                p.play()
                self.player = p
                if self._purring && self._character == "cat" {
                    self.queue.asyncAfter(deadline: .now() + 0.7) { [weak self] in
                        self?.updatePurr()
                    }
                }
            }
        }
    }

    public func purr(_ on: Bool) {
        queue.async { [weak self] in
            guard let self = self, self._purring != on else { return }
            self._purring = on
            self.updatePurr()
        }
    }

    public func stop() {
        queue.async { [weak self] in
            self?.player?.stop()
            self?.purrPlayer?.stop()
            self?.player = nil
            self?.purrPlayer = nil
        }
    }

    private func updatePurr() {
        let shouldPurr = _purring && _character == "cat" && _level > 0
        if shouldPurr {
            if purrPlayer == nil, let wav = sounds["purr"]?.first, let p = try? AVAudioPlayer(data: wav) {
                p.numberOfLoops = -1
                purrPlayer = p
            }
            purrPlayer?.volume = Float(pow(Double(_level) / 100.0, 1.6))
            if purrPlayer?.isPlaying == false { purrPlayer?.play() }
        } else {
            purrPlayer?.stop()
        }
    }

    private func pick(_ name: String) -> Data? {
        guard let list = sounds[name], !list.isEmpty else { return nil }
        var idx = Int.random(in: 0..<list.count)
        if list.count > 1, let prev = lastPick[name], prev == idx {
            idx = (idx + 1) % list.count
        }
        lastPick[name] = idx
        return list[idx]
    }
}
