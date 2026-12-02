import AVFAudio

enum FocusSound: String, CaseIterable, Codable {
    case off = "Off"
    case rain = "Rain"
    case white = "White noise"
    case binaural = "40 Hz binaural"
    case lowTone = "220 Hz tone"
    case highTone = "432 Hz tone"

    var resource: String? {
        switch self {
        case .off: nil
        case .rain: "Rain"
        case .white: "WhiteNoise"
        case .binaural: "Binaural40"
        case .lowTone: "Tone220"
        case .highTone: "Tone432"
        }
    }
}

struct SoundSettings: Codable, Equatable {
    var sound: FocusSound = .off
    var volume: Double = 0.45
}

@MainActor
final class AmbientPlayer {
    private var current: FocusSound = .off
    private var player: AVAudioPlayer?

    func update(sound: FocusSound, volume: Double) {
        if sound != current {
            if let previous = player {
                previous.setVolume(0, fadeDuration: 0.15)
                Task {
                    try? await Task.sleep(for: .milliseconds(160))
                    previous.stop()
                }
            }
            player = nil
            current = .off
            guard let name = sound.resource,
                  let url = Bundle.main.url(forResource: name, withExtension: "wav"),
                  let next = try? AVAudioPlayer(contentsOf: url) else { return }
            next.numberOfLoops = -1
            next.volume = 0
            guard next.play() else { return }
            current = sound
            player = next
        }
        player?.setVolume(Float(volume), fadeDuration: 0.2)
    }
}
