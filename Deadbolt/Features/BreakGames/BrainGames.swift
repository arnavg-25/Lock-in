import SwiftUI

// MARK: - Lock Pick

/// A pointer sweeps the dial; stop it inside the verdigris notch.
struct LockPickGame: View {
    @Binding var score: Int

    @State private var level = 0
    @State private var notch = 180.0
    @State private var base = 0.0
    @State private var startedAt = Date.now
    @State private var missFlash = false
    @State private var rng = SystemRandomNumberGenerator()

    private func angle(at date: Date) -> Double {
        (base + LockPickRules.speed(level: level) * date.timeIntervalSince(startedAt))
            .truncatingRemainder(dividingBy: 360)
    }

    var body: some View {
        VStack(spacing: Theme.Space.l) {
            Spacer(minLength: 0)
            TimelineView(.animation) { ctx in
                Dial(pointer: angle(at: ctx.date), notch: notch,
                     tolerance: LockPickRules.tolerance(level: level), miss: missFlash)
            }
            .frame(maxWidth: 280, maxHeight: 280)
            .contentShape(Circle())
            .onTapGesture(perform: pick)
            .accessibilityElement()
            .accessibilityLabel("Lock dial")
            .accessibilityHint("Tap Pick when the pointer is in the notch.")
            Text("Level \(level + 1)")
                .font(.dbMono)
                .foregroundStyle(Theme.textSecondary)
            Spacer(minLength: 0)
            Button("Pick", action: pick)
                .buttonStyle(.plate)
        }
    }

    private func pick() {
        let now = Date.now
        let a = angle(at: now)
        if LockPickRules.isHit(pointer: a, notch: notch, level: level) {
            score += 1
            level += 1
            notch = LockPickRules.nextNotch(after: a, using: &rng)
            Haptics.shared.clunk()
            Sound.shared.play(.flapTick)
        } else {
            level = max(0, level - 1)
            Haptics.shared.unclunk()
            withAnimation(.easeOut(duration: 0.1)) { missFlash = true }
            Task {
                try? await Task.sleep(for: .milliseconds(250))
                withAnimation(.easeOut(duration: 0.2)) { missFlash = false }
            }
        }
        base = a
        startedAt = now
    }
}

private struct Dial: View {
    let pointer: Double
    let notch: Double
    let tolerance: Double
    let miss: Bool

    var body: some View {
        Canvas { ctx, size in
            let s = min(size.width, size.height)
            let c = CGPoint(x: size.width / 2, y: size.height / 2)
            let R = s / 2 - 4
            ctx.fill(Path(ellipseIn: CGRect(x: c.x - R, y: c.y - R, width: 2 * R, height: 2 * R)), with: .color(Theme.recess))
            let face = R * 0.86
            ctx.fill(Path(ellipseIn: CGRect(x: c.x - face, y: c.y - face, width: 2 * face, height: 2 * face)), with: .color(Theme.surface))
            // Ticks.
            for i in 0..<60 {
                let a = Double(i) / 60 * 2 * .pi
                var p = Path()
                let r1 = face * (i % 5 == 0 ? 0.84 : 0.9)
                p.move(to: CGPoint(x: c.x + cos(a) * r1, y: c.y + sin(a) * r1))
                p.addLine(to: CGPoint(x: c.x + cos(a) * face * 0.96, y: c.y + sin(a) * face * 0.96))
                ctx.stroke(p, with: .color(Theme.borderStrong.opacity(0.5)), lineWidth: i % 5 == 0 ? 2 : 1)
            }
            // The notch: an arc on the rim.
            let toRad = { (d: Double) in (d - 90) * .pi / 180 }
            var arc = Path()
            arc.addArc(center: c, radius: R * 0.93, startAngle: .radians(toRad(notch - tolerance)),
                       endAngle: .radians(toRad(notch + tolerance)), clockwise: false)
            ctx.stroke(arc, with: .color(miss ? Theme.locked : Theme.verdigris), style: StrokeStyle(lineWidth: R * 0.12, lineCap: .butt))
            // The pointer.
            let a = toRad(pointer)
            var p = Path()
            p.move(to: c)
            p.addLine(to: CGPoint(x: c.x + cos(a) * R * 0.95, y: c.y + sin(a) * R * 0.95))
            ctx.stroke(p, with: .color(Theme.textPrimary), style: StrokeStyle(lineWidth: 4, lineCap: .round))
            let hub = R * 0.1
            ctx.fill(Path(ellipseIn: CGRect(x: c.x - hub, y: c.y - hub, width: 2 * hub, height: 2 * hub)), with: .color(Theme.textPrimary))
        }
    }
}

// MARK: - Combination

/// The dial plays a sequence; tap it back. Each success adds one more.
struct CombinationGame: View {
    @Binding var score: Int

    @State private var sequence: [Int] = []
    @State private var input: [Int] = []
    @State private var lit: Int?
    @State private var showing = true
    @State private var wrongFlash = false
    @State private var rng = SystemRandomNumberGenerator()

    var body: some View {
        VStack(spacing: Theme.Space.l) {
            Text(showing ? "Watch the dial…" : "Your turn: \(input.count) of \(sequence.count)")
                .font(.dbBodyStrong)
                .foregroundStyle(wrongFlash ? Theme.locked : Theme.textPrimary)
                .monospacedDigit()
            Spacer(minLength: 0)
            GeometryReader { geo in
                let s = min(geo.size.width, geo.size.height)
                let r = s * 0.36
                ZStack {
                    Circle().fill(Theme.recess).frame(width: s * 0.96, height: s * 0.96)
                    Circle().fill(Theme.surface).frame(width: s * 0.5, height: s * 0.5)
                    Text("\(sequence.count)")
                        .font(.dbCounter(size: s * 0.14))
                        .foregroundStyle(Theme.verdigris)
                        .accessibilityLabel("Sequence length \(sequence.count)")
                    ForEach(0..<CombinationRules.positions, id: \.self) { i in
                        let a = Double(i) / Double(CombinationRules.positions) * 2 * .pi - .pi / 2
                        Button { tap(i) } label: {
                            Text("\(i + 1)")
                                .font(.dbMonoStrong)
                                .foregroundStyle(lit == i ? Theme.onAccent : Theme.textPrimary)
                                .frame(width: s * 0.2, height: s * 0.2)
                                .background(Circle().fill(lit == i ? Theme.verdigris : Theme.surface))
                                .overlay(Circle().strokeBorder(Theme.borderStrong.opacity(0.4), lineWidth: 1))
                                .contentShape(Circle())
                        }
                        .buttonStyle(.plain)
                        .disabled(showing)
                        .offset(x: cos(a) * r, y: sin(a) * r)
                        .accessibilityLabel("Position \(i + 1)")
                    }
                }
                .frame(width: geo.size.width, height: geo.size.height)
            }
            .frame(maxWidth: 300, maxHeight: 300)
            Spacer(minLength: 0)
        }
        .task { await restart() }
    }

    private func restart() async {
        sequence = CombinationRules.newSequence(using: &rng)
        await play()
    }

    private func play() async {
        showing = true
        input = []
        try? await Task.sleep(for: .milliseconds(450))
        for p in sequence {
            withAnimation(.easeOut(duration: 0.08)) { lit = p }
            Haptics.shared.flapTick()
            try? await Task.sleep(for: .milliseconds(420))
            withAnimation(.easeOut(duration: 0.1)) { lit = nil }
            try? await Task.sleep(for: .milliseconds(140))
        }
        showing = false
    }

    private func tap(_ i: Int) {
        guard !showing else { return }
        input.append(i)
        withAnimation(.easeOut(duration: 0.06)) { lit = i }
        Task {
            try? await Task.sleep(for: .milliseconds(160))
            withAnimation(.easeOut(duration: 0.1)) { if lit == i { lit = nil } }
        }
        switch CombinationRules.check(input: input, against: sequence) {
        case .keepGoing:
            Haptics.shared.flapTick()
        case .complete:
            score = max(score, sequence.count)
            Haptics.shared.clunk()
            sequence = CombinationRules.extend(sequence, using: &rng)
            Task { await play() }
        case .wrong:
            Haptics.shared.unclunk()
            withAnimation(.easeOut(duration: 0.1)) { wrongFlash = true }
            Task {
                try? await Task.sleep(for: .milliseconds(500))
                wrongFlash = false
                await restart()
            }
        }
    }
}

// MARK: - Ledger

/// Quick sums with four answers. Harder ones arrive as you go.
struct LedgerGame: View {
    @Binding var score: Int

    @State private var problem: LedgerRules.Problem?
    @State private var level = 0
    @State private var feedback: (Int, Bool)?
    @State private var rng = SystemRandomNumberGenerator()

    private let columns = [GridItem(.flexible(), spacing: Theme.Space.s), GridItem(.flexible(), spacing: Theme.Space.s)]

    var body: some View {
        VStack(spacing: Theme.Space.l) {
            Spacer(minLength: 0)
            if let problem {
                Text(problem.text)
                    .font(.dbCounter(size: 56))
                    .foregroundStyle(Theme.textPrimary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)
                    .accessibilityLabel(problem.text.replacingOccurrences(of: "−", with: "minus"))
                Spacer(minLength: 0)
                LazyVGrid(columns: columns, spacing: Theme.Space.s) {
                    ForEach(problem.options, id: \.self) { v in
                        Button { answer(v) } label: {
                            Text("\(v)").font(.dbMonoStrong)
                        }
                        .buttonStyle(.plate(kind(for: v)))
                    }
                }
            }
        }
        .onAppear { next() }
    }

    private func kind(for v: Int) -> PlateButtonStyle.Kind {
        guard let (picked, _) = feedback, let problem else { return .secondary }
        if v == problem.answer { return .primary }
        return v == picked ? .danger : .secondary
    }

    private func next() {
        problem = LedgerRules.problem(level: level, using: &rng)
        feedback = nil
    }

    private func answer(_ v: Int) {
        guard let problem, feedback == nil else { return }
        let right = v == problem.answer
        if right {
            score += 1
            level = score / 3
            Haptics.shared.press()
        } else {
            Haptics.shared.unclunk()
        }
        withAnimation(.easeOut(duration: 0.1)) { feedback = (v, right) }
        Task {
            try? await Task.sleep(for: .milliseconds(right ? 200 : 600))
            next()
        }
    }
}
