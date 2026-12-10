import SwiftUI

/// Cards in Leitner order, refilled when used up.
@MainActor
private struct CardQueue {
    let cards: [Card]
    private var queue: [Card] = []
    private var rng = SystemRandomNumberGenerator()

    init(cards: [Card]) { self.cards = cards }

    mutating func next(avoiding last: Card? = nil) -> Card? {
        if queue.isEmpty {
            let ids = Leitner.pick(cards.count, from: cards.map { (id: $0.id, box: $0.box) }, using: &rng)
            queue = ids.compactMap { id in cards.first { $0.id == id } }
            if queue.count > 1, queue.first?.id == last?.id { queue.swapAt(0, 1) }
        }
        return queue.isEmpty ? nil : queue.removeFirst()
    }

    mutating func deal(_ n: Int) -> [Card] {
        let ids = Leitner.pick(n, from: cards.map { (id: $0.id, box: $0.box) }, using: &rng)
        return ids.compactMap { id in cards.first { $0.id == id } }
    }
}

/// An index card face for the games.
private struct GameCard<Content: View>: View {
    var header: String
    var tint: Color? = nil
    @ViewBuilder var content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(header).dbLabelStyle().foregroundStyle(Theme.inkSecondary)
                .padding(.top, Theme.Space.s).padding(.bottom, Theme.Space.xs)
            Rectangle().fill(Theme.cardHeaderRule).frame(height: 1)
            content
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .padding(.horizontal, Theme.Space.m)
        .frame(maxWidth: .infinity, minHeight: 200, maxHeight: 260)
        .background(ZStack { Theme.paper; PaperGrain(seed: 404) })
        .overlay(
            RoundedRectangle(cornerRadius: Theme.Radius.tight)
                .strokeBorder(tint ?? .clear, lineWidth: 3)
        )
        .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.tight))
        .shadow(color: .black.opacity(0.35), radius: 1, y: 1)
        .shadow(color: Theme.Light.cast, radius: Theme.Light.castRadius, y: Theme.Light.castY)
    }
}

// MARK: - Rapid Fire

struct RapidFireGame: View {
    let cards: [Card]
    @Binding var score: Int

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var queue: CardQueue
    @State private var card: Card?
    @State private var flipped = false
    @State private var drag: CGFloat = 0

    init(cards: [Card], score: Binding<Int>) {
        self.cards = cards
        _score = score
        var q = CardQueue(cards: cards)
        _card = State(initialValue: q.next())
        _queue = State(initialValue: q)
    }

    var body: some View {
        VStack(spacing: Theme.Space.l) {
            Spacer(minLength: 0)
            if let card {
                GameCard(header: flipped ? "Back" : "Front") {
                    Text(flipped ? card.back : card.front)
                        .font(flipped ? .dbFillIn : .dbTitle)
                        .foregroundStyle(Theme.ink)
                        .multilineTextAlignment(.center)
                        .minimumScaleFactor(0.5)
                        .padding(Theme.Space.s)
                }
                .rotation3DEffect(.degrees(flipped && !reduceMotion ? 360 : 0), axis: (0, 1, 0))
                .rotationEffect(.degrees(Double(drag) / 25))
                .offset(x: drag)
                .onTapGesture { flip() }
                .gesture(DragGesture(minimumDistance: 20)
                    .onChanged { if flipped { drag = $0.translation.width } }
                    .onEnded { v in
                        guard flipped else { return }
                        if v.translation.width > 100 { answer(true) }
                        else if v.translation.width < -100 { answer(false) }
                        else { withAnimation(.spring(duration: 0.3)) { drag = 0 } }
                    })
                .accessibilityElement(children: .combine)
                .accessibilityAddTraits(.isButton)
                .accessibilityHint(flipped ? "Swipe right if you knew it, left if not." : "Tap to flip")
                .accessibilityAction(named: "Flip") { flip() }
            }
            Text(flipped ? "Swipe right: knew it. Left: didn't." : "Tap the card to flip it.")
                .font(.dbCaption)
                .foregroundStyle(Theme.textSecondary)
            Spacer(minLength: 0)
            HStack(spacing: Theme.Space.s) {
                Button("Didn't") { answer(false) }
                    .buttonStyle(.plate(.secondary))
                Button("Knew it") { answer(true) }
                    .buttonStyle(.plate)
            }
            .disabled(!flipped)
        }
    }

    private func flip() {
        guard !flipped else { return }
        withAnimation(reduceMotion ? .easeOut(duration: 0.15) : .spring(duration: 0.45, bounce: 0.1)) { flipped = true }
        Haptics.shared.flapTick()
    }

    private func answer(_ knew: Bool) {
        guard flipped, let current = card else { return }
        current.record(knew: knew)
        if knew { score += 1; Haptics.shared.press() } else { Haptics.shared.flapTick() }
        let out: CGFloat = knew ? 500 : -500
        withAnimation(.easeIn(duration: reduceMotion ? 0.01 : 0.18)) { drag = out } completion: {
            var q = queue
            card = q.next(avoiding: current)
            queue = q
            flipped = false
            drag = 0
        }
    }
}

// MARK: - True or False

struct TrueFalseGame: View {
    let cards: [Card]
    @Binding var score: Int

    @State private var queue: CardQueue
    @State private var card: Card?
    @State private var round: TrueFalseRules.Round?
    @State private var streak = 0
    @State private var flash: Bool?
    @State private var rng = SystemRandomNumberGenerator()

    init(cards: [Card], score: Binding<Int>) {
        self.cards = cards
        _score = score
        _queue = State(initialValue: CardQueue(cards: cards))
    }

    var body: some View {
        VStack(spacing: Theme.Space.l) {
            Spacer(minLength: 0)
            if let card, let round {
                GameCard(header: "True or false?", tint: flash.map { $0 ? Theme.unlocked : Theme.locked }) {
                    VStack(spacing: Theme.Space.s) {
                        Text(card.front)
                            .font(.dbTitle)
                            .foregroundStyle(Theme.ink)
                            .multilineTextAlignment(.center)
                            .minimumScaleFactor(0.5)
                        Text("means").dbLabelStyle().foregroundStyle(Theme.inkSecondary)
                        Text(round.shownBack)
                            .font(.dbFillIn)
                            .foregroundStyle(Theme.ink)
                            .multilineTextAlignment(.center)
                            .minimumScaleFactor(0.6)
                    }
                    .padding(Theme.Space.s)
                }
                .accessibilityElement(children: .combine)
            }
            HStack(spacing: Theme.Space.xs) {
                Text("Streak").dbLabelStyle().foregroundStyle(Theme.textSecondary)
                Text("\(streak)").font(.dbMonoStrong).foregroundStyle(Theme.textPrimary)
                Text("×\(TrueFalseRules.multiplier(streak: streak))")
                    .font(.dbMonoStrong)
                    .foregroundStyle(Theme.verdigris)
                    .contentTransition(.numericText())
            }
            .accessibilityElement(children: .combine)
            Spacer(minLength: 0)
            HStack(spacing: Theme.Space.s) {
                Button("False") { answer(false) }.buttonStyle(.plate(.secondary))
                Button("True") { answer(true) }.buttonStyle(.plate)
            }
        }
        .onAppear(perform: next)
    }

    private func next() {
        var q = queue
        card = q.next(avoiding: card)
        queue = q
        guard let card, let i = cards.firstIndex(where: { $0.id == card.id }) else { return }
        round = TrueFalseRules.round(cardIndex: i, backs: cards.map(\.back), using: &rng)
    }

    private func answer(_ said: Bool) {
        guard let round, let card, flash == nil else { return }
        let right = said == round.isTrue
        card.record(knew: right)
        if right {
            score += TrueFalseRules.multiplier(streak: streak)
            streak += 1
            Haptics.shared.press()
        } else {
            streak = 0
            Haptics.shared.unclunk()
        }
        withAnimation(.easeOut(duration: 0.1)) { flash = right }
        Task {
            try? await Task.sleep(for: .milliseconds(right ? 220 : 450))
            flash = nil
            next()
        }
    }
}

// MARK: - Match

struct MatchGame: View {
    let cards: [Card]
    @Binding var score: Int

    @State private var queue: CardQueue
    @State private var board: [Card] = []
    @State private var backOrder: [Int] = []
    @State private var matched: Set<UUID> = []
    @State private var missed: Set<UUID> = []
    @State private var pickedFront: UUID?
    @State private var wrong: (UUID, Int)?
    @State private var rng = SystemRandomNumberGenerator()

    init(cards: [Card], score: Binding<Int>) {
        self.cards = cards
        _score = score
        _queue = State(initialValue: CardQueue(cards: cards))
    }

    var body: some View {
        VStack(spacing: Theme.Space.m) {
            Text(pickedFront == nil ? "Tap a front, then its back." : "Now its back.")
                .font(.dbCaption)
                .foregroundStyle(Theme.textSecondary)
            HStack(alignment: .top, spacing: Theme.Space.s) {
                VStack(spacing: Theme.Space.s) {
                    ForEach(board) { c in
                        chip(c.front, strong: true, done: matched.contains(c.id),
                             selected: pickedFront == c.id, shake: wrong?.0 == c.id) {
                            pickedFront = c.id
                            Haptics.shared.flapTick()
                        }
                    }
                }
                VStack(spacing: Theme.Space.s) {
                    ForEach(Array(backOrder.enumerated()), id: \.offset) { slot, i in
                        if i < board.count {
                            let c = board[i]
                            chip(c.back, strong: false, done: matched.contains(c.id),
                                 selected: false, shake: wrong?.1 == slot) { pickBack(slot: slot, card: c) }
                        }
                    }
                }
            }
            Spacer(minLength: 0)
        }
        .onAppear(perform: deal)
    }

    private func chip(_ text: String, strong: Bool, done: Bool, selected: Bool, shake: Bool,
                      action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(text)
                .font(strong ? .dbBodyStrong : .dbCallout)
                .foregroundStyle(Theme.ink)
                .multilineTextAlignment(.leading)
                .minimumScaleFactor(0.6)
                .lineLimit(3)
                .frame(maxWidth: .infinity, minHeight: 64, alignment: .leading)
                .padding(.horizontal, Theme.Space.s)
                .background(
                    RoundedRectangle(cornerRadius: Theme.Radius.tight)
                        .fill(Theme.paper)
                        .shadow(color: .black.opacity(0.4), radius: 4, y: 3)
                )
                .overlay(RoundedRectangle(cornerRadius: Theme.Radius.tight)
                    .strokeBorder(selected ? Theme.verdigrisDeep : (shake ? Theme.locked : .clear), lineWidth: 3))
                .offset(x: shake ? 6 : 0)
                .opacity(done ? 0.18 : 1)
        }
        .buttonStyle(.plain)
        .disabled(done)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    private func deal() {
        var q = queue
        board = q.deal(MatchRules.pairs)
        queue = q
        backOrder = MatchRules.shuffledBacks(count: board.count, using: &rng)
        matched = []
        missed = []
        pickedFront = nil
    }

    private func pickBack(slot: Int, card: Card) {
        guard let f = pickedFront, let front = board.first(where: { $0.id == f }) else { return }
        if front.id == card.id {
            front.record(knew: !missed.contains(front.id))
            withAnimation(.easeOut(duration: 0.2)) { _ = matched.insert(front.id) }
            score += 1
            pickedFront = nil
            Haptics.shared.press()
            if matched.count == board.count {
                Task {
                    try? await Task.sleep(for: .milliseconds(250))
                    withAnimation(.easeOut(duration: 0.2)) { deal() }
                }
            }
        } else {
            missed.insert(front.id)
            Haptics.shared.unclunk()
            withAnimation(.spring(duration: 0.12, bounce: 0.8)) { wrong = (front.id, slot) }
            Task {
                try? await Task.sleep(for: .milliseconds(300))
                withAnimation(.easeOut(duration: 0.1)) { wrong = nil }
            }
        }
    }
}
