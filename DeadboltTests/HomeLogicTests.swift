import CoreGraphics
import Testing
@testable import Deadbolt

struct DropLogicTests {
    let mouth = CGRect(x: 60, y: 500, width: 260, height: 46)
    let slip = CGSize(width: 340, height: 170)

    @Test func restingSlipDoesNotDrop() {
        #expect(!DropLogic.accepts(slipCenter: CGPoint(x: 190, y: 250), slipSize: slip, mouth: mouth))
    }

    @Test func slipOverMouthDrops() {
        #expect(DropLogic.accepts(slipCenter: CGPoint(x: 190, y: 480), slipSize: slip, mouth: mouth))
    }

    @Test func slipFarToTheSideDoesNotDrop() {
        #expect(!DropLogic.accepts(slipCenter: CGPoint(x: 520, y: 480), slipSize: slip, mouth: mouth))
    }

    @Test func readinessIsClamped() {
        let rest = CGPoint(x: 190, y: 250)
        #expect(DropLogic.readiness(slipCenter: rest, restingCenter: rest, slipSize: slip, mouth: mouth) == 0)
        #expect(DropLogic.readiness(slipCenter: CGPoint(x: 190, y: 600), restingCenter: rest, slipSize: slip, mouth: mouth) == 1)
        let mid = DropLogic.readiness(slipCenter: CGPoint(x: 190, y: 320), restingCenter: rest, slipSize: slip, mouth: mouth)
        #expect(mid > 0 && mid < 1)
    }

    @Test func feedScaleFitsMouth() {
        let s = DropLogic.feedScale(slipWidth: 340, mouthWidth: 260)
        #expect(340 * s <= 260 - 16 + 0.001)
        #expect(DropLogic.feedScale(slipWidth: 100, mouthWidth: 260) == 1)
    }
}
