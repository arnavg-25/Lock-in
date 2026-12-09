import CoreGraphics

/// Pure geometry for the night-drop gesture. No UI, unit-tested.
enum DropLogic {
    /// Minute presets printed on the deposit slip.
    static let presets = [25, 45, 60, 90]

    /// Whether a released slip should drop into the chute.
    ///
    /// The slip drops when its centre (after the drag, including the flick's
    /// predicted travel) is close above the mouth or past it, and it hasn't
    /// been pulled far off to one side.
    static func accepts(slipCenter: CGPoint, slipSize: CGSize, mouth: CGRect) -> Bool {
        guard mouth.width > 0, slipSize.height > 0 else { return false }
        let reachLine = mouth.minY - slipSize.height * 0.55
        let horizontalSlack = max(mouth.width, slipSize.width) * 0.6
        return slipCenter.y >= reachLine && abs(slipCenter.x - mouth.midX) <= horizontalSlack
    }

    /// How close a dragged slip is to dropping, 0 (at rest) to 1 (will drop).
    /// Drives the chute's "ready" light while dragging.
    static func readiness(slipCenter: CGPoint, restingCenter: CGPoint, slipSize: CGSize, mouth: CGRect) -> Double {
        let reachLine = mouth.minY - slipSize.height * 0.55
        let span = reachLine - restingCenter.y
        guard span > 0 else { return 1 }
        return min(1, max(0, Double((slipCenter.y - restingCenter.y) / span)))
    }

    /// Uniform scale that makes the slip fit the mouth with a margin each side.
    static func feedScale(slipWidth: CGFloat, mouthWidth: CGFloat) -> CGFloat {
        guard slipWidth > 0 else { return 1 }
        return min(1, max(0.3, (mouthWidth - 16) / slipWidth))
    }
}
