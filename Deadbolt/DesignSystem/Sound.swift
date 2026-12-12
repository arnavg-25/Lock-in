import AVFoundation
import SwiftUI

/// Short UI sound effects: CC0 recordings from Kenney's Interface Sounds (see CREDITS.md).
///
/// Uses the `.ambient` session: respects the ring/silent switch and never
/// interrupts the user's music. The mute toggle is persisted.
@MainActor
final class Sound {
    enum Effect: String, CaseIterable {
        case boltClunk = "bolt-clunk"
        case unbolt = "unbolt"
        case flapTick = "flap-tick"
    }

    static let shared = Sound()
    /// UserDefaults key for the persisted mute toggle (Settings → Mute sounds).
    /// Haptics still play when muted.
    static let mutedKey = "sound.muted"

    private var players: [Effect: AVAudioPlayer] = [:]

    var isMuted: Bool {
        get { UserDefaults.standard.bool(forKey: Self.mutedKey) }
        set { UserDefaults.standard.set(newValue, forKey: Self.mutedKey) }
    }

    private init() {
        try? AVAudioSession.sharedInstance().setCategory(.ambient, options: [.mixWithOthers])
        for effect in Effect.allCases {
            guard let url = Bundle.main.url(forResource: effect.rawValue, withExtension: "wav"),
                  let player = try? AVAudioPlayer(contentsOf: url) else { continue }
            player.prepareToPlay()
            players[effect] = player
        }
    }

    func play(_ effect: Effect, volume: Float = 1) {
        guard !isMuted, let player = players[effect] else { return }
        try? AVAudioSession.sharedInstance().setActive(true, options: [])
        player.volume = volume
        player.currentTime = 0
        player.play()
    }
}
