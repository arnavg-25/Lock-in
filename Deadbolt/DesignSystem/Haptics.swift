import CoreHaptics
import UIKit

/// Core Haptics patterns. Every call is a no-op on hardware without haptics
/// (and in the Simulator), so callers never need to check.
@MainActor
final class Haptics {
    static let shared = Haptics()

    private var engine: CHHapticEngine?
    private let supportsHaptics = CHHapticEngine.capabilitiesForHardware().supportsHaptics

    private init() {
        prepare()
    }

    private func prepare() {
        guard supportsHaptics else { return }
        do {
            let engine = try CHHapticEngine()
            engine.isAutoShutdownEnabled = true
            // No resetHandler closure on purpose: it fires off the main actor.
            // A failed play() drops the engine and the next call rebuilds it.
            try engine.start()
            self.engine = engine
        } catch {
            engine = nil
        }
    }

    private func play(_ events: [CHHapticEvent]) {
        guard supportsHaptics else { return }
        if engine == nil { prepare() }
        guard let engine else { return }
        do {
            try engine.start()
            let pattern = try CHHapticPattern(events: events, parameters: [])
            let player = try engine.makePlayer(with: pattern)
            try player.start(atTime: CHHapticTimeImmediate)
        } catch {
            // Haptics are garnish; never fail a flow because of them.
            // The engine may have been reset by the system: rebuild next time.
            self.engine = nil
        }
    }

    private static func transient(_ intensity: Float, _ sharpness: Float, at time: TimeInterval = 0) -> CHHapticEvent {
        CHHapticEvent(
            eventType: .hapticTransient,
            parameters: [
                CHHapticEventParameter(parameterID: .hapticIntensity, value: intensity),
                CHHapticEventParameter(parameterID: .hapticSharpness, value: sharpness),
            ],
            relativeTime: time
        )
    }

    private static func rumble(_ intensity: Float, _ sharpness: Float, at time: TimeInterval, duration: TimeInterval) -> CHHapticEvent {
        CHHapticEvent(
            eventType: .hapticContinuous,
            parameters: [
                CHHapticEventParameter(parameterID: .hapticIntensity, value: intensity),
                CHHapticEventParameter(parameterID: .hapticSharpness, value: sharpness),
            ],
            relativeTime: time,
            duration: duration
        )
    }

    /// The vault bolting shut: a heavy, dull hit, then three bolts seating.
    func clunk() {
        play([
            Self.transient(1.0, 0.15),
            Self.rumble(0.55, 0.05, at: 0.0, duration: 0.18),
            Self.transient(0.55, 0.7, at: 0.11),
            Self.transient(0.5, 0.7, at: 0.15),
            Self.transient(0.45, 0.7, at: 0.185),
        ])
    }

    /// The reverse: bolts slide back first, then a lighter release.
    func unclunk() {
        play([
            Self.transient(0.45, 0.75),
            Self.transient(0.45, 0.75, at: 0.035),
            Self.transient(0.45, 0.75, at: 0.07),
            Self.transient(0.7, 0.3, at: 0.12),
        ])
    }

    /// One split-flap leaf landing. Tiny and crisp.
    func flapTick() {
        play([Self.transient(0.35, 0.9)])
    }

    /// Press feedback for hard buttons.
    func press() {
        play([Self.transient(0.5, 0.5)])
    }

    /// One step of a hold-to-confirm ramp; `progress` in 0...1 escalates it.
    func holdStep(progress: Double) {
        let p = Float(max(0, min(1, progress)))
        play([Self.transient(0.25 + 0.6 * p, 0.35 + 0.5 * p)])
    }
}
