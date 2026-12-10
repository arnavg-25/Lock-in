import SwiftUI

/// Where a break is: choosing a game, playing it, or reading the score.
enum BreakStage: Equatable {
    case picking
    case playing(GameKind)
    case result(GameKind, score: Int)
}

/// The whole break, shown inside the vault in place of the countdown.
struct BreakView: View {
    let stage: BreakStage
    let cards: [Card]
    let courseName: String
    var onPick: (GameKind) -> Void
    var onCancel: () -> Void
    var onEnd: (GameKind, Int) -> Void
    var onDone: () -> Void

    var body: some View {
        switch stage {
        case .picking:
            BreakPicker(cardCount: cards.count, courseName: courseName, onPick: onPick, onCancel: onCancel)
        case .playing(let kind):
            GameFrame(kind: kind, cards: cards) { onEnd(kind, $0) }
        case .result(let kind, let score):
            BreakResult(kind: kind, score: score, onDone: onDone)
        }
    }
}

// MARK: - Picker

/// Pick a game. Study games use this course's cards; brain games need none.
private struct BreakPicker: View {
    let cardCount: Int
    let courseName: String
    var onPick: (GameKind) -> Void
    var onCancel: () -> Void

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Theme.Space.l) {
                VStack(alignment: .leading, spacing: Theme.Space.xxs) {
                    Text("Pick your break")
                        .font(.dbTitle)
                        .foregroundStyle(Theme.textPrimary)
                        .accessibilityAddTraits(.isHeader)
                    Text("\(BreakRules.breakSeconds) seconds. The clock starts when you pick.")
                        .font(.dbCallout)
                        .foregroundStyle(Theme.textSecondary)
                }
                group("Study \(courseName)", kinds: GameKind.allCases.filter(\.usesCards))
                group("Rest your brain", kinds: GameKind.allCases.filter { !$0.usesCards })
            }
            .padding(.bottom, Theme.Space.l)
        }
        .scrollIndicators(.hidden)
        .safeAreaInset(edge: .bottom, spacing: 0) {
            Button("Not now, back to the vault", action: onCancel)
                .font(.dbBodyStrong)
                .foregroundStyle(Theme.verdigris)
                .frame(maxWidth: .infinity, minHeight: 44)
                .background(Theme.background)
                .accessibilityHint("Keeps the break banked.")
        }
    }

    private func group(_ title: String, kinds: [GameKind]) -> some View {
        VStack(alignment: .leading, spacing: Theme.Space.xs) {
            Text(title)
                .font(.dbHeading)
                .foregroundStyle(Theme.textPrimary)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            VStack(spacing: 0) {
                ForEach(kinds) { kind in
                    row(kind)
                    if kind != kinds.last {
                        Rectangle().fill(Theme.border.opacity(0.5)).frame(height: 1)
                            .padding(.leading, Theme.Space.m)
                    }
                }
            }
            .background(Theme.surface, in: RoundedRectangle(cornerRadius: Theme.Radius.plate, style: .continuous))
        }
    }

    private func row(_ kind: GameKind) -> some View {
        let reason = kind.unavailableReason(cardCount: cardCount)
        return Button { onPick(kind) } label: {
            HStack(spacing: Theme.Space.m) {
                GameGlyph(kind: kind)
                    .frame(width: 36, height: 36)
                VStack(alignment: .leading, spacing: 2) {
                    Text(kind.title)
                        .font(.dbBodyStrong)
                        .foregroundStyle(Theme.textPrimary)
                    Text(reason ?? kind.blurb)
                        .font(.dbCaption)
                        .foregroundStyle(Theme.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: Theme.Space.xs)
                IconView(icon: .back, size: 14, color: Theme.textSecondary)
                    .rotationEffect(.degrees(180))
            }
            .padding(.horizontal, Theme.Space.m)
            .padding(.vertical, Theme.Space.s)
            .frame(minHeight: 60)
            .contentShape(Rectangle())
            .opacity(reason == nil ? 1 : 0.45)
        }
        .buttonStyle(.plain)
        .disabled(reason != nil)
        .accessibilityLabel(kind.title)
        .accessibilityValue(reason ?? kind.blurb)
    }
}

/// A small drawn mark per game, in the line-icon stroke.
struct GameGlyph: View {
    let kind: GameKind

    var body: some View {
        Canvas { ctx, size in
            let s = min(size.width, size.height)
            let lw = max(1.5, s / 18)
            let stroke = StrokeStyle(lineWidth: lw, lineCap: .square, lineJoin: .miter)
            let c = GraphicsContext.Shading.color(Theme.verdigris)
            func rect(_ x: Double, _ y: Double, _ w: Double, _ h: Double) -> Path {
                Path(CGRect(x: x * s, y: y * s, width: w * s, height: h * s))
            }
            switch kind {
            case .rapidFire:
                ctx.stroke(rect(0.22, 0.18, 0.6, 0.44), with: c, style: stroke)
                ctx.stroke(rect(0.12, 0.34, 0.6, 0.44), with: c, style: stroke)
            case .trueFalse:
                var p = Path()
                p.move(to: CGPoint(x: 0.1 * s, y: 0.52 * s)); p.addLine(to: CGPoint(x: 0.24 * s, y: 0.66 * s))
                p.addLine(to: CGPoint(x: 0.44 * s, y: 0.36 * s))
                p.move(to: CGPoint(x: 0.58 * s, y: 0.36 * s)); p.addLine(to: CGPoint(x: 0.88 * s, y: 0.66 * s))
                p.move(to: CGPoint(x: 0.88 * s, y: 0.36 * s)); p.addLine(to: CGPoint(x: 0.58 * s, y: 0.66 * s))
                ctx.stroke(p, with: c, style: stroke)
            case .match:
                for y in [0.18, 0.56] {
                    ctx.stroke(rect(0.08, y, 0.32, 0.26), with: c, style: stroke)
                    ctx.stroke(rect(0.6, y, 0.32, 0.26), with: c, style: stroke)
                }
                var p = Path()
                p.move(to: CGPoint(x: 0.4 * s, y: 0.31 * s)); p.addLine(to: CGPoint(x: 0.6 * s, y: 0.69 * s))
                ctx.stroke(p, with: c, style: stroke)
            case .lockPick:
                ctx.stroke(Path(ellipseIn: CGRect(x: 0.12 * s, y: 0.12 * s, width: 0.76 * s, height: 0.76 * s)), with: c, style: stroke)
                var p = Path()
                p.move(to: CGPoint(x: 0.5 * s, y: 0.5 * s)); p.addLine(to: CGPoint(x: 0.78 * s, y: 0.3 * s))
                ctx.stroke(p, with: c, style: stroke)
                ctx.fill(rect(0.46, 0.06, 0.08, 0.14), with: c)
            case .combination:
                for i in 0..<6 {
                    let a = Double(i) / 6 * 2 * .pi - .pi / 2
                    let r = 0.34 * s
                    let pt = CGPoint(x: 0.5 * s + cos(a) * r, y: 0.5 * s + sin(a) * r)
                    let d = 0.12 * s
                    let path = Path(ellipseIn: CGRect(x: pt.x - d / 2, y: pt.y - d / 2, width: d, height: d))
                    if i == 0 || i == 2 { ctx.fill(path, with: c) } else { ctx.stroke(path, with: c, lineWidth: lw * 0.8) }
                }
            case .ledger:
                var p = Path()
                for y in [0.3, 0.5, 0.7] {
                    p.move(to: CGPoint(x: 0.14 * s, y: y * s)); p.addLine(to: CGPoint(x: 0.86 * s, y: y * s))
                }
                p.move(to: CGPoint(x: 0.62 * s, y: 0.16 * s)); p.addLine(to: CGPoint(x: 0.62 * s, y: 0.84 * s))
                ctx.stroke(p, with: c, style: stroke)
            }
        }
        .accessibilityHidden(true)
    }
}

// MARK: - Frame

/// Every game sits in the same frame: title, score, and a 30-second flap clock.
private struct GameFrame: View {
    let kind: GameKind
    let cards: [Card]
    var onEnd: (Int) -> Void

    @State private var score = 0
    @State private var endsAt = Date.now.addingTimeInterval(TimeInterval(BreakRules.breakSeconds))
    @State private var ended = false

    var body: some View {
        VStack(spacing: Theme.Space.m) {
            HStack(alignment: .center) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(kind.title)
                        .font(.dbHeading)
                        .foregroundStyle(Theme.textPrimary)
                        .accessibilityAddTraits(.isHeader)
                    HStack(spacing: Theme.Space.xxs) {
                        Text("Score").dbLabelStyle().foregroundStyle(Theme.textSecondary)
                        Text("\(score)")
                            .font(.dbMonoStrong)
                            .foregroundStyle(Theme.verdigris)
                            .contentTransition(.numericText())
                            .animation(.easeOut(duration: 0.15), value: score)
                    }
                    .accessibilityElement(children: .combine)
                }
                Spacer()
                TimelineView(.periodic(from: .now, by: 0.25)) { ctx in
                    let left = max(0, Int(endsAt.timeIntervalSince(ctx.date).rounded(.up)))
                    SplitFlapDisplay(
                        text: CountdownFormat.flapString(seconds: left),
                        cellHeight: 40,
                        accessibilityText: "\(left) seconds left"
                    )
                    .onChange(of: left) { _, l in if l == 0 { finish() } }
                }
            }

            Group {
                switch kind {
                case .rapidFire: RapidFireGame(cards: cards, score: $score)
                case .trueFalse: TrueFalseGame(cards: cards, score: $score)
                case .match: MatchGame(cards: cards, score: $score)
                case .lockPick: LockPickGame(score: $score)
                case .combination: CombinationGame(score: $score)
                case .ledger: LedgerGame(score: $score)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .allowsHitTesting(!ended)
        }
    }

    private func finish() {
        guard !ended else { return }
        ended = true
        Haptics.shared.clunk()
        Sound.shared.play(.boltClunk, volume: 0.6)
        onEnd(score)
    }
}

// MARK: - Result

/// The score ticks up like an odometer, then back into the vault.
private struct BreakResult: View {
    let kind: GameKind
    let score: Int
    var onDone: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var shown = 0

    var body: some View {
        VStack(spacing: Theme.Space.m) {
            Spacer(minLength: Theme.Space.l)
            Text("Break over")
                .dbLabelStyle()
                .foregroundStyle(Theme.textSecondary)
            Text("\(shown)")
                .font(.dbCounter(size: 96))
                .foregroundStyle(Theme.verdigris)
                .contentTransition(.numericText(value: Double(shown)))
                .monospacedDigit()
                .accessibilityLabel(BreakScore.summary(kind: kind, score: score))
            Text(BreakScore.summary(kind: kind, score: score))
                .font(.dbFillIn)
                .foregroundStyle(Theme.textPrimary)
                .accessibilityHidden(true)
            Text(kind.usesCards ? "Missed cards will come back sooner." : "Brain rested. Back to the books.")
                .font(.dbCallout)
                .foregroundStyle(Theme.textSecondary)
            Spacer(minLength: Theme.Space.l)
            Button("Back in the vault", action: onDone)
                .buttonStyle(.plate)
        }
        .task {
            guard score > 0 else { return }
            if reduceMotion { shown = score; return }
            // Odometer: quick at first, settling on the final digit.
            let steps = min(score, 12)
            for i in 1...steps {
                try? await Task.sleep(for: .milliseconds(40 + i * 8))
                withAnimation(.easeOut(duration: 0.12)) { shown = score * i / steps }
                Haptics.shared.flapTick()
            }
        }
    }
}
