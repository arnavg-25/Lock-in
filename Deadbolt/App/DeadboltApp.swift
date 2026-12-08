import SwiftUI

@main
struct DeadboltApp: App {
    init() {
        DeadboltFontFace.registerAll()
        AppearanceSetup.apply()
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .preferredColorScheme(.dark)
                .tint(Theme.brass)
        }
    }
}

/// UIKit chrome that SwiftUI can't style directly (nav bar title fonts).
enum AppearanceSetup {
    @MainActor
    static func apply() {
        let nav = UINavigationBarAppearance()
        nav.configureWithOpaqueBackground()
        nav.backgroundColor = UIColor(Theme.background)
        nav.shadowColor = UIColor(Theme.border)
        let paper = UIColor(Theme.textPrimary)
        if let title = UIFont(name: DeadboltFontFace.serifSemiBold.rawValue, size: 17) {
            nav.titleTextAttributes = [
                .font: UIFontMetrics(forTextStyle: .headline).scaledFont(for: title),
                .foregroundColor: paper,
            ]
        }
        if let large = UIFont(name: DeadboltFontFace.serifSemiBold.rawValue, size: 32) {
            nav.largeTitleTextAttributes = [
                .font: UIFontMetrics(forTextStyle: .largeTitle).scaledFont(for: large),
                .foregroundColor: paper,
            ]
        }
        let button = UIBarButtonItemAppearance()
        if let body = UIFont(name: DeadboltFontFace.sansMedium.rawValue, size: 17) {
            button.normal.titleTextAttributes = [
                .font: UIFontMetrics(forTextStyle: .body).scaledFont(for: body),
            ]
        }
        nav.buttonAppearance = button
        nav.backButtonAppearance = button
        UINavigationBar.appearance().standardAppearance = nav
        UINavigationBar.appearance().scrollEdgeAppearance = nav
        UINavigationBar.appearance().compactAppearance = nav
    }
}
