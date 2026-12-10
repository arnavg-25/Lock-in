import SwiftUI

/// Custom line icons, drawn on a 24-pt grid with one stroke weight, square
/// caps and mitred joins. Verdigris on dark by default.
enum DeadboltIcon: String, CaseIterable, Identifiable {
    case locked, unlocked, cards, drawer, stats, timer, key, back, plus, more, settings

    var id: String { rawValue }

    var accessibilityName: String {
        switch self {
        case .locked: "Bolted"
        case .unlocked: "Open"
        case .cards: "Flashcards"
        case .drawer: "Catalog drawer"
        case .stats: "Stats"
        case .timer: "Timer"
        case .key: "Key"
        case .back: "Back"
        case .plus: "Add"
        case .more: "More"
        case .settings: "Settings"
        }
    }

    /// Path in a 24×24 box.
    fileprivate var path: Path {
        var p = Path()
        switch self {
        case .locked:
            p.addRect(CGRect(x: 4.5, y: 10.5, width: 15, height: 10))
            p.move(to: CGPoint(x: 8, y: 10.5))
            p.addLine(to: CGPoint(x: 8, y: 7))
            p.addArc(center: CGPoint(x: 12, y: 7), radius: 4, startAngle: .degrees(180), endAngle: .degrees(0), clockwise: false)
            p.addLine(to: CGPoint(x: 16, y: 10.5))
            p.move(to: CGPoint(x: 12, y: 14))
            p.addLine(to: CGPoint(x: 12, y: 17))
        case .unlocked:
            // Shackle lifted clear of the body, right leg free: reads as open
            // even at 16 pt.
            p.addRect(CGRect(x: 4.5, y: 10.5, width: 15, height: 10))
            p.move(to: CGPoint(x: 8, y: 10.5))
            p.addLine(to: CGPoint(x: 8, y: 4.5))
            p.addArc(center: CGPoint(x: 12, y: 4.5), radius: 4, startAngle: .degrees(180), endAngle: .degrees(0), clockwise: false)
            p.addLine(to: CGPoint(x: 16, y: 6.5))
            p.move(to: CGPoint(x: 12, y: 14))
            p.addLine(to: CGPoint(x: 12, y: 17))
        case .cards:
            p.addRect(CGRect(x: 6.5, y: 4.5, width: 14, height: 10))
            p.move(to: CGPoint(x: 3.5, y: 9.5))
            p.addLine(to: CGPoint(x: 3.5, y: 19.5))
            p.addLine(to: CGPoint(x: 17.5, y: 19.5))
            p.move(to: CGPoint(x: 6.5, y: 7.5))
            p.addLine(to: CGPoint(x: 20.5, y: 7.5))
        case .drawer:
            p.addRect(CGRect(x: 3.5, y: 6.5, width: 17, height: 12))
            p.addRect(CGRect(x: 9, y: 9, width: 6, height: 3.5))
            p.move(to: CGPoint(x: 10, y: 15.5))
            p.addLine(to: CGPoint(x: 14, y: 15.5))
        case .stats:
            p.move(to: CGPoint(x: 3.5, y: 20.5))
            p.addLine(to: CGPoint(x: 20.5, y: 20.5))
            p.addRect(CGRect(x: 5.5, y: 12.5, width: 3, height: 8))
            p.addRect(CGRect(x: 10.5, y: 6.5, width: 3, height: 14))
            p.addRect(CGRect(x: 15.5, y: 9.5, width: 3, height: 11))
        case .timer:
            p.addEllipse(in: CGRect(x: 4.5, y: 6.5, width: 15, height: 15))
            p.move(to: CGPoint(x: 10, y: 3.5))
            p.addLine(to: CGPoint(x: 14, y: 3.5))
            p.move(to: CGPoint(x: 12, y: 3.5))
            p.addLine(to: CGPoint(x: 12, y: 6.5))
            p.move(to: CGPoint(x: 12, y: 14))
            p.addLine(to: CGPoint(x: 15, y: 10.5))
        case .key:
            p.addEllipse(in: CGRect(x: 3.5, y: 8.5, width: 7, height: 7))
            p.move(to: CGPoint(x: 10.5, y: 12))
            p.addLine(to: CGPoint(x: 20.5, y: 12))
            p.move(to: CGPoint(x: 17.5, y: 12))
            p.addLine(to: CGPoint(x: 17.5, y: 15.5))
            p.move(to: CGPoint(x: 20.5, y: 12))
            p.addLine(to: CGPoint(x: 20.5, y: 15))
        case .back:
            p.move(to: CGPoint(x: 15, y: 4.5))
            p.addLine(to: CGPoint(x: 7.5, y: 12))
            p.addLine(to: CGPoint(x: 15, y: 19.5))
        case .plus:
            p.move(to: CGPoint(x: 12, y: 4.5))
            p.addLine(to: CGPoint(x: 12, y: 19.5))
            p.move(to: CGPoint(x: 4.5, y: 12))
            p.addLine(to: CGPoint(x: 19.5, y: 12))
        case .more:
            // Three short square marks: drawn, not a glyph.
            for x in [5.0, 12.0, 19.0] {
                p.addRect(CGRect(x: x - 1, y: 11, width: 2, height: 2))
            }
        case .settings:
            // A safe dial: ring, eight ticks, a pointer.
            p.addEllipse(in: CGRect(x: 6, y: 6, width: 12, height: 12))
            for i in 0..<8 {
                let a = Double(i) * .pi / 4
                p.move(to: CGPoint(x: 12 + cos(a) * 8.5, y: 12 + sin(a) * 8.5))
                p.addLine(to: CGPoint(x: 12 + cos(a) * 10.5, y: 12 + sin(a) * 10.5))
            }
            p.move(to: CGPoint(x: 12, y: 12))
            p.addLine(to: CGPoint(x: 12, y: 8))
        }
        return p
    }
}

private struct IconShape: Shape {
    let icon: DeadboltIcon
    func path(in rect: CGRect) -> Path {
        let scale = min(rect.width, rect.height) / 24
        return icon.path.applying(
            CGAffineTransform(translationX: rect.minX, y: rect.minY).scaledBy(x: scale, y: scale)
        )
    }
}

/// Draws a `DeadboltIcon`. Decorative by default; pass `label` when the icon
/// carries meaning on its own (it should usually sit next to text instead).
struct IconView: View {
    let icon: DeadboltIcon
    var size: CGFloat = 24
    var color: Color = Theme.verdigris
    var label: String?

    @ScaledMetric(relativeTo: .body) private var scale: CGFloat = 1

    var body: some View {
        let s = size * scale
        IconShape(icon: icon)
            .stroke(color, style: StrokeStyle(lineWidth: Theme.Stroke.icon * s / 24 * 1.15, lineCap: .square, lineJoin: .miter))
            .frame(width: s, height: s)
            .accessibilityHidden(label == nil)
            .accessibilityLabel(label ?? icon.accessibilityName)
    }
}
