import SwiftData
import SwiftUI

@main
struct DeadboltApp: App {
    let container: ModelContainer
    @State private var sessions: SessionController
    @Environment(\.scenePhase) private var scenePhase

    init() {
        DeadboltFontFace.registerAll()
        AppearanceSetup.apply()

        let args = ProcessInfo.processInfo.arguments
        let schema = Schema(DeadboltSchema.models)
        // `-fixture` (debug): in-memory store with a sample course, for screenshots.
        let inMemory = args.contains("-fixture")
        let config = ModelConfiguration(schema: schema, isStoredInMemoryOnly: inMemory)
        do {
            container = try ModelContainer(for: schema, configurations: config)
        } catch {
            fatalError("Could not open the Deadbolt store: \(error)")
        }

        var lock: LockProvider = GuidedAccessLockProvider()
        #if DEBUG
        if args.contains("-simulateLock") {
            let sim = SimulatedLockProvider()
            if let i = args.firstIndex(of: "-breakAfter"), args.indices.contains(i + 1) {
                sim.breakAfter = Double(args[i + 1])
            }
            lock = sim
        }
        if inMemory { Fixture.seed(container.mainContext) }
        #endif
        if !inMemory { SampleDeck.seedIfNeeded(container.mainContext) }
        _sessions = State(initialValue: SessionController(lock: lock, context: container.mainContext))
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .preferredColorScheme(.dark)
                .tint(Theme.verdigris)
                .environment(sessions)
                .task { await sessions.restore() }
        }
        .modelContainer(container)
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { sessions.tick() }
        }
    }
}

#if DEBUG
/// Screenshot fixture: one course and a session already deposited today.
enum Fixture {
    @MainActor
    static func seed(_ context: ModelContext) {
        SampleDeck.insert(into: context)
        // Spread the sample cards across the boxes, mostly low.
        let spread = [1, 1, 1, 2, 2, 3, 1, 2, 4, 3, 5, 1]
        for (i, card) in ((try? context.fetch(FetchDescriptor<Card>())) ?? []).enumerated() {
            card.box = spread[i % spread.count]
        }
        let bio = Course(name: "Biology 201")
        context.insert(bio)
        context.insert(Course(name: "Calculus 114"))
        let calc = try? context.fetch(FetchDescriptor<Course>()).first { $0.name == "Calculus 114" }
        // Synthetic history for screenshots: today, plus 9 of the last 13 days.
        let history: [(daysAgo: Int, minutes: Int, completed: Bool, earned: Int, used: Int)] = [
            (0, 45, true, 1, 1), (1, 60, true, 2, 0), (2, 90, true, 3, 1), (3, 25, true, 1, 0),
            (4, 45, false, 0, 0), (4, 30, true, 1, 1), (5, 120, true, 4, 2), (8, 60, true, 2, 2),
            (9, 45, true, 1, 0), (11, 25, true, 1, 1), (12, 60, true, 2, 1),
        ]
        for (i, h) in history.enumerated() {
            let start = Date.now.addingTimeInterval(-Double(h.daysAgo) * 86_400 - 3 * 3600)
            let s = Session(course: i.isMultiple(of: 2) ? bio : calc, plannedMinutes: h.minutes,
                            breakEveryMinutes: 25, startedAt: start)
            s.finish(h.completed ? .completed : .broken,
                     at: h.completed ? s.endsAt : start.addingTimeInterval(600))
            s.breaksUsed = min(h.used, s.breaksEarned)
            s.xpAwarded = XPRules.award(minutes: s.focusedMinutes, completed: h.completed,
                                        breaksEarned: s.breaksEarned, breaksUsed: s.breaksUsed)
            context.insert(s)
        }
        // Break-game shots drop the slip on the sample course, which has cards.
        if ProcessInfo.processInfo.arguments.contains("-breakGame"),
           let sample = try? context.fetch(FetchDescriptor<Course>()).first(where: { $0.name == SampleDeck.courseName }) {
            UserDefaults.standard.set(sample.id.uuidString, forKey: "slip.course")
        }
        try? context.save()
    }
}
#endif

/// UIKit chrome that SwiftUI can't style directly (nav bar title fonts).
enum AppearanceSetup {
    @MainActor
    static func apply() {
        let nav = UINavigationBarAppearance()
        nav.configureWithOpaqueBackground()
        nav.backgroundColor = UIColor(Theme.background)
        nav.shadowColor = UIColor(Theme.border)
        let paper = UIColor(Theme.textPrimary)
        if let title = UIFont(name: DeadboltFontFace.engravedBold.rawValue, size: 17) {
            nav.titleTextAttributes = [
                .font: UIFontMetrics(forTextStyle: .headline).scaledFont(for: title),
                .foregroundColor: paper,
            ]
        }
        if let large = UIFont(name: DeadboltFontFace.engravedBold.rawValue, size: 32) {
            nav.largeTitleTextAttributes = [
                .font: UIFontMetrics(forTextStyle: .largeTitle).scaledFont(for: large),
                .foregroundColor: paper,
            ]
        }
        let button = UIBarButtonItemAppearance()
        nav.buttonAppearance = button
        nav.backButtonAppearance = button
        UINavigationBar.appearance().standardAppearance = nav
        UINavigationBar.appearance().scrollEdgeAppearance = nav
        UINavigationBar.appearance().compactAppearance = nav
    }
}
