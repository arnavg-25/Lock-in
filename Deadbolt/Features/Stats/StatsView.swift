import SwiftUI
import SwiftData
import Charts

/// Your keys: the streak as a chain, the level as the master key,
/// the week in bars, achievements as key tags.
struct StatsView: View {
    @Query private var sessions: [Session]
    @Query private var games: [BreakGame]

    private var snapshot: ProgressSnapshot {
        let t = ProgressSnapshot.gameTotals(games)
        return ProgressSnapshot(records: sessions.compactMap(\.record), cardScore: t.cardScore,
                                bestMatch: t.bestMatch, now: .now)
    }

    var body: some View {
        let s = snapshot
        ScrollView {
            VStack(alignment: .leading, spacing: Theme.Space.l) {
                Text("Your keys")
                    .font(.dbTitle)
                    .foregroundStyle(Theme.textPrimary)
                    .accessibilityAddTraits(.isHeader)

                StreakChain(records: s.records, ledger: s.ledger, longest: s.longest,
                            keptToday: s.keptToday, now: s.now)
                MasterKey(level: s.level, xp: s.totals.xp)
                WeekChart(days: s.week)
                TotalsLine(totals: s.totals)
                KeyBoard(states: s.achievements)
            }
            .padding(.horizontal, Theme.Space.l)
            .padding(.top, Theme.Space.s)
            .padding(.bottom, Theme.Space.xl)
        }
        .scrollIndicators(.hidden)
        .background(Theme.background.ignoresSafeArea())
        .safeAreaInset(edge: .top, spacing: 0) { ScreenHeader(title: "") { EmptyView() } }
        .toolbar(.hidden, for: .navigationBar)
    }
}

// MARK: - Streak chain

/// The last 14 days as chain links: kept days verdigris, missed days dim,
/// today outlined until a session keeps it.
private struct StreakChain: View {
    let records: [SessionRecord]
    let ledger: StreakRules.Ledger
    let longest: Int
    let keptToday: Bool
    let now: Date

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var shown = 0

    private static let count = 14

    private var streak: Int { ledger.current }

    private var lastDays: [Date] {
        let cal = StudyDay.calendar
        let today = cal.startOfDay(for: now)
        return (0..<Self.count).reversed().compactMap { cal.date(byAdding: .day, value: -$0, to: today) }
    }

    private var kept: [Bool] {
        let days = StreakRules.days(records)
        return lastDays.map(days.contains)
    }

    private var shieldedFlags: [Bool] { lastDays.map(ledger.shielded.contains) }

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Space.s) {
            HStack(alignment: .firstTextBaseline, spacing: Theme.Space.xs) {
                Text("\(streak)")
                    .font(.dbCounter(size: 64))
                    .foregroundStyle(Theme.verdigris)
                    .monospacedDigit()
                Text("day streak")
                    .font(.dbBodyStrong)
                    .foregroundStyle(Theme.textPrimary)
            }
            GeometryReader { geo in
                let links = kept
                let shielded = shieldedFlags
                let pitch = geo.size.width / (CGFloat(Self.count) + 0.33)
                ZStack(alignment: .leading) {
                    ForEach(Array(links.enumerated()), id: \.offset) { i, on in
                        let isToday = i == Self.count - 1
                        ChainLink(on: on && i < shown,
                                  pending: isToday && !on,
                                  shielded: shielded[i] && i < shown)
                            .frame(width: pitch * 1.45, height: 22)
                            .offset(x: CGFloat(i) * pitch)
                            .zIndex(Double(i % 2))
                    }
                }
            }
            .frame(height: 24)
            .accessibilityElement()
            .accessibilityLabel("Last 14 days: \(kept.filter { $0 }.count) kept, \(shieldedFlags.filter { $0 }.count) saved by a shield")
            HStack(alignment: .firstTextBaseline, spacing: Theme.Space.xs) {
                ShieldMark(filled: ledger.shields > 0)
                    .frame(width: 14, height: 16)
                    .alignmentGuide(.firstTextBaseline) { $0[.bottom] - 2 }
                (Text(ledger.shields == 1 ? "1 streak shield" : "\(ledger.shields) streak shields")
                    .font(.dbCallout.weight(.semibold))
                    .foregroundStyle(Theme.textPrimary)
                 + Text("  ·  one per 7 days kept, covers a missed day")
                    .font(.dbCaption)
                    .foregroundStyle(Theme.textSecondary))
                    .fixedSize(horizontal: false, vertical: true)
            }
            .accessibilityElement(children: .combine)
            Text(keptToday ? "Today is in. Longest \(longest)." :
                 streak > 0 ? "Finish a session today to add a link. Longest \(longest)." :
                 "One link per day you finish a session. Longest \(longest).")
                .font(.dbCallout)
                .foregroundStyle(Theme.textSecondary)
                .monospacedDigit()
        }
        .task {
            if reduceMotion { shown = Self.count; return }
            for i in 1...Self.count {
                try? await Task.sleep(for: .milliseconds(30))
                shown = i
            }
        }
    }
}

private struct ChainLink: View {
    let on: Bool
    let pending: Bool
    var shielded = false

    var body: some View {
        Capsule()
            .strokeBorder(on ? Theme.verdigris : (shielded ? Theme.verdigrisDeep : (pending ? Theme.textSecondary : Theme.surface)),
                          style: StrokeStyle(lineWidth: 4, dash: pending ? [4, 3] : []))
            .animation(.easeOut(duration: 0.15), value: on)
    }
}

// MARK: - Master key

private struct MasterKey: View {
    let level: Level
    let xp: Int

    var body: some View {
        HStack(spacing: Theme.Space.m) {
            KeyDrawing()
                .frame(width: 64, height: 26)
            VStack(alignment: .leading, spacing: Theme.Space.xxs) {
                Text("Level \(level.number) · \(level.title)")
                    .font(.dbBodyStrong)
                    .foregroundStyle(Theme.textPrimary)
                Text("\(xp.formatted()) / \(level.next.formatted()) XP")
                    .font(.dbMono)
                    .foregroundStyle(Theme.textSecondary)
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule().fill(Theme.recess)
                        Capsule().fill(Theme.verdigris)
                            .frame(width: max(6, geo.size.width * level.progress(xp: xp)))
                    }
                }
                .frame(height: 6)
            }
        }
        .padding(Theme.Space.m)
        .background(Theme.surface, in: RoundedRectangle(cornerRadius: Theme.Radius.plate, style: .continuous))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Level \(level.number), \(level.title). \(level.toGo(xp: xp)) XP to level \(level.number + 1).")
    }
}

/// A paper key: bow, shank and bit, in the line-icon manner but filled.
private struct KeyDrawing: View {
    var body: some View {
        Canvas { ctx, size in
            let h = size.height, w = size.width
            let bow = Path(ellipseIn: CGRect(x: 2, y: 2, width: h - 4, height: h - 4))
            ctx.stroke(bow, with: .color(Theme.textPrimary), lineWidth: 4)
            var shank = Path(CGRect(x: h - 2, y: h / 2 - 2, width: w - h, height: 4))
            shank.addRect(CGRect(x: w - 12, y: h / 2, width: 4, height: h / 2 - 2))
            shank.addRect(CGRect(x: w - 4, y: h / 2, width: 4, height: h / 2 - 5))
            ctx.fill(shank, with: .color(Theme.textPrimary))
        }
        .accessibilityHidden(true)
    }
}

// MARK: - Week

private struct WeekChart: View {
    let days: [DayTotal]

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Space.s) {
            HStack(alignment: .firstTextBaseline) {
                Text("This week")
                    .font(.dbHeading)
                    .foregroundStyle(Theme.textPrimary)
                    .accessibilityAddTraits(.isHeader)
                Spacer()
                Text(StudyDay.formatTotal(minutes: days.reduce(0) { $0 + $1.minutes }))
                    .font(.dbMonoStrong)
                    .foregroundStyle(Theme.textPrimary)
            }
            Chart(days) { d in
                BarMark(x: .value("Day", d.day, unit: .day), y: .value("Minutes", d.minutes), width: .ratio(0.6))
                    .foregroundStyle(d.id == days.last?.id ? Theme.verdigris : Theme.verdigrisDeep)
                    .clipShape(UnevenRoundedRectangle(topLeadingRadius: 2, topTrailingRadius: 2))
                    .accessibilityLabel(d.day.formatted(.dateTime.weekday(.wide)))
                    .accessibilityValue("\(d.minutes) minutes")
            }
            .chartXAxis {
                AxisMarks(values: .stride(by: .day)) { _ in
                    AxisValueLabel(format: .dateTime.weekday(.narrow), centered: true)
                        .font(.dbCaption)
                        .foregroundStyle(Theme.textSecondary)
                }
            }
            .chartYAxis {
                AxisMarks(position: .trailing, values: .automatic(desiredCount: 3)) { v in
                    AxisGridLine().foregroundStyle(Theme.border.opacity(0.4))
                    AxisValueLabel {
                        if let m = v.as(Int.self) { Text("\(m)m").font(.dbCaption).foregroundStyle(Theme.textSecondary) }
                    }
                }
            }
            .environment(\.timeZone, StudyDay.timeZone)
            .frame(height: 140)
            .overlay {
                if days.allSatisfy({ $0.minutes == 0 }) {
                    Text("Nothing deposited this week yet. Each finished session adds a bar.")
                        .font(.dbCallout)
                        .foregroundStyle(Theme.textSecondary)
                        .multilineTextAlignment(.center)
                        .padding(Theme.Space.s)
                        .background(Theme.background.opacity(0.9))
                }
            }
        }
    }
}

private struct TotalsLine: View {
    let totals: Totals

    var body: some View {
        HStack(spacing: 0) {
            item(StudyDay.formatTotal(minutes: totals.minutes), "banked")
            item("\(totals.completed)", totals.completed == 1 ? "session" : "sessions")
            item("\(totals.keptPercent)%", "kept to the end")
        }
        .accessibilityElement(children: .combine)
    }

    private func item(_ value: String, _ label: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(value).font(.dbMonoStrong).foregroundStyle(Theme.textPrimary)
            Text(label).font(.dbCaption).foregroundStyle(Theme.textSecondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

// MARK: - Key board

/// Achievements as key tags on a board. Tap a tag to flip it.
private struct KeyBoard: View {
    let states: [AchievementState]
    @State private var open: Achievement?

    private let columns = [GridItem(.adaptive(minimum: 96), spacing: Theme.Space.s)]

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Space.s) {
            HStack(alignment: .firstTextBaseline) {
                Text("Key board")
                    .font(.dbHeading)
                    .foregroundStyle(Theme.textPrimary)
                    .accessibilityAddTraits(.isHeader)
                Spacer()
                Text("\(states.filter(\.earned).count) of \(states.count)")
                    .font(.dbMono)
                    .foregroundStyle(Theme.textSecondary)
            }
            LazyVGrid(columns: columns, spacing: Theme.Space.s) {
                ForEach(states) { s in
                    KeyTag(state: s, flipped: open == s.achievement) {
                        withAnimation(.easeOut(duration: 0.2)) {
                            open = open == s.achievement ? nil : s.achievement
                        }
                        Haptics.shared.flapTick()
                    }
                }
            }
        }
    }
}

private struct KeyTag: View {
    let state: AchievementState
    let flipped: Bool
    var action: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        Button(action: action) {
            VStack(spacing: Theme.Space.xxs) {
                Circle()
                    .fill(Theme.background)
                    .frame(width: 9, height: 9)
                    .overlay(Circle().strokeBorder(state.earned ? Theme.inkSecondary.opacity(0.4) : Theme.border, lineWidth: 1))
                    .padding(.top, Theme.Space.xs)
                Group {
                    if flipped {
                        Text(back)
                            .font(.dbCaption)
                    } else {
                        Text(state.achievement.title)
                            .font(.dbCallout.weight(.semibold))
                    }
                }
                .foregroundStyle(state.earned ? Theme.ink : Theme.textSecondary)
                .multilineTextAlignment(.center)
                .lineLimit(4)
                .minimumScaleFactor(0.8)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .padding(.horizontal, Theme.Space.xs)
                .padding(.bottom, Theme.Space.xs)
                .rotation3DEffect(.degrees(flipped && !reduceMotion ? 360 : 0), axis: (0, 1, 0))
            }
            .frame(minHeight: 104)
            .background {
                if state.earned {
                    UnevenRoundedRectangle(topLeadingRadius: 4, bottomLeadingRadius: 14,
                                           bottomTrailingRadius: 14, topTrailingRadius: 4)
                        .fill(Theme.paper)
                        .shadow(color: .black.opacity(0.35), radius: 1, y: 1)
                } else {
                    UnevenRoundedRectangle(topLeadingRadius: 4, bottomLeadingRadius: 14,
                                           bottomTrailingRadius: 14, topTrailingRadius: 4)
                        .strokeBorder(Theme.border, style: StrokeStyle(lineWidth: 1.5, dash: [5, 4]))
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(state.achievement.title)
        .accessibilityValue(state.earned ? "Earned \(dateText)" : "Locked")
        .accessibilityHint(back)
    }

    private var dateText: String {
        state.earnedAt?.formatted(.dateTime.month(.abbreviated).day()) ?? ""
    }

    private var back: String {
        if state.earned { return "\(state.achievement.detail) Earned \(dateText)." }
        return [state.achievement.detail, state.toGo].compactMap { $0 }.joined(separator: " ")
    }
}

/// A small drawn shield (line-icon stroke).
struct ShieldMark: View {
    var filled: Bool
    var body: some View {
        Canvas { ctx, size in
            let w = size.width, h = size.height
            var p = Path()
            p.move(to: CGPoint(x: w / 2, y: 1))
            p.addLine(to: CGPoint(x: w - 1, y: h * 0.22))
            p.addQuadCurve(to: CGPoint(x: w / 2, y: h - 1), control: CGPoint(x: w - 1, y: h * 0.75))
            p.addQuadCurve(to: CGPoint(x: 1, y: h * 0.22), control: CGPoint(x: 1, y: h * 0.75))
            p.closeSubpath()
            if filled { ctx.fill(p, with: .color(Theme.verdigris)) }
            ctx.stroke(p, with: .color(Theme.verdigris), lineWidth: 1.75)
        }
        .accessibilityHidden(true)
    }
}
