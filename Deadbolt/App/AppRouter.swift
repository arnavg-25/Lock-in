import SwiftUI

/// App-wide navigation. One stack; screens push typed routes.
@MainActor
@Observable
final class AppRouter {
    enum Route: Hashable {
        case designLab(section: DesignLabSection?)
        case catalog
        case stats
    }

    var path: [Route] = []

    init() {
        #if DEBUG
        // `-designLab [section]` opens the hidden lab directly (screenshots).
        let args = ProcessInfo.processInfo.arguments
        if let i = args.firstIndex(of: "-designLab") {
            let next = args.indices.contains(i + 1) ? args[i + 1] : nil
            path = [.designLab(section: next.flatMap(DesignLabSection.init(rawValue:)))]
        }
        // `-catalog` opens the Card Catalog directly (screenshots).
        if args.contains("-catalog") { path = [.catalog] }
        // `-stats` opens Stats directly (screenshots).
        if args.contains("-stats") { path = [.stats] }
        #endif
    }
}

struct RootView: View {
    @State private var router = AppRouter()
    @AppStorage(AppearanceChoice.storageKey) private var appearance = AppearanceChoice.system.rawValue

    var body: some View {
        NavigationStack(path: $router.path) {
            HomeView()
                .navigationDestination(for: AppRouter.Route.self) { route in
                    switch route {
                    case .designLab(let section):
                        DesignLabView(initialSection: section)
                    case .catalog:
                        CatalogView()
                    case .stats:
                        StatsView()
                    }
                }
        }
        .environment(router)
        // Set on the window, not with .preferredColorScheme: an open sheet
        // (Settings) keeps its old scheme until it's dismissed otherwise.
        .onAppear { AppearanceChoice.apply(appearance) }
        .onChange(of: appearance) { _, new in AppearanceChoice.apply(new) }
        // Scales through AX2; beyond that single words stop fitting a phone line.
        .dynamicTypeSize(...DynamicTypeSize.accessibility2)
    }
}
