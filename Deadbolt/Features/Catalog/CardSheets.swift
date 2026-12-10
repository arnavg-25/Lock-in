import SwiftData
import SwiftUI

/// Add or edit one index card: front and back written on paper.
struct CardEditorSheet: View {
    let card: Card?
    let course: Course

    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @State private var front = ""
    @State private var back = ""
    @State private var confirmDelete = false
    @FocusState private var field: Field?

    private enum Field { case front, back }

    private var cleanFront: String { front.trimmingCharacters(in: .whitespacesAndNewlines) }
    private var cleanBack: String { back.trimmingCharacters(in: .whitespacesAndNewlines) }
    private var canSave: Bool { !cleanFront.isEmpty && !cleanBack.isEmpty }

    var body: some View {
        ScrollView {
            VStack(spacing: Theme.Space.l) {
                Text(card == nil ? "New card" : "Edit card")
                    .font(.dbHeading)
                    .foregroundStyle(Theme.textPrimary)
                    .accessibilityAddTraits(.isHeader)

                PaperPanel(header: course.name, seed: 57) {
                    VStack(alignment: .leading, spacing: Theme.Space.xs) {
                        label("Front")
                        TextField("", text: $front,
                                  prompt: Text("Term or question").foregroundStyle(Theme.inkSecondary),
                                  axis: .vertical)
                            .font(.dbFillIn)
                            .foregroundStyle(Theme.ink)
                            .tint(Theme.verdigrisDeep)
                            .focused($field, equals: .front)
                            .submitLabel(.next)
                            .onSubmit { field = .back }
                            .accessibilityLabel("Front")
                        Rectangle().fill(Theme.cardLine.opacity(0.6)).frame(height: 1)
                        label("Back")
                            .padding(.top, Theme.Space.xs)
                        TextField("", text: $back,
                                  prompt: Text("Definition or answer").foregroundStyle(Theme.inkSecondary),
                                  axis: .vertical)
                            .font(.dbBody)
                            .foregroundStyle(Theme.ink)
                            .tint(Theme.verdigrisDeep)
                            .lineLimit(2...6)
                            .focused($field, equals: .back)
                            .accessibilityLabel("Back")
                        Rectangle().fill(Theme.cardLine.opacity(0.6)).frame(height: 1)
                        if let card {
                            Text("Box: \(Leitner.name(box: card.box))")
                                .font(.dbCaption)
                                .foregroundStyle(Theme.inkSecondary)
                                .padding(.top, Theme.Space.xs)
                        }
                    }
                    .padding(.vertical, Theme.Space.s)
                }

                Button(card == nil ? "File card" : "Save card", action: save)
                    .buttonStyle(.plate)
                    .disabled(!canSave)

                if card != nil {
                    Button("Delete card", role: .destructive) { confirmDelete = true }
                        .font(.dbBodyStrong)
                        .foregroundStyle(Theme.locked)
                        .frame(minHeight: 44)
                }
            }
            .padding(Theme.Space.l)
        }
        .background(Theme.background.ignoresSafeArea())
        .presentationDetents([.large])
        .presentationBackground(Theme.background)
        .confirmationDialog("Delete this card?", isPresented: $confirmDelete, titleVisibility: .visible) {
            Button("Delete card", role: .destructive) {
                if let card { context.delete(card); try? context.save() }
                dismiss()
            }
        }
        .onAppear {
            front = card?.front ?? ""
            back = card?.back ?? ""
            if card == nil { field = .front }
        }
    }

    private func label(_ text: String) -> some View {
        Text(text).dbLabelStyle().foregroundStyle(Theme.inkSecondary)
    }

    private func save() {
        guard canSave else { return }
        let f = String(cleanFront.prefix(CardImport.maxLength))
        let b = String(cleanBack.prefix(CardImport.maxLength))
        if let card {
            card.front = f
            card.back = b
        } else {
            let deck = course.ensureDeck(in: context)
            context.insert(Card(front: f, back: b, deck: deck))
        }
        try? context.save()
        Haptics.shared.press()
        if card == nil {
            // Keep going: clear for the next card.
            front = ""
            back = ""
            field = .front
        } else {
            dismiss()
        }
    }
}

/// Paste many cards at once, one per line: `term :: definition`.
struct PasteListSheet: View {
    let course: Course

    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @State private var text = ""
    @FocusState private var focused: Bool

    private var result: CardImport.Result {
        CardImport.parse(text, existingFronts: course.deck?.cards.map(\.front) ?? [])
    }

    var body: some View {
        let r = result
        VStack(spacing: Theme.Space.m) {
            Text("Paste a list")
                .font(.dbHeading)
                .foregroundStyle(Theme.textPrimary)
                .accessibilityAddTraits(.isHeader)

            Text("One card per line: term :: definition. A tab works too, so two columns from a spreadsheet paste straight in.")
                .font(.dbCallout)
                .foregroundStyle(Theme.textSecondary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)

            ZStack(alignment: .topLeading) {
                TextEditor(text: $text)
                    .font(.dbMono)
                    .foregroundStyle(Theme.ink)
                    .tint(Theme.verdigrisDeep)
                    .scrollContentBackground(.hidden)
                    .focused($focused)
                    .accessibilityLabel("Cards to import")
                if text.isEmpty {
                    Text("Mitosis :: Cell division\nATP :: The cell's energy currency")
                        .font(.dbMono)
                        .foregroundStyle(Theme.inkSecondary)
                        .padding(.top, 8)
                        .padding(.leading, 5)
                        .allowsHitTesting(false)
                        .accessibilityHidden(true)
                }
            }
            .padding(Theme.Space.s)
            .frame(maxHeight: .infinity)
            .background(ZStack { Theme.paper; PaperGrain(seed: 88) })
            .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.tight))

            Text(summary(r))
                .font(.dbCaption)
                .foregroundStyle(Theme.textSecondary)
                .multilineTextAlignment(.center)
                .monospacedDigit()
                .frame(minHeight: 18)

            Button(r.cards.isEmpty ? "File cards" : "File \(r.cards.count) \(r.cards.count == 1 ? "card" : "cards")") {
                let deck = course.ensureDeck(in: context)
                for c in r.cards { context.insert(Card(front: c.front, back: c.back, deck: deck)) }
                try? context.save()
                Haptics.shared.clunk()
                dismiss()
            }
            .buttonStyle(.plate)
            .disabled(r.cards.isEmpty)
        }
        .padding(Theme.Space.l)
        .background(Theme.background.ignoresSafeArea())
        .presentationDetents([.large])
        .presentationBackground(Theme.background)
        .onAppear { focused = true }
    }

    private func summary(_ r: CardImport.Result) -> String {
        guard !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return " " }
        var parts = ["\(r.cards.count) ready"]
        if !r.duplicates.isEmpty { parts.append("\(r.duplicates.count) already in the deck") }
        if let first = r.rejected.first {
            parts.append("line \(first.line) has no ::" + (r.rejected.count > 1 ? " (+\(r.rejected.count - 1) more)" : ""))
        }
        return parts.joined(separator: " · ")
    }
}
