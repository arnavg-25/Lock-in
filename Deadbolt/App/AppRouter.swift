import SwiftUI

/// App-wide navigation. One stack; screens push typed routes.
@MainActor
@Observable
final class AppRouter {
    enum Route: Hashable {
        case designLab(section: DesignLabSection?)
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
        #endif
    }
}

struct RootView: View {
    @State private var router = AppRouter()

    var body: some View {
        NavigationStack(path: $router.path) {
            HomeView()
                .navigationDestination(for: AppRouter.Route.self) { route in
                    switch route {
                    case .designLab(let section):
                        DesignLabView(initialSection: section)
                    }
                }
        }
        .environment(router)
    }
}
