import SwiftData
import SwiftUI

/// The Card Catalog: each course as the five Leitner boxes its cards move
/// through. Tap a box to list its cards; tap a card to edit it.
struct CatalogView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Query(sort: \Course.createdAt) private var courses: [Course]
    @AppStorage("catalog.course") private var courseID = ""

    @State private var box = 1
    @State private var editing: Card?
    @State private var addingCard = false
    @State private var pasting = false
    @State private var addingCourse = false
    @State private var renaming = false
    @State private var renameText = ""
    @State private var confirmDelete = false

    private var course: Course? {
        courses.first { $0.id.uuidString == courseID } ?? courses.first
    }

    private var cards: [Card] { course?.deck?.cards ?? [] }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Theme.Space.l) {
                Text("Card Catalog")
                    .font(.dbTitle)
                    .foregroundStyle(Theme.textPrimary)
                    .accessibilityAddTraits(.isHeader)

                if courses.isEmpty {
                    emptyCatalog
                } else {
                    CourseSwitcher(courses: courses, selected: course) { c in
                        courseID = c.id.uuidString
                        Haptics.shared.flapTick()
                    }
                    BoxWells(cards: cards, selected: box) { b in
                        withAnimation(reduceMotion ? nil : .easeOut(duration: 0.2)) { box = b }
                        Haptics.shared.flapTick()
                    }
                    boxList
                        .id("\(course?.id.uuidString ?? "")-\(box)")
                        .transition(.opacity)
                }
            }
            .padding(.horizontal, Theme.Space.l)
            .padding(.top, Theme.Space.s)
            .padding(.bottom, Theme.Space.l)
        }
        .scrollIndicators(.hidden)
        .background(Theme.background.ignoresSafeArea())
        .safeAreaInset(edge: .top, spacing: 0) {
            ScreenHeader(title: "") {
                if course != nil {
                    Menu {
                        Button("Rename course") {
                            renameText = course?.name ?? ""
                            renaming = true
                        }
                        Button("Delete course", role: .destructive) { confirmDelete = true }
                    } label: {
                        IconView(icon: .more, size: 22)
                            .frame(width: 44, height: 44)
                            .contentShape(Rectangle())
                    }
                    .accessibilityLabel("Course options")
                }
                Button { addingCourse = true } label: {
                    IconView(icon: .plus, size: 22)
                        .frame(width: 44, height: 44)
                        .contentShape(Rectangle())
                }
                .accessibilityLabel("New course")
            }
        }
        .safeAreaInset(edge: .bottom, spacing: 0) { actions }
        .toolbar(.hidden, for: .navigationBar)
        .sheet(isPresented: $addingCourse) {
            NewCourseSheet(existing: courses) { courseID = $0.id.uuidString }
        }
        .sheet(isPresented: $addingCard) {
            if let course { CardEditorSheet(card: nil, course: course) }
        }
        .sheet(item: $editing) { card in
            if let course { CardEditorSheet(card: card, course: course) }
        }
        .sheet(isPresented: $pasting) {
            if let course { PasteListSheet(course: course) }
        }
        .alert("Rename course", isPresented: $renaming) {
            TextField("Course name", text: $renameText)
            Button("Cancel", role: .cancel) {}
            Button("Rename") {
                if let n = Course.cleanName(renameText) {
                    course?.name = n
                    course?.deck?.name = n
                    try? context.save()
                }
            }
        }
        .confirmationDialog(deleteTitle, isPresented: $confirmDelete, titleVisibility: .visible) {
            Button("Delete course and cards", role: .destructive, action: deleteCourse)
        } message: {
            Text("Past sessions stay in your history.")
        }
    }

    // MARK: - Parts

    private var deleteTitle: String {
        guard let course else { return "Delete course?" }
        let n = cards.count
        return "Delete \(course.name) and its \(n) \(n == 1 ? "card" : "cards")?"
    }

    @ViewBuilder private var actionButtons: some View {
        if course == nil {
            Button("New course") { addingCourse = true }
                .buttonStyle(.plate)
        } else {
            Button("Paste a list") { pasting = true }
                .buttonStyle(.plate(.secondary))
            Button("Add card") { addingCard = true }
                .buttonStyle(.plate)
        }
    }

    private var actions: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: Theme.Space.s) { actionButtons }
            VStack(spacing: Theme.Space.xs) { actionButtons }
        }
        .padding(.horizontal, Theme.Space.l)
        .padding(.top, Theme.Space.s)
        .padding(.bottom, Theme.Space.s)
        .background(Theme.background)
    }

    private var emptyCatalog: some View {
        VStack(alignment: .leading, spacing: Theme.Space.s) {
            Text("No courses yet.")
                .font(.dbFillIn)
                .foregroundStyle(Theme.textPrimary)
            Text("A course holds one deck of index cards. Break games quiz you on the course you're studying.")
                .font(.dbBody)
                .foregroundStyle(Theme.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    @ViewBuilder
    private var boxList: some View {
        let inBox = cards.filter { min(5, max(1, $0.box)) == box }
            .sorted { $0.front.localizedCaseInsensitiveCompare($1.front) == .orderedAscending }
        PaperPanel(header: "\(Leitner.name(box: box)) · \(inBox.count)") {
            if cards.isEmpty {
                VStack(alignment: .leading, spacing: Theme.Space.xs) {
                    Text("No cards yet. Add one, or paste a list like this:")
                        .font(.dbCallout)
                        .foregroundStyle(Theme.ink)
                    Text("Mitosis :: Cell division")
                        .font(.dbMono)
                        .foregroundStyle(Theme.verdigrisDeep)
                }
                .padding(.vertical, Theme.Space.s)
            } else if inBox.isEmpty {
                Text(emptyBoxLine)
                    .font(.dbCallout)
                    .foregroundStyle(Theme.inkSecondary)
                    .padding(.vertical, Theme.Space.s)
                    .fixedSize(horizontal: false, vertical: true)
            } else {
                VStack(spacing: 0) {
                    ForEach(inBox) { card in
                        Button { editing = card } label: { CardRow(card: card) }
                            .buttonStyle(.plain)
                        if card.id != inBox.last?.id {
                            Rectangle().fill(Theme.cardLine.opacity(0.6)).frame(height: 1)
                        }
                    }
                }
            }
        }
    }

    private var emptyBoxLine: String {
        switch box {
        case 1: "Nothing new. New cards and missed ones land here."
        case 5: "Nothing known yet. Cards you keep getting right end up here."
        default: "Empty. Cards move up a box each time you get them right in a break."
        }
    }

    private func deleteCourse() {
        guard let course else { return }
        context.delete(course)
        try? context.save()
        courseID = ""
        box = 1
    }
}

// MARK: - Course switcher

/// Courses as a segmented track; scrolls sideways past three.
private struct CourseSwitcher: View {
    let courses: [Course]
    let selected: Course?
    var onPick: (Course) -> Void

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView(.horizontal) {
                HStack(spacing: 2) {
                    ForEach(courses) { c in
                        let on = c.id == selected?.id
                        Button { onPick(c) } label: {
                            Text(c.name)
                                .font(.dbBodyStrong)
                                .lineLimit(1)
                                .foregroundStyle(on ? Theme.onAccent : Theme.textSecondary)
                                .padding(.horizontal, Theme.Space.m)
                                .frame(minHeight: 40)
                                .background(on ? Theme.verdigris : .clear,
                                            in: RoundedRectangle(cornerRadius: Theme.Radius.plate - 1, style: .continuous))
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .id(c.id)
                        .accessibilityAddTraits(on ? .isSelected : [])
                    }
                }
                .padding(2)
            }
            .scrollIndicators(.hidden)
            .background(Theme.surface, in: RoundedRectangle(cornerRadius: Theme.Radius.plate + 1, style: .continuous))
            .onAppear { if let id = selected?.id { proxy.scrollTo(id, anchor: .center) } }
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Courses")
    }
}

// MARK: - Box wells

/// Five pit-black wells holding a paper edge per card.
private struct BoxWells: View {
    let cards: [Card]
    let selected: Int
    var onPick: (Int) -> Void

    static let maxStrips = 16

    var body: some View {
        HStack(alignment: .bottom, spacing: Theme.Space.xs) {
            ForEach(Leitner.boxes, id: \.self) { b in
                let n = cards.filter { min(5, max(1, $0.box)) == b }.count
                Button { onPick(b) } label: { well(box: b, count: n) }
                    .buttonStyle(.plain)
                    .accessibilityLabel("\(Leitner.name(box: b)), \(n) \(n == 1 ? "card" : "cards")")
                    .accessibilityAddTraits(b == selected ? .isSelected : [])
            }
        }
    }

    private func well(box b: Int, count n: Int) -> some View {
        let on = b == selected
        return VStack(spacing: Theme.Space.xs) {
            VStack(spacing: 3) {
                Spacer(minLength: 0)
                ForEach(0..<min(n, Self.maxStrips), id: \.self) { _ in
                    Rectangle()
                        .fill(Theme.paper)
                        .frame(height: 6)
                        .shadow(color: .black.opacity(0.5), radius: 0, y: 1)
                }
            }
            .padding(.horizontal, 6)
            .padding(.vertical, 6)
            .offset(y: on ? -4 : 0)
            .frame(maxWidth: .infinity)
            .frame(height: 150)
            .background(
                RoundedRectangle(cornerRadius: 4, style: .continuous)
                    .fill(Theme.recess)
                    .overlay(alignment: .top) {
                        Rectangle().fill(Theme.recessWall).frame(height: 8)
                            .clipShape(UnevenRoundedRectangle(topLeadingRadius: 4, topTrailingRadius: 4))
                    }
            )
            .overlay(
                RoundedRectangle(cornerRadius: 4, style: .continuous)
                    .strokeBorder(on ? Theme.verdigris : .clear, lineWidth: 2)
            )
            .clipShape(RoundedRectangle(cornerRadius: 4, style: .continuous))

            Text("\(n)")
                .font(.dbMonoStrong)
                .foregroundStyle(on ? Theme.verdigris : Theme.textPrimary)
                .contentTransition(.numericText())
            Text(Leitner.name(box: b))
                .font(.dbLabel)
                .textCase(.uppercase)
                .tracking(0.8)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .minimumScaleFactor(0.7)
                .foregroundStyle(on ? Theme.verdigris : Theme.textSecondary)
        }
        .contentShape(Rectangle())
    }
}

// MARK: - Rows and paper

private struct CardRow: View {
    let card: Card

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: Theme.Space.s) {
            VStack(alignment: .leading, spacing: 2) {
                Text(card.front)
                    .font(.dbBodyStrong)
                    .foregroundStyle(Theme.ink)
                    .multilineTextAlignment(.leading)
                Text(card.back)
                    .font(.dbCallout)
                    .foregroundStyle(Theme.inkSecondary)
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)
            }
            Spacer(minLength: Theme.Space.xs)
            IconView(icon: .back, size: 14, color: Theme.inkSecondary)
                .rotationEffect(.degrees(180))
        }
        .padding(.vertical, Theme.Space.s)
        .frame(minHeight: 44)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
        .accessibilityHint("Edit card")
    }
}

/// A paper panel: label, red header rule, content. The user's words live here.
struct PaperPanel<Content: View>: View {
    var header: String
    var seed: Int = 211
    @ViewBuilder var content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(header)
                .dbLabelStyle()
                .foregroundStyle(Theme.inkSecondary)
                .padding(.top, Theme.Space.s)
                .padding(.bottom, Theme.Space.xs)
                .accessibilityAddTraits(.isHeader)
            Rectangle().fill(Theme.cardHeaderRule).frame(height: 1)
            content
        }
        .padding(.horizontal, Theme.Space.m)
        .padding(.bottom, Theme.Space.xs)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(ZStack { Theme.paper; PaperGrain(seed: seed) })
        .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.tight))
        .shadow(color: .black.opacity(0.35), radius: 1, y: 1)
        .shadow(color: Theme.Light.cast, radius: Theme.Light.castRadius, y: Theme.Light.castY)
    }
}
