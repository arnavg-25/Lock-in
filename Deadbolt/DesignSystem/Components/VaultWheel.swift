import SwiftUI

/// The vault door, drawn in Canvas: riveted frame, door plate, dial ticks,
/// a five-spoke handwheel, and eight bolts that shoot into the frame.
///
/// `progress` 0 = open (wheel home, bolts retracted), 1 = bolted shut.
/// Animate it with `VaultWheel.lockAnimation`; the wheel spins for most of
/// the travel and the bolts only throw in the last stretch, so the "clunk"
/// lands when the bolts seat.
struct VaultWheel: View, Animatable {
    var progress: Double

    nonisolated var animatableData: Double {
        get { progress }
        set { progress = newValue }
    }

    /// Heavy start, heavier stop.
    static let lockAnimation = Animation.timingCurve(0.7, 0, 0.3, 1, duration: 0.95)
    static let unlockAnimation = Animation.timingCurve(0.5, 0, 0.25, 1, duration: 0.7)

    /// Total wheel travel when bolting.
    static let spin: Double = .pi * 1.5

    var body: some View {
        Canvas { ctx, size in
            Self.draw(in: &ctx, size: size, progress: progress)
        }
        .aspectRatio(1, contentMode: .fit)
        .accessibilityHidden(true)
    }

    private static func point(_ c: CGPoint, _ r: CGFloat, _ a: Double) -> CGPoint {
        CGPoint(x: c.x + r * CGFloat(cos(a)), y: c.y + r * CGFloat(sin(a)))
    }

    private static func circle(_ c: CGPoint, _ r: CGFloat) -> Path {
        Path(ellipseIn: CGRect(x: c.x - r, y: c.y - r, width: r * 2, height: r * 2))
    }

    static func draw(in ctx: inout GraphicsContext, size: CGSize, progress: Double) {
        let s = min(size.width, size.height)
        let R = s / 2
        let c = CGPoint(x: size.width / 2, y: size.height / 2)
        let lw = max(1.5, s * 0.008)
        let p = max(0, min(1, progress))
        let boltT = max(0, min(1, (p - 0.72) / 0.28))
        let theta = -Double.pi / 2 + spin * p

        // 1. Frame (the jamb), with rivets.
        ctx.fill(circle(c, R * 0.995), with: .color(Theme.background))
        ctx.stroke(circle(c, R * 0.995 - lw / 2), with: .color(Theme.border), lineWidth: lw)
        for i in 0..<16 {
            let a = Double(i) / 16 * 2 * .pi + .pi / 16
            let rv = circle(point(c, R * 0.93, a), R * 0.018)
            ctx.fill(rv, with: .color(Theme.surface))
            ctx.stroke(rv, with: .color(Theme.border), lineWidth: lw * 0.75)
        }

        // 2. The gap between frame and door.
        ctx.fill(circle(c, R * 0.875), with: .color(Theme.recess))

        // 3. Door plate.
        ctx.fill(circle(c, R * 0.85), with: .color(Theme.surface))
        ctx.stroke(circle(c, R * 0.85 - lw / 2), with: .color(Theme.borderStrong), lineWidth: lw)

        // 4. Bolts: retracted inside the door, thrown across the gap when locked.
        let boltW = R * 0.075
        let boltIn = R * 0.66
        let boltLen = R * (0.12 + 0.2 * boltT)
        for i in 0..<8 {
            let a = Double(i) / 8 * 2 * .pi + .pi / 8
            var bolt = ctx
            bolt.translateBy(x: c.x, y: c.y)
            bolt.rotate(by: .radians(a))
            let rect = CGRect(x: boltIn, y: -boltW / 2, width: boltLen, height: boltW)
            let path = Path(rect)
            bolt.fill(path, with: .color(boltT >= 1 ? Theme.verdigris : Theme.borderStrong))
            bolt.stroke(path, with: .color(Theme.recess), lineWidth: lw)
        }

        // 5. Dial ticks on the door face (static).
        for i in 0..<60 {
            let a = Double(i) / 60 * 2 * .pi
            let major = i % 5 == 0
            var tick = Path()
            tick.move(to: point(c, R * (major ? 0.555 : 0.585), a))
            tick.addLine(to: point(c, R * 0.62, a))
            ctx.stroke(tick, with: .color(major ? Theme.borderStrong : Theme.border), lineWidth: lw * (major ? 1.2 : 0.8))
        }

        // 6. Index pointer at twelve o'clock (static).
        var pointer = Path()
        pointer.move(to: CGPoint(x: c.x, y: c.y - R * 0.635))
        pointer.addLine(to: CGPoint(x: c.x - R * 0.035, y: c.y - R * 0.70))
        pointer.addLine(to: CGPoint(x: c.x + R * 0.035, y: c.y - R * 0.70))
        pointer.closeSubpath()
        ctx.fill(pointer, with: .color(Theme.verdigris))

        // 7. The handwheel (rotates).
        let rim = R * 0.42
        ctx.stroke(circle(c, rim), with: .color(Theme.verdigris), lineWidth: lw * 2.6)
        ctx.stroke(circle(c, rim - lw * 2.6), with: .color(Theme.verdigrisDeep), lineWidth: lw * 0.8)
        for i in 0..<5 {
            let a = theta + Double(i) / 5 * 2 * .pi
            var spoke = Path()
            spoke.move(to: point(c, R * 0.12, a))
            spoke.addLine(to: point(c, R * 0.52, a))
            ctx.stroke(spoke, with: .color(Theme.verdigris), style: StrokeStyle(lineWidth: lw * 3, lineCap: .butt))
            let knob = circle(point(c, R * 0.53, a), R * 0.05)
            ctx.fill(knob, with: .color(Theme.verdigris))
            ctx.stroke(knob, with: .color(Theme.verdigrisDeep), lineWidth: lw)
        }
        // Rim notch so the spin reads even with symmetric spokes.
        let notch = circle(point(c, rim, theta + .pi / 5), R * 0.028)
        ctx.fill(notch, with: .color(Theme.recess))

        // Hub.
        ctx.fill(circle(c, R * 0.14), with: .color(Theme.recess))
        ctx.stroke(circle(c, R * 0.14), with: .color(Theme.verdigris), lineWidth: lw * 2)
        ctx.fill(circle(c, R * 0.07), with: .color(Theme.verdigris))
        var slot = Path()
        slot.move(to: point(c, R * 0.05, theta))
        slot.addLine(to: point(c, R * 0.05, theta + .pi))
        ctx.stroke(slot, with: .color(Theme.recess), lineWidth: lw * 1.4)

        // 8. Status lamp at six o'clock on the frame. Colour is a hint only:
        // screens always say "Bolted" / "Open" in text next to the wheel.
        let lamp = circle(CGPoint(x: c.x, y: c.y + R * 0.935), R * 0.03)
        ctx.fill(lamp, with: .color(boltT >= 1 ? Theme.locked : Theme.unlocked))
        ctx.stroke(lamp, with: .color(Theme.recess), lineWidth: lw)
    }
}

/// A vault wheel that knows how to bolt and unbolt itself, with the clunk.
struct VaultDoor: View {
    /// Drive this; the door animates to match and fires haptics + sound.
    var isBolted: Bool
    var onSettled: ((Bool) -> Void)?

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var progress: Double

    init(isBolted: Bool, onSettled: ((Bool) -> Void)? = nil) {
        self.isBolted = isBolted
        self.onSettled = onSettled
        _progress = State(initialValue: isBolted ? 1 : 0)
    }

    var body: some View {
        VaultWheel(progress: progress)
            .onChange(of: isBolted) { _, bolted in
                if reduceMotion {
                    progress = bolted ? 1 : 0
                    settle(bolted)
                    return
                }
                if !bolted {
                    // Bolts slide back first: the sound leads the motion.
                    Haptics.shared.unclunk()
                    Sound.shared.play(.unbolt)
                }
                withAnimation(bolted ? VaultWheel.lockAnimation : VaultWheel.unlockAnimation) {
                    progress = bolted ? 1 : 0
                } completion: {
                    settle(bolted)
                }
            }
    }

    private func settle(_ bolted: Bool) {
        if bolted {
            Haptics.shared.clunk()
            Sound.shared.play(.boltClunk)
        }
        onSettled?(bolted)
    }
}
